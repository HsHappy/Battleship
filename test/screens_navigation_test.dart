import 'package:amiral_batti/core/constants.dart';
import 'package:amiral_batti/data/match_history_repository.dart';
import 'package:amiral_batti/data/match_record.dart';
import 'package:amiral_batti/main.dart';
import 'package:amiral_batti/services/sound_manager.dart';
import 'package:amiral_batti/ui/screens/handbook_screen.dart';
import 'package:amiral_batti/ui/screens/logbook_screen.dart';
import 'package:amiral_batti/ui/theme/notebook_theme.dart';
import 'package:amiral_batti/view_models/game_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    sounds.muted = true;
  });

  group('LogbookScreen (Seyir Defteri)', () {
    testWidgets('renders all-time stats, filters matches, deletes row, and clears all',
        (tester) async {
      final repo = InMemoryMatchHistoryRepository([
        MatchRecord(
          id: 1,
          playedAt: DateTime(2026, 12, 9, 16, 0),
          mode: GameMode.vsBot,
          boardSize: 10,
          mapThemeId: MapThemes.ocean.id,
          mapThemeName: MapThemes.ocean.name,
          winner: 'player',
          playerShots: 20,
          playerHits: 10,
          durationSeconds: 75,
        ),
        MatchRecord(
          id: 2,
          playedAt: DateTime(2026, 12, 9, 17, 0),
          mode: GameMode.localPvp,
          boardSize: 8,
          mapThemeId: MapThemes.arctic.id,
          mapThemeName: MapThemes.arctic.name,
          winner: 'opponent',
          playerShots: 16,
          playerHits: 8,
          durationSeconds: 125,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildNotebookTheme(),
          home: LogbookScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('logbook-screen')), findsOneWidget);
      expect(find.byKey(const Key('logbook-row-1')), findsOneWidget);
      expect(find.byKey(const Key('logbook-row-2')), findsOneWidget);

      // Filter by vsBot
      await tester.tap(find.byKey(const Key('filter-bot')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('logbook-row-1')), findsOneWidget);
      expect(find.byKey(const Key('logbook-row-2')), findsNothing);

      // Back to All
      await tester.tap(find.byKey(const Key('filter-all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('logbook-row-2')), findsOneWidget);

      // Delete single row
      await tester.tap(find.byKey(const Key('btn-delete-match-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('logbook-row-1')), findsNothing);
      expect(find.byKey(const Key('logbook-row-2')), findsOneWidget);

      // Clear all with confirmation dialog
      await tester.tap(find.byKey(const Key('btn-clear-logbook')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn-confirm-clear-logbook')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('logbook-empty-state')), findsOneWidget);
    });

    testWidgets('fits 360x640 mobile viewport without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = InMemoryMatchHistoryRepository([
        MatchRecord(
          id: 1,
          playedAt: DateTime(2026, 12, 9, 17, 15),
          mode: GameMode.vsBot,
          boardSize: 12,
          mapThemeId: MapThemes.archipelago.id,
          mapThemeName: MapThemes.archipelago.name,
          winner: 'player',
          playerShots: 35,
          playerHits: 18,
          durationSeconds: 210,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildNotebookTheme(),
          home: LogbookScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('HandbookScreen & Main Menu 4-Screen Navigation', () {
    testWidgets('HandbookScreen switches between Fleet, Abilities, and Maps tabs cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildNotebookTheme(),
          home: const HandbookScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('handbook-screen')), findsOneWidget);
      expect(find.text(defaultFleet.first.name), findsOneWidget);

      await tester.tap(find.byKey(const Key('handbook-tab-abilities')));
      await tester.pumpAndSettle();
      expect(find.text(Abilities.values.first.name), findsOneWidget);

      await tester.tap(find.byKey(const Key('handbook-tab-maps')));
      await tester.pumpAndSettle();
      expect(find.text(MapThemes.ocean.name), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('MainMenuView navigates to LogbookScreen and HandbookScreen and pops back',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = InMemoryMatchHistoryRepository();
      final vm = GameViewModel(
        enableBotDelay: false,
        matchHistoryRepository: repo,
      );

      await tester.pumpWidget(
        AmiralBattiApp(viewModel: vm, matchHistoryRepository: repo),
      );
      await tester.pumpAndSettle();

      // Push LogbookScreen
      await tester.tap(find.byKey(const Key('btn-menu-logbook')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('logbook-screen')), findsOneWidget);

      // Pop back to MainMenuView
      await tester.tap(find.byKey(const Key('btn-logbook-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);

      // Push HandbookScreen
      await tester.tap(find.byKey(const Key('btn-menu-handbook')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('handbook-screen')), findsOneWidget);

      // Pop back to MainMenuView
      await tester.tap(find.byKey(const Key('btn-handbook-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
    });

    testWidgets('NotebookPageTurnTransition respects disableAnimations cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = InMemoryMatchHistoryRepository();
      final vm = GameViewModel(
        enableBotDelay: false,
        matchHistoryRepository: repo,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AmiralBattiApp(viewModel: vm, matchHistoryRepository: repo),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-menu-handbook')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('handbook-screen')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn-handbook-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
