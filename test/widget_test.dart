import 'package:amiral_batti/core/board.dart';
import 'package:amiral_batti/core/constants.dart';
import 'package:amiral_batti/core/game_engine.dart';
import 'package:amiral_batti/core/ship.dart';
import 'package:amiral_batti/core/terrain_generator.dart';
import 'package:amiral_batti/main.dart';
import 'package:amiral_batti/services/sound_manager.dart';
import 'package:amiral_batti/ui/widgets/main_menu_view.dart';
import 'package:amiral_batti/view_models/game_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    sounds.muted = true;
  });

  group('Ship Unit Tests', () {
    test('generates linear ship coordinates horizontally and vertically', () {
      final coordsH = Ship.generateCoordinates(2, 3, 3, isVertical: false);
      expect(coordsH, const [
        GridCoord(2, 3),
        GridCoord(2, 4),
        GridCoord(2, 5),
      ]);

      final coordsV = Ship.generateCoordinates(2, 3, 3, isVertical: true);
      expect(coordsV, const [
        GridCoord(2, 3),
        GridCoord(3, 3),
        GridCoord(4, 3),
      ]);
    });

    test('generates L-shaped ship coordinates correctly', () {
      final coordsH = Ship.generateCoordinates(
        1,
        1,
        4,
        shape: 'L',
        isVertical: false,
      );
      expect(coordsH, const [
        GridCoord(1, 1),
        GridCoord(1, 2),
        GridCoord(1, 3),
        GridCoord(2, 1),
      ]);

      final coordsV = Ship.generateCoordinates(
        1,
        1,
        4,
        shape: 'L',
        isVertical: true,
      );
      expect(coordsV, const [
        GridCoord(1, 1),
        GridCoord(2, 1),
        GridCoord(3, 1),
        GridCoord(1, 2),
      ]);
    });

    test('tracks hits, ignores duplicates, and locks patrol engine on hit', () {
      final patrol = Ship(
        id: 'patrol',
        name: 'Devriye Botu',
        coordinates: Ship.generateCoordinates(0, 0, 2, isVertical: false),
        trait: ShipTrait.patrol,
      );
      expect(patrol.engineDamaged, isFalse);

      expect(patrol.hit(0, 0), isTrue);
      expect(patrol.engineDamaged, isTrue);
      expect(patrol.isSunk(), isFalse);

      // Duplicate hit
      expect(patrol.hit(0, 0), isTrue);
      expect(patrol.hits.length, 1);

      // Invalid coordinate hit
      expect(patrol.hit(5, 5), isFalse);

      // Second hit sinks ship
      expect(patrol.hit(0, 1), isTrue);
      expect(patrol.isSunk(), isTrue);
    });
  });

  group('Board & Rules Unit Tests', () {
    test('enforces Rule 00 (no out-of-bounds, obstacle, or overlapping ships)', () {
      final board = Board(10);
      board.setObstacles([const GridCoord(5, 5)]);
      final s1 = Ship(
        id: 's1',
        name: 'S1',
        coordinates: Ship.generateCoordinates(2, 2, 3, isVertical: false),
      );
      expect(board.placeShip(s1), isTrue);

      // Overlapping at (2, 3)
      expect(
        board.isValidPlacement(
          Ship.generateCoordinates(1, 3, 3, isVertical: true),
        ),
        isFalse,
      );

      // Out of bounds at (0, 8) size 3 horizontal
      expect(
        board.isValidPlacement(
          Ship.generateCoordinates(0, 8, 3, isVertical: false),
        ),
        isFalse,
      );

      // Intersecting obstacle at (5, 5)
      expect(
        board.isValidPlacement(
          Ship.generateCoordinates(5, 4, 3, isVertical: false),
        ),
        isFalse,
      );

      // Valid non-overlapping placement at (4, 2)
      final s2 = Ship(
        id: 's2',
        name: 'S2',
        coordinates: Ship.generateCoordinates(4, 2, 3, isVertical: false),
      );
      expect(board.placeShip(s2), isTrue);
    });

    test('enforces Rule A (Patrol Ship Dedicated Row/Column Lane)', () {
      final board = Board(10);
      final patrol = Ship(
        id: 'patrol',
        name: 'Devriye Botu',
        coordinates: Ship.generateCoordinates(0, 0, 2, isVertical: false),
        trait: ShipTrait.patrol,
      );
      expect(board.placeShip(patrol), isTrue);

      // Another ship cannot be placed on row 0 even far away at col 6
      expect(
        board.isValidPlacement(
          Ship.generateCoordinates(0, 6, 3, isVertical: false),
        ),
        isFalse,
      );

      // Vertical ship crossing row 0 at col 7 is also forbidden
      expect(
        board.isValidPlacement(
          Ship.generateCoordinates(0, 7, 3, isVertical: true),
        ),
        isFalse,
      );

      // Placing on row 2 is valid
      final sub = Ship(
        id: 'submarine',
        name: 'Denizaltı',
        coordinates: Ship.generateCoordinates(2, 6, 3, isVertical: false),
        trait: ShipTrait.submersible,
      );
      expect(board.placeShip(sub), isTrue);
    });

    test('Carrier Last Stand Armor cracks first when <= 3 ships remain', () {
      final board = Board(10);
      final carrier = Ship(
        id: 'carrier',
        name: 'Amiral Gemisi',
        coordinates: Ship.generateCoordinates(0, 0, 5, isVertical: false),
        trait: ShipTrait.armored,
      );
      board.placeShip(carrier);

      // Only 1 ship on board (<= 3 alive), so armor is active!
      final firstHit = board.receiveAttack(0, 0);
      expect(firstHit.valid, isTrue);
      expect(firstHit.armorHit, isTrue);
      expect(board.shots['0,0'], CellStatus.armorCracked);
      expect(carrier.hits, isEmpty);

      // Second attack on the same cell pierces the cracked armor and hits hull
      final secondHit = board.receiveAttack(0, 0);
      expect(secondHit.valid, isTrue);
      expect(secondHit.hit, isTrue);
      expect(board.shots['0,0'], CellStatus.hit);
      expect(carrier.hits.contains('0,0'), isTrue);
    });

    test('Destroyer Stealth Camouflage hides sunk status on normal attack', () {
      final board = Board(10);
      final destroyer = Ship(
        id: 'destroyer',
        name: 'Muhrip',
        coordinates: Ship.generateCoordinates(0, 0, 3, isVertical: false),
        trait: ShipTrait.stealth,
      );
      board.placeShip(destroyer);

      board.receiveAttack(0, 0);
      board.receiveAttack(0, 1);
      final finalShot = board.receiveAttack(0, 2);

      expect(finalShot.valid, isTrue);
      expect(finalShot.hit, isTrue);
      expect(finalShot.sunk, isFalse);
      expect(finalShot.phantomSunk, isTrue);
      expect(destroyer.isSunk(), isTrue);
      // Grid cells remain HIT instead of SUNK
      expect(board.shots['0,0'], CellStatus.hit);
      expect(board.shots['0,1'], CellStatus.hit);
      expect(board.shots['0,2'], CellStatus.hit);
    });

    test('Submarine is immune to 3x3 Area Bomb', () {
      final board = Board(10);
      final sub = Ship(
        id: 'submarine',
        name: 'Denizaltı',
        coordinates: Ship.generateCoordinates(4, 4, 3, isVertical: false),
        trait: ShipTrait.submersible,
      );
      board.placeShip(sub);

      final bombRes = board.receiveBomb(4, 5);
      expect(bombRes.valid, isTrue);
      expect(sub.hits, isEmpty);
      expect(board.shots['4,4'], isNull);
      expect(board.shots['4,5'], isNull);
      expect(board.shots['4,6'], isNull);
      expect(board.shots['3,5'], CellStatus.miss);
    });

    test('Gunship Explosive trait triggers shrapnel on adjacent ships', () {
      final board = Board(10);
      final gunship = Ship(
        id: 'gunship',
        name: 'Korvet Filosu',
        coordinates: Ship.generateCoordinates(
          2,
          2,
          4,
          shape: 'L',
          isVertical: false,
        ),
        trait: ShipTrait.explosive,
      );
      final other = Ship(
        id: 'other',
        name: 'Other',
        coordinates: Ship.generateCoordinates(1, 2, 2, isVertical: false),
      );

      expect(board.placeShip(gunship), isTrue);
      // Add adjacent ship directly for shrapnel test
      board.ships.add(other);

      board.receiveAttack(2, 2);
      board.receiveAttack(2, 3);
      board.receiveAttack(2, 4);
      final sinkRes = board.receiveAttack(3, 2);

      expect(sinkRes.sunk, isTrue);
      expect(sinkRes.chainDetonation.triggered, isTrue);
      expect(sinkRes.chainDetonation.collateralHits, isNotEmpty);
      expect(other.isSunk(), isTrue);
    });

    test('Patrol ship moves 1 cell per turn and stops on hit', () {
      final board = Board(8);
      final patrol = Ship(
        id: 'patrol',
        name: 'Devriye Botu',
        coordinates: Ship.generateCoordinates(0, 0, 2, isVertical: false),
        trait: ShipTrait.patrol,
      );
      board.placeShip(patrol);

      final moves = board.movePatrolShips();
      expect(moves.length, 1);
      expect(patrol.coordinates[0].c, 1);

      // Hit patrol -> locks engine
      board.receiveAttack(0, 1);
      expect(patrol.engineDamaged, isTrue);
      expect(board.movePatrolShips(), isEmpty);
      expect(patrol.coordinates[0].c, 1);
    });
  });

  group('TerrainGenerator Unit Tests', () {
    test('generates solvable maps across all themes and sizes', () {
      for (final size in [
        BoardSizes.small.size,
        BoardSizes.standard.size,
        BoardSizes.large.size,
      ]) {
        for (final theme in [
          MapThemes.ocean,
          MapThemes.arctic,
          MapThemes.archipelago,
          MapThemes.reef,
        ]) {
          final terrain = TerrainGenerator.generateTerrain(
            boardSize: size,
            themeId: theme.id,
            fleetTemplates: defaultFleet,
          );
          final board = Board(size);
          board.setObstacles(terrain.obstacles);

          if (theme.id == MapThemes.ocean.id) {
            expect(board.obstacles.length, 0);
          } else {
            expect(board.obstacles.length, greaterThan(0));
            expect(
              board.obstacles.length,
              lessThanOrEqualTo((size * size * 0.20).floor()),
            );
          }
          expect(board.randomizeFleet(defaultFleet), isTrue);
        }
      }
    });
  });

  group('GameEngine & Combat Mechanics Tests', () {
    test('3 consecutive hits unlock Overcharge + blast on 4th attack', () {
      final engine = GameEngine(mode: GameMode.vsBot, boardSize: 10);
      engine.playerBoard.randomizeFleet(defaultFleet);

      // Set up known ships on opponent board
      engine.opponentBoard.clearShips();
      final carrier = Ship(
        id: 'carrier',
        name: 'Amiral',
        coordinates: Ship.generateCoordinates(0, 0, 5, isVertical: false),
        trait: ShipTrait.standard,
      );
      final sub = Ship(
        id: 'sub',
        name: 'Sub',
        coordinates: Ship.generateCoordinates(5, 5, 3, isVertical: false),
      );
      final s3 = Ship(
        id: 's3',
        name: 'S3',
        coordinates: Ship.generateCoordinates(8, 0, 2, isVertical: false),
      );
      final s4 = Ship(
        id: 's4',
        name: 'S4',
        coordinates: Ship.generateCoordinates(8, 5, 2, isVertical: false),
      );
      engine.opponentBoard.placeShip(carrier);
      engine.opponentBoard.placeShip(sub);
      engine.opponentBoard.placeShip(s3);
      engine.opponentBoard.placeShip(s4);

      engine.phase = GamePhase.battle;
      engine.currentTurn = 'player';

      expect(engine.attack(0, 0).valid, isTrue);
      expect(engine.hitStreak['player'], 1);
      expect(engine.overchargeReady['player'], isFalse);

      expect(engine.attack(0, 1).valid, isTrue);
      expect(engine.hitStreak['player'], 2);
      expect(engine.overchargeReady['player'], isFalse);

      final third = engine.attack(0, 2);
      expect(third.overchargeArmed, isTrue);
      expect(engine.overchargeReady['player'], isTrue);

      // 4th attack triggers Overcharge '+' pattern at (5,5)
      final fourth = engine.attack(5, 5);
      expect(fourth.overcharge, isTrue);
      expect(fourth.affectedCells.length, 5);
      expect(engine.overchargeReady['player'], isFalse);
      expect(engine.hitStreak['player'], 0);
    });

    test('Battleship Mirror Hull reflects hit to attacker board', () {
      final engine = GameEngine(mode: GameMode.vsBot, boardSize: 10);
      engine.playerBoard.clearShips();
      engine.opponentBoard.clearShips();

      final playerShip = Ship(
        id: 'p1',
        name: 'P1',
        coordinates: Ship.generateCoordinates(2, 2, 3, isVertical: false),
      );
      final oppBattleship = Ship(
        id: 'battleship',
        name: 'Zırhlı',
        coordinates: Ship.generateCoordinates(2, 2, 4, isVertical: false),
        trait: ShipTrait.mirror,
      );

      engine.playerBoard.placeShip(playerShip);
      engine.opponentBoard.placeShip(oppBattleship);
      engine.phase = GamePhase.battle;

      final res = engine.attack(2, 2);
      expect(res.valid, isTrue);
      expect(res.mirrorCounter, isNotNull);
      expect(res.mirrorCounter!.triggered, isTrue);
      expect(res.mirrorCounter!.coord, const GridCoord(2, 2));
      expect(engine.playerBoard.shots['2,2'], CellStatus.hit);
    });

    test('EMP Shield absorbs attack and steals 2 mana from attacker', () {
      final engine = GameEngine(mode: GameMode.localPvp, boardSize: 10);
      engine.playerBoard.randomizeFleet(defaultFleet);
      engine.opponentBoard.randomizeFleet(defaultFleet);
      engine.startBattle();

      engine.mana['player'] = 5;
      engine.mana['opponent'] = 5;

      // Player deploys shield at (0,0) -> covers (0,0),(0,1),(1,0),(1,1)
      final shieldRes = engine.useAbility(Abilities.shield.id, 0, 0);
      expect(shieldRes.valid, isTrue);
      expect(engine.mana['player'], 2); // 5 - 3 = 2
      expect(engine.currentTurn, 'opponent');

      // Opponent attacks (0,0) on player's board
      final attackRes = engine.attack(0, 0);
      expect(attackRes.valid, isTrue);
      expect(attackRes.shielded, isTrue);
      expect(attackRes.stolenMana, 2);
      // 5 - 2 stolen = 3, plus +2 round completion regen = 5
      expect(engine.mana['opponent'], 5);
      // 2 + 2 stolen = 4, plus +2 round completion regen = 6
      expect(engine.mana['player'], 6);
    });

    test('Radar, Nuke, Recon (requires sunk wreck), and Maneuver abilities', () {
      final engine = GameEngine(mode: GameMode.localPvp, boardSize: 10);
      engine.playerBoard.clearShips();
      engine.opponentBoard.clearShips();

      final pSub = Ship(
        id: 'submarine',
        name: 'Denizaltı',
        coordinates: Ship.generateCoordinates(2, 2, 3, isVertical: false),
        trait: ShipTrait.submersible,
      );
      final oppCarrier = Ship(
        id: 'carrier',
        name: 'Amiral',
        coordinates: Ship.generateCoordinates(0, 0, 5, isVertical: false),
        trait: ShipTrait.armored,
      );
      final oppSub = Ship(
        id: 'submarine',
        name: 'Denizaltı',
        coordinates: Ship.generateCoordinates(6, 0, 3, isVertical: false),
        trait: ShipTrait.submersible,
      );

      engine.playerBoard.placeShip(pSub);
      engine.opponentBoard.placeShip(oppCarrier);
      engine.opponentBoard.placeShip(oppSub);
      engine.phase = GamePhase.battle;
      engine.mana['player'] = 10;
      engine.mana['opponent'] = 10;

      // 1. Radar on (0,1) detects carrier cells without damaging
      final radarRes = engine.useAbility(Abilities.radar.id, 0, 1);
      expect(radarRes.valid, isTrue);
      expect(radarRes.result!.detected, isTrue);
      expect(radarRes.result!.detectedCount, 3);
      expect(oppCarrier.hits, isEmpty);

      // 2. Opponent uses Maneuver on own undamaged ship oppSub at (6,0)-(6,2)
      final manRes = engine.useAbility(Abilities.maneuver.id, 6, 0);
      expect(manRes.valid, isTrue);
      expect(manRes.result!.moved, isTrue);
      expect(oppSub.coordinates[0].c, 1);

      // 3. Player tries Recon on non-sunk cell -> rejected
      final badRecon = engine.useAbility(Abilities.recon.id, 0, 0);
      expect(badRecon.valid, isFalse);

      // 4. Player uses Nuke on (0,0) -> instantly sinks 5-cell Armored Carrier!
      final nukeRes = engine.useAbility(Abilities.nuke.id, 0, 0);
      expect(nukeRes.valid, isTrue);
      expect(oppCarrier.isSunk(), isTrue);

      // Pass opponent turn with miss
      engine.attack(9, 9);

      // 5. Now (0,0) is SUNK wreckage, so Recon 5x5 on (0,0) succeeds!
      engine.mana['player'] = 10;
      final goodRecon = engine.useAbility(Abilities.recon.id, 0, 0);
      expect(goodRecon.valid, isTrue);
      expect(goodRecon.result!.scannedCells.length, greaterThan(0));
    });
  });

  group('Flutter Widget UI Tests', () {
    testWidgets('renders Desktop layout, places ships, starts battle, and fires',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      expect(find.text('AMİRAL BATTI'), findsOneWidget);
      expect(find.byKey(const Key('panel-radar')), findsOneWidget);
      expect(find.byKey(const Key('panel-ships')), findsOneWidget);
      expect(find.byKey(const Key('panel-fleet')), findsOneWidget);

      // Open Ship Inspector Modal
      await tester.tap(find.byKey(const Key('btn-ship-info-carrier')));
      await tester.pump();
      expect(find.byKey(const Key('ship-inspector-modal')), findsOneWidget);

      // Close Ship Inspector Modal
      await tester.tap(find.byKey(const Key('btn-close-inspector')));
      await tester.pump();
      expect(find.byKey(const Key('ship-inspector-modal')), findsNothing);

      // Randomize fleet using button
      await tester.tap(find.byKey(const Key('btn-random-fleet')));
      await tester.pump();

      expect(vm.getActiveSetupBoard().ships.length, 6);

      // Start battle
      await tester.tap(find.byKey(const Key('btn-start-battle')));
      await tester.pump();

      expect(vm.engine.phase, GamePhase.battle);
      expect(find.byKey(const Key('hud-bar')), findsOneWidget);

      // Test keyboard shortcuts '1' to select Bomb and 'Escape' to cancel
      vm.handleKeyPress('1');
      await tester.pump();
      expect(vm.selectedAbility, Abilities.bomb.id);

      vm.handleKeyPress('Escape');
      await tester.pump();
      expect(vm.selectedAbility, isNull);
    });

    testWidgets('renders Mobile 3-tab layout and FleetSetupQuickBar',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      expect(find.byKey(const Key('mobile-tabs')), findsOneWidget);
      expect(find.byKey(const Key('fleet-setup-quickbar')), findsOneWidget);

      // Randomize from quickbar
      await tester.tap(find.byKey(const Key('btn-quick-random')));
      await tester.pump();

      expect(vm.getActiveSetupBoard().ships.length, 6);

      // Start battle from quickbar
      await tester.tap(find.byKey(const Key('btn-quick-start')));
      await tester.pump();

      expect(vm.engine.phase, GamePhase.battle);
      expect(vm.activeMobileTab, 'radar');
    });

    testWidgets('supports Local PvP Hotseat setup and privacy curtain',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      vm.chooseMode(GameMode.localPvp);
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      // Player 1 randomizes and continues
      await tester.tap(find.byKey(const Key('btn-random-fleet')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn-start-battle')));
      await tester.pump();

      // Privacy curtain should appear before Player 2 setup
      expect(find.byKey(const Key('hotseat-curtain')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn-hotseat-ready')));
      await tester.pump();

      expect(vm.setupPlayer, 'opponent');

      // Player 2 randomizes and starts battle
      await tester.tap(find.byKey(const Key('btn-random-fleet')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn-start-battle')));
      await tester.pump();

      // Privacy curtain appears before Player 1 first turn
      expect(find.byKey(const Key('hotseat-curtain')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn-hotseat-ready')));
      await tester.pump();

      expect(vm.engine.phase, GamePhase.battle);
      expect(vm.engine.currentTurn, 'player');
    });
  });

  group('Main Menu & Quit Flow Tests', () {
    test('starts in main menu by default and enters setup with selected mode', () {
      final vm = GameViewModel(enableBotDelay: false);
      expect(vm.isMainMenu, isTrue);
      expect(vm.mode, GameMode.vsBot);

      vm.selectMenuMode(GameMode.localPvp);
      expect(vm.mode, GameMode.localPvp);
      expect(vm.isMainMenu, isTrue);

      vm.startGameFromMenu();
      expect(vm.isMainMenu, isFalse);
      expect(vm.engine.mode, GameMode.localPvp);
      expect(vm.engine.phase, GamePhase.setup);
    });

    test('requestQuitGame returns directly to main menu from empty setup', () {
      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      expect(vm.isMainMenu, isFalse);
      expect(vm.getActiveSetupBoard().ships, isEmpty);

      vm.requestQuitGame();
      expect(vm.confirmModal, isNull);
      expect(vm.isMainMenu, isTrue);
    });

    test('requestQuitGame asks confirmation on non-empty setup and returns to menu', () {
      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      vm.randomizePlayerFleet();
      expect(vm.getActiveSetupBoard().ships.length, 6);

      vm.requestQuitGame();
      expect(vm.confirmModal, isNotNull);
      expect(vm.isMainMenu, isFalse);

      vm.confirmModal!.onConfirm();
      expect(vm.isMainMenu, isTrue);
      expect(vm.confirmModal, isNull);
      expect(vm.getActiveSetupBoard().ships, isEmpty);
    });

    test('requestQuitGame asks confirmation in battle and resets to main menu', () {
      final vm = GameViewModel(enableBotDelay: true, startInMenu: false);
      vm.randomizePlayerFleet();
      vm.engine.startBattle();
      expect(vm.engine.phase, GamePhase.battle);

      vm.requestQuitGame();
      expect(vm.confirmModal, isNotNull);
      expect(vm.isMainMenu, isFalse);

      vm.confirmModal!.onConfirm();
      expect(vm.isMainMenu, isTrue);
      expect(vm.confirmModal, isNull);
      expect(vm.engine.phase, GamePhase.setup);
    });

    testWidgets('MainMenuView renders desktop layout, selects mode, and starts game',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: vm,
              builder: (context, _) => MainMenuView(viewModel: vm),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
      expect(find.text('AMİRAL BATTI'), findsOneWidget);
      expect(find.byKey(const Key('btn-menu-play')), findsOneWidget);
      expect(find.byKey(const Key('btn-menu-mode-bot')), findsOneWidget);
      expect(find.byKey(const Key('btn-menu-mode-pvp')), findsOneWidget);
      expect(find.byKey(const Key('btn-menu-mute')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn-menu-mode-pvp')));
      await tester.pump();
      expect(vm.mode, GameMode.localPvp);
      expect(vm.isMainMenu, isTrue);

      await tester.tap(find.byKey(const Key('btn-menu-play')));
      await tester.pump();
      expect(vm.isMainMenu, isFalse);
      expect(vm.engine.mode, GameMode.localPvp);
    });

    testWidgets('MainMenuView fits small mobile viewport without overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MainMenuView(viewModel: vm),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
      expect(find.byKey(const Key('btn-menu-play')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('App opens in MainMenuView, guards keys, transitions to setup, and returns on quit',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false);
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
      expect(find.byKey(const Key('panel-radar')), findsNothing);

      // Keyboard shortcuts must be ignored while on the main menu
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
      await tester.pump();
      expect(vm.isVertical, isFalse);
      expect(vm.selectedAbility, isNull);

      // Choose PvP and tap Play
      await tester.tap(find.byKey(const Key('btn-menu-mode-pvp')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn-menu-play')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('main-menu-view')), findsNothing);
      expect(find.byKey(const Key('panel-fleet')), findsOneWidget);
      expect(vm.mode, GameMode.localPvp);

      // Tap Quit on empty setup -> returns directly to main menu
      await tester.tap(find.byKey(const Key('btn-quit-game')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
    });

    testWidgets('GameOverModalOverlay Main Menu button returns to main menu',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      vm.isGameOverModalOpen = true;
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      expect(find.byKey(const Key('game-over-modal')), findsOneWidget);
      expect(find.byKey(const Key('btn-gameover-main-menu')), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn-gameover-main-menu')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(vm.isGameOverModalOpen, isFalse);
      expect(vm.isMainMenu, isTrue);
      expect(find.byKey(const Key('main-menu-view')), findsOneWidget);
    });

    testWidgets('MainMenuView configures board size and PvP theme, and hides in-game selectors',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false);
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      // Bot mode: fixed theme chips are disabled (tapping does not change selectedTheme)
      await tester.tap(find.byKey(const Key('btn-menu-theme-arctic')));
      await tester.pump();
      expect(vm.selectedTheme, ThemeSelection.random);

      // Select 12x12 and start Bot game -> reroll button appears, in-game mode/size controls gone
      await tester.tap(find.byKey(const Key('btn-menu-size-12')));
      await tester.pump();
      expect(vm.boardSize, 12);

      await tester.tap(find.byKey(const Key('btn-menu-play')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(vm.engine.boardSize, 12);
      expect(find.byKey(const Key('btn-mode-select')), findsNothing);
      expect(find.byKey(const Key('setup-size-pill-8')), findsNothing);
      expect(find.byKey(const Key('btn-reroll-bot-map')), findsOneWidget);

      // Reroll bot map works without error
      await tester.tap(find.byKey(const Key('btn-reroll-bot-map')));
      await tester.pump();
      expect(vm.bannerMessage, contains('Yeni rastgele harita'));

      // Return to main menu, pick PvP + 8x8 + Arctic theme
      await tester.tap(find.byKey(const Key('btn-quit-game')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('btn-menu-mode-pvp')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn-menu-size-8')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn-menu-theme-arctic')));
      await tester.pump();
      expect(vm.selectedTheme, MapThemes.arctic.id);

      await tester.tap(find.byKey(const Key('btn-menu-play')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(vm.engine.boardSize, 8);
      expect(vm.engine.theme.id, MapThemes.arctic.id);
      expect(find.byKey(const Key('btn-reroll-bot-map')), findsNothing);
    });

    testWidgets('Grid and ship inspector hovers do not rebuild root viewModel listeners',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
      await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
      await tester.pump();

      var rootNotifications = 0;
      vm.addListener(() => rootNotifications++);

      vm.handleDefenseHover(2, 3);
      vm.handleDefenseHover(2, 4);
      vm.clearDefenseHover();
      vm.handleTargetHover(1, 1);
      vm.clearTargetHover();
      vm.showShipInspectorHover(defaultFleet.first, const Offset(300, 300));
      await tester.pump();

      expect(rootNotifications, 0);
      expect(find.byKey(const Key('ship-inspector-card')), findsOneWidget);

      vm.hideShipInspectorHover();
      await tester.pump();
      expect(rootNotifications, 0);
      expect(find.byKey(const Key('ship-inspector-card')), findsNothing);
    });
  });
}

