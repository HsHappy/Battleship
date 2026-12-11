import 'package:amiral_batti/core/constants.dart';
import 'package:amiral_batti/data/match_history_repository.dart';
import 'package:amiral_batti/data/match_record.dart';
import 'package:amiral_batti/services/sound_manager.dart';
import 'package:amiral_batti/view_models/game_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sounds.muted = true;
    sqfliteFfiInit();
  });

  group('MatchRecord & MatchStats', () {
    test('serializes to/from SQLite map and computes accuracy safely', () {
      final rec = MatchRecord(
        id: 7,
        playedAt: DateTime(2026, 12, 9, 17, 30),
        mode: GameMode.vsBot,
        boardSize: 10,
        mapThemeId: MapThemes.arctic.id,
        mapThemeName: MapThemes.arctic.name,
        winner: 'player',
        playerShots: 20,
        playerHits: 10,
        durationSeconds: 135,
      );

      final roundTrip = MatchRecord.fromMap(rec.toMap());
      expect(roundTrip.id, 7);
      expect(roundTrip.mode, GameMode.vsBot);
      expect(roundTrip.boardSize, 10);
      expect(roundTrip.mapThemeId, MapThemes.arctic.id);
      expect(roundTrip.winner, 'player');
      expect(roundTrip.accuracy, 50.0);

      final zeroShots = MatchRecord(
        playedAt: DateTime(2026, 12, 9),
        mode: GameMode.localPvp,
        boardSize: 8,
        mapThemeId: MapThemes.ocean.id,
        mapThemeName: MapThemes.ocean.name,
        winner: 'opponent',
        playerShots: 0,
        playerHits: 0,
        durationSeconds: 0,
      );
      expect(zeroShots.accuracy, 0.0);
    });

    test('MatchStats computes bot winRate, ignores PvP in solo streak, and handles empty list', () {
      final emptyStats = MatchStats.fromRecords(const []);
      expect(emptyStats.totalMatches, 0);
      expect(emptyStats.botWinRate, isNull);
      expect(emptyStats.averageAccuracy, isNull);
      expect(emptyStats.bestWinStreak, 0);

      final records = [
        // Newest first (as returned by repository)
        MatchRecord(
          id: 4,
          playedAt: DateTime(2026, 12, 9, 18, 0),
          mode: GameMode.vsBot,
          boardSize: 10,
          mapThemeId: 'ocean',
          mapThemeName: 'Açık Okyanus',
          winner: 'player',
          playerShots: 20,
          playerHits: 10, // 50%
          durationSeconds: 90,
        ),
        MatchRecord(
          id: 3,
          playedAt: DateTime(2026, 12, 9, 17, 45),
          mode: GameMode.localPvp,
          boardSize: 10,
          mapThemeId: 'arctic',
          mapThemeName: 'Kutup & Buzullar',
          winner: 'opponent', // PvP must not break solo bot streak
          playerShots: 10,
          playerHits: 4, // 40%
          durationSeconds: 120,
        ),
        MatchRecord(
          id: 2,
          playedAt: DateTime(2026, 12, 9, 17, 30),
          mode: GameMode.vsBot,
          boardSize: 10,
          mapThemeId: 'ocean',
          mapThemeName: 'Açık Okyanus',
          winner: 'player',
          playerShots: 20,
          playerHits: 12, // 60%
          durationSeconds: 100,
        ),
        MatchRecord(
          id: 1,
          playedAt: DateTime(2026, 12, 9, 17, 0),
          mode: GameMode.vsBot,
          boardSize: 8,
          mapThemeId: 'ocean',
          mapThemeName: 'Açık Okyanus',
          winner: 'opponent',
          playerShots: 10,
          playerHits: 5, // 50%
          durationSeconds: 60,
        ),
      ];

      final stats = MatchStats.fromRecords(records);
      expect(stats.totalMatches, 4);
      expect(stats.botWins, 2);
      expect(stats.botLosses, 1);
      expect(stats.pvpMatches, 1);
      expect(stats.botWinRate, closeTo(66.67, 0.1));
      expect(stats.averageAccuracy, closeTo(50.0, 0.01));
      expect(stats.bestWinStreak, 2);
    });
  });

  group('SqliteMatchHistoryRepository (real SQLite via FFI)', () {
    test('supports full CRUD (insert, select with filter, delete, clearAll)', () async {
      final repo = SqliteMatchHistoryRepository.forTesting(
        databaseFactoryFfi,
      );
      addTearDown(repo.close);

      final id1 = await repo.insertMatch(
        MatchRecord(
          playedAt: DateTime(2026, 12, 9, 16, 0),
          mode: GameMode.vsBot,
          boardSize: 10,
          mapThemeId: 'ocean',
          mapThemeName: 'Açık Okyanus',
          winner: 'player',
          playerShots: 25,
          playerHits: 15,
          durationSeconds: 80,
        ),
      );
      final id2 = await repo.insertMatch(
        MatchRecord(
          playedAt: DateTime(2026, 12, 9, 17, 0),
          mode: GameMode.localPvp,
          boardSize: 12,
          mapThemeId: 'arctic',
          mapThemeName: 'Kutup & Buzullar',
          winner: 'opponent',
          playerShots: 30,
          playerHits: 12,
          durationSeconds: 150,
        ),
      );

      final all = await repo.getMatches();
      expect(all.length, 2);
      expect(all.first.id, id2); // newest first
      expect(all.last.id, id1);

      final botOnly = await repo.getMatches(modeFilter: GameMode.vsBot);
      expect(botOnly.length, 1);
      expect(botOnly.first.id, id1);

      final pvpOnly = await repo.getMatches(modeFilter: GameMode.localPvp);
      expect(pvpOnly.length, 1);
      expect(pvpOnly.first.id, id2);

      await repo.deleteMatch(id1);
      expect((await repo.getMatches()).length, 1);

      await repo.clearAll();
      expect(await repo.getMatches(), isEmpty);
    });
  });

  group('GameViewModel automatic match recording', () {
    test('records completed match exactly once with accurate shots and hits', () async {
      final repo = InMemoryMatchHistoryRepository();
      final vm = GameViewModel(
        enableBotDelay: false,
        startInMenu: false,
        matchHistoryRepository: repo,
      );

      vm.randomizePlayerFleet();
      vm.handleSetupContinue();
      expect(vm.engine.phase, GamePhase.battle);

      // Sink every enemy ship coordinate directly through player actions
      final enemyCoords = [
        for (final ship in vm.engine.opponentBoard.ships)
          for (final coord in ship.coordinates) coord,
      ];

      for (final coord in enemyCoords) {
        if (vm.engine.phase == GamePhase.gameOver) break;
        // Hit twice if needed (Carrier Last Stand Armor cracks first)
        vm.handlePlayerAction(coord.r, coord.c);
        if (vm.engine.phase != GamePhase.gameOver &&
            vm.engine.opponentBoard.shots[coord.key] == CellStatus.armorCracked) {
          vm.handlePlayerAction(coord.r, coord.c);
        }
      }

      expect(vm.isGameOverModalOpen, isTrue);
      // Allow async insertMatch microtask to complete
      await Future<void>.delayed(Duration.zero);

      final saved = await repo.getMatches();
      expect(saved.length, 1);
      expect(saved.first.winner, 'player');
      expect(saved.first.mode, GameMode.vsBot);
      expect(saved.first.playerHits, greaterThan(0));
      expect(saved.first.playerShots, greaterThanOrEqualTo(saved.first.playerHits));
    });
  });
}
