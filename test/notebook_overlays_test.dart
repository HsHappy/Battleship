import 'package:amiral_batti/core/constants.dart';
import 'package:amiral_batti/core/ship.dart';
import 'package:amiral_batti/main.dart';
import 'package:amiral_batti/ui/painters/notebook_cell_painter.dart';
import 'package:amiral_batti/ui/widgets/pencil_draw_overlay.dart';
import 'package:amiral_batti/ui/widgets/shot_stroke_overlay.dart';
import 'package:amiral_batti/ui/widgets/tactical_grid.dart';
import 'package:amiral_batti/view_models/game_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PencilDrawOverlay animates linear and L-shaped ships and settles',
      (tester) async {
    final s1 = Ship(
      id: 'carrier',
      name: 'Uçak Gemisi',
      coordinates: Ship.generateCoordinates(1, 1, 4, shape: 'L', isVertical: false),
    );

    final shipsNotifier = ValueNotifier<List<Ship>>([]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 300,
            child: ValueListenableBuilder<List<Ship>>(
              valueListenable: shipsNotifier,
              builder: (_, ships, _) => PencilDrawOverlay(
                gridSize: 10,
                ships: ships,
              ),
            ),
          ),
        ),
      ),
    );

    shipsNotifier.value = [s1];
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byKey(const Key('pencil-draw-canvas')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });


  testWidgets('PencilDrawOverlay handles rapid consecutive placements and clear mid-animation',
      (tester) async {
    final s1 = Ship(
      id: 's1',
      name: 'S1',
      coordinates: Ship.generateCoordinates(0, 0, 3, isVertical: false),
    );
    final s2 = Ship(
      id: 's2',
      name: 'S2',
      coordinates: Ship.generateCoordinates(3, 2, 2, isVertical: true),
    );

    final shipsNotifier = ValueNotifier<List<Ship>>([]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 300,
            child: ValueListenableBuilder<List<Ship>>(
              valueListenable: shipsNotifier,
              builder: (_, ships, _) => PencilDrawOverlay(
                gridSize: 10,
                ships: ships,
              ),
            ),
          ),
        ),
      ),
    );

    shipsNotifier.value = [s1];
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    // Rapid second placement mid-animation
    shipsNotifier.value = [s1, s2];
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    // Clear mid-animation ("Temizle")
    shipsNotifier.value = [];
    await tester.pump();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('ShotStrokeOverlay animates simultaneous 3x3 multi-cell burst and settles',
      (tester) async {
    final shotsNotifier = ValueNotifier<Map<String, CellStatus>>({});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 300,
            child: ValueListenableBuilder<Map<String, CellStatus>>(
              valueListenable: shotsNotifier,
              builder: (_, shots, _) => ShotStrokeOverlay(
                gridSize: 10,
                shots: shots,
              ),
            ),
          ),
        ),
      ),
    );

    final burst = <String, CellStatus>{};
    for (int r = 2; r <= 4; r++) {
      for (int c = 2; c <= 4; c++) {
        burst['$r,$c'] = (r == 3 && c == 3) ? CellStatus.hit : CellStatus.miss;
      }
    }
    shotsNotifier.value = burst;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byKey(const Key('shot-stroke-canvas')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });


  testWidgets('Overlays skip animation immediately when disableAnimations is true',
      (tester) async {
    final s1 = Ship(
      id: 's1',
      name: 'S1',
      coordinates: Ship.generateCoordinates(0, 0, 3, isVertical: false),
    );
    final shipsNotifier = ValueNotifier<List<Ship>>([]);
    final shotsNotifier = ValueNotifier<Map<String, CellStatus>>({});

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SizedBox(
              width: 300,
              height: 300,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ValueListenableBuilder<List<Ship>>(
                    valueListenable: shipsNotifier,
                    builder: (_, ships, _) => PencilDrawOverlay(
                      gridSize: 10,
                      ships: ships,
                    ),
                  ),
                  ValueListenableBuilder<Map<String, CellStatus>>(
                    valueListenable: shotsNotifier,
                    builder: (_, shots, _) => ShotStrokeOverlay(
                      gridSize: 10,
                      shots: shots,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    shipsNotifier.value = [s1];
    shotsNotifier.value = const {'1,1': CellStatus.hit};
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });


  testWidgets('NotebookCellPainter renders all cell statuses cleanly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (final status in CellStatus.values)
                SizedBox(
                  width: 32,
                  height: 32,
                  child: CustomPaint(
                    painter: NotebookCellPainter(
                      row: 1,
                      col: status.index,
                      hasShip: status == CellStatus.empty,
                      shot: status == CellStatus.empty ? null : status,
                      isObstacle: status == CellStatus.obstacle,
                      themeId: MapThemes.arctic.id,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('TacticalBoardPanel integrates PencilDrawOverlay and isolates hover notifications',
      (tester) async {
    final vm = GameViewModel(enableBotDelay: false, startInMenu: false);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 460,
            child: ListenableBuilder(
              listenable: vm,
              builder: (_, _) => TacticalBoardPanel(
                viewModel: vm,
                isDefenseFleet: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PencilDrawOverlay), findsOneWidget);

    var rootNotifications = 0;
    vm.addListener(() => rootNotifications++);
    vm.handleDefenseHover(1, 1);
    await tester.pump();
    expect(rootNotifications, 0);

    // Place a ship by tapping cell (0,0) -> triggers PencilDrawOverlay and settles
    await tester.tap(find.byKey(const Key('player-cell-0-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byKey(const Key('pencil-draw-canvas')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });


  testWidgets('TacticalBoardPanel 12x12 fits 360x640 mobile viewport without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
    vm.selectMenuBoardSize(12);
    vm.startGameFromMenu();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: TacticalBoardPanel(
              viewModel: vm,
              isDefenseFleet: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Full AmiralBattiApp 12x12 fits 360x640 mobile viewport in setup and battle',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final vm = GameViewModel(enableBotDelay: false, startInMenu: false);
    vm.selectMenuBoardSize(12);
    vm.startGameFromMenu();

    await tester.pumpWidget(AmiralBattiApp(viewModel: vm));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Randomize fleet & start battle -> verify battle phase on 360x640
    vm.randomizePlayerFleet();
    vm.handleSetupContinue();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PencilDrawOverlay hides underlying ship cells during draw phase and releases on finish',
      (tester) async {
    final s1 = Ship(
      id: 's1',
      name: 'S1',
      coordinates: Ship.generateCoordinates(2, 2, 3, isVertical: false),
    );
    final shipsNotifier = ValueNotifier<List<Ship>>([]);
    final hiddenCells = ValueNotifier<Set<String>>(const {});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 300,
            child: ValueListenableBuilder<List<Ship>>(
              valueListenable: shipsNotifier,
              builder: (_, ships, _) => PencilDrawOverlay(
                gridSize: 10,
                ships: ships,
                animatingCellsNotifier: hiddenCells,
              ),
            ),
          ),
        ),
      ),
    );

    shipsNotifier.value = [s1];
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(hiddenCells.value, containsAll(['2,2', '2,3', '2,4']));

    await tester.pumpAndSettle();
    expect(hiddenCells.value, isEmpty);
  });
}
