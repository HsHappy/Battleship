import 'package:flutter/material.dart';

import '../../core/board.dart';
import '../../core/constants.dart';
import '../../core/ship.dart';
import '../../view_models/game_view_model.dart';
import '../painters/notebook_cell_painter.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';
import 'pencil_draw_overlay.dart';
import 'shot_stroke_overlay.dart';

class TacticalBoardPanel extends StatefulWidget {
  final GameViewModel viewModel;
  final bool isDefenseFleet;
  final Widget? bottomFooter;

  const TacticalBoardPanel({
    super.key,
    required this.viewModel,
    required this.isDefenseFleet,
    this.bottomFooter,
  });

  @override
  State<TacticalBoardPanel> createState() => _TacticalBoardPanelState();
}

class _TacticalBoardPanelState extends State<TacticalBoardPanel> {
  final ValueNotifier<Set<String>> _animatingShotCells = ValueNotifier(const {});

  GameViewModel get viewModel => widget.viewModel;
  bool get isDefenseFleet => widget.isDefenseFleet;
  Widget? get bottomFooter => widget.bottomFooter;

  @override
  void dispose() {
    _animatingShotCells.dispose();
    super.dispose();
  }

  void _handleHoverPosition(Offset localPos, Size gridSizePx, int boardSize) {
    if (gridSizePx.width <= 0 || gridSizePx.height <= 0 || boardSize <= 0) {
      return;
    }
    final c = (localPos.dx / (gridSizePx.width / boardSize))
        .floor()
        .clamp(0, boardSize - 1);
    final r = (localPos.dy / (gridSizePx.height / boardSize))
        .floor()
        .clamp(0, boardSize - 1);
    if (isDefenseFleet) {
      viewModel.handleDefenseHover(r, c);
    } else {
      viewModel.handleTargetHover(r, c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Board board;
    if (viewModel.engine.phase == GamePhase.setup) {
      board = isDefenseFleet
          ? viewModel.getActiveSetupBoard()
          : viewModel.engine.opponentBoard;
    } else {
      board = isDefenseFleet
          ? viewModel.getActiveDefendingBoard()
          : viewModel.getActiveAttackingBoard();
    }

    final aliveCount = viewModel.engine.phase == GamePhase.setup
        ? viewModel.engine.fleetTemplates.length
        : board.ships.where((s) => !s.isSunk()).length;

    final title = isDefenseFleet
        ? viewModel.fleetBoardTitle
        : viewModel.radarBoardTitle;

    final size = board.size;
    final cellToShipId = isDefenseFleet
        ? <String, String>{
            for (final s in board.ships)
              for (final coord in s.coordinates) coord.key: s.id,
          }
        : const <String, String>{};
    final hoverListenable = isDefenseFleet
        ? viewModel.defenseHoverNotifier
        : viewModel.targetHoverNotifier;

    final isSetup = viewModel.engine.phase == GamePhase.setup;
    final isRadarLocked = !isDefenseFleet && isSetup;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Board Header written directly on the notebook page
          Container(
            padding: const EdgeInsets.only(bottom: 4),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: NotebookColors.inkGraphite.withValues(alpha: 0.28),
                  width: 1.2,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NotebookTypography.displayTitle(
                      size: 22,
                      color: isDefenseFleet
                          ? NotebookColors.inkBlue
                          : NotebookColors.inkRed,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: NotebookColors.postItYellow.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: NotebookColors.inkGraphite.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Kalan: $aliveCount Gemi',
                    style: NotebookTypography.label(
                      size: 12.5,
                      color: NotebookColors.inkGraphite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Square Grid Wrapper
          Flexible(
            child: AspectRatio(
              aspectRatio: 1.0,
              child: Column(
                children: [
                  // Column Labels Row
                  SizedBox(
                    height: 18,
                    child: Row(
                      children: [
                        const SizedBox(width: 18),
                        Expanded(
                          child: Row(
                            children: List.generate(size, (c) {
                              return Expanded(
                                child: Center(
                                  child: Text(
                                    '${c + 1}',
                                    style: NotebookTypography.coord(size: 11),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Row Labels + Grid Board
                  Expanded(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          child: Column(
                            children: List.generate(size, (r) {
                              return Expanded(
                                child: Center(
                                  child: Text(
                                    String.fromCharCode(65 + r),
                                    style: NotebookTypography.coord(size: 11),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: isRadarLocked
                              ? _buildRadarLockedOverlay()
                              : Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    RepaintBoundary(
                                      child: LayoutBuilder(
                                        builder: (context, constraints) {
                                          final gridPx = constraints.biggest;
                                          return MouseRegion(
                                            cursor: SystemMouseCursors.click,
                                            onHover: (e) =>
                                                _handleHoverPosition(
                                              e.localPosition,
                                              gridPx,
                                              size,
                                            ),
                                            onExit: (_) {
                                              if (isDefenseFleet) {
                                                viewModel.clearDefenseHover();
                                              } else {
                                                viewModel.clearTargetHover();
                                              }
                                            },
                                            child: SketchBorderBox(
                                              backgroundColor:
                                                  const Color(0x99FFFFFF),
                                              borderColor: NotebookColors
                                                  .inkGraphite
                                                  .withValues(alpha: 0.8),
                                              borderWidth: 1.6,
                                              borderRadius: 2.0,
                                              seed: isDefenseFleet ? 19 : 37,
                                              showShadow: false,
                                              child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  // Single unified CustomPaint for the entire board
                                                  ValueListenableBuilder<
                                                      GridCoord?>(
                                                    valueListenable:
                                                        hoverListenable,
                                                    builder: (context, _, _) {
                                                      return ValueListenableBuilder<
                                                          Set<String>>(
                                                        valueListenable:
                                                            _animatingShotCells,
                                                        builder: (
                                                          context,
                                                          hiddenShotKeys,
                                                          _,
                                                        ) {
                                                          final placementPreview =
                                                              isDefenseFleet
                                                                  ? viewModel
                                                                      .getPlacementPreview()
                                                                  : (
                                                                      validPreview:
                                                                          const <String>{},
                                                                      invalidPreview:
                                                                          const <String>{},
                                                                      lanePreview:
                                                                          const <String>{},
                                                                    );
                                                          final defenseHover =
                                                              isDefenseFleet
                                                                  ? viewModel
                                                                      .getDefenseHoverPreview()
                                                                  : (
                                                                      previewType:
                                                                          null,
                                                                      cells:
                                                                          const <String>{},
                                                                    );
                                                          final targetHover =
                                                              !isDefenseFleet
                                                                  ? viewModel
                                                                      .getTargetHoverPreview()
                                                                  : (
                                                                      previewType:
                                                                          null,
                                                                      cells:
                                                                          const <String>{},
                                                                    );

                                                          return CustomPaint(
                                                            painter:
                                                                _NotebookBoardGridPainter(
                                                              board: board,
                                                              isDefenseFleet:
                                                                  isDefenseFleet,
                                                              themeId: viewModel
                                                                  .engine
                                                                  .theme
                                                                  .id,
                                                              cellToShipId:
                                                                  cellToShipId,
                                                              shotsCount: board
                                                                  .shots.length,
                                                              scansCount: board
                                                                  .radarScans
                                                                  .length,
                                                              shieldsCount:
                                                                  board
                                                                      .shield
                                                                      .length,
                                                              shipsSignature:
                                                                  cellToShipId
                                                                      .keys
                                                                      .join(','),
                                                              hiddenShotKeys:
                                                                  hiddenShotKeys,
                                                              validPreview:
                                                                  placementPreview
                                                                      .validPreview,
                                                              invalidPreview:
                                                                  placementPreview
                                                                      .invalidPreview,
                                                              lanePreview:
                                                                  placementPreview
                                                                      .lanePreview,
                                                              defensePreviewType:
                                                                  defenseHover
                                                                      .previewType,
                                                              defensePreviewCells:
                                                                  defenseHover
                                                                      .cells,
                                                              targetPreviewType:
                                                                  targetHover
                                                                      .previewType,
                                                              targetPreviewCells:
                                                                  targetHover
                                                                      .cells,
                                                            ),
                                                            child:
                                                                const SizedBox
                                                                    .expand(),
                                                          );
                                                        },
                                                      );
                                                    },
                                                  ),

                                                  // Lightweight transparent tap targets (preserves cell Keys)
                                                  Column(
                                                    children: List.generate(
                                                      size,
                                                      (r) => Expanded(
                                                        child: Row(
                                                          children:
                                                              List.generate(
                                                            size,
                                                            (c) => Expanded(
                                                              child:
                                                                  GestureDetector(
                                                                key: Key(
                                                                  '${isDefenseFleet ? "player" : "opponent"}-cell-$r-$c',
                                                                ),
                                                                behavior:
                                                                    HitTestBehavior
                                                                        .opaque,
                                                                onSecondaryTap:
                                                                    viewModel
                                                                        .cancelSelectedAbility,
                                                                onTap: () {
                                                                  if (isDefenseFleet) {
                                                                    if (viewModel
                                                                            .engine
                                                                            .phase ==
                                                                        GamePhase
                                                                            .setup) {
                                                                      viewModel
                                                                          .handlePlacementClick(
                                                                        r,
                                                                        c,
                                                                      );
                                                                    } else if (viewModel
                                                                            .engine
                                                                            .phase ==
                                                                        GamePhase
                                                                            .battle) {
                                                                      viewModel
                                                                          .handleDefenseCellClick(
                                                                        r,
                                                                        c,
                                                                      );
                                                                    }
                                                                  } else {
                                                                    viewModel
                                                                        .handlePlayerAction(
                                                                      r,
                                                                      c,
                                                                    );
                                                                  }
                                                                },
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),

                                    // Pencil Drawing Overlay (Defense board during setup)
                                    if (isDefenseFleet && isSetup)
                                      ValueListenableBuilder<GridCoord?>(
                                        valueListenable:
                                            viewModel.defenseHoverNotifier,
                                        builder: (context, hoverCoord, _) {
                                          final preview =
                                              viewModel.getPlacementPreview();
                                          return PencilDrawOverlay(
                                            gridSize: size,
                                            ships: board.ships,
                                            hoverCell: viewModel
                                                        .selectedShipTemplate !=
                                                    null
                                                ? hoverCoord
                                                : null,
                                            isHoverValid:
                                                preview.invalidPreview.isEmpty,
                                          );
                                        },
                                      ),

                                    // Animated Pen-Stroke Shot Overlay (Battle phase)
                                    if (!isSetup)
                                      ShotStrokeOverlay(
                                        gridSize: size,
                                        shots: board.shots,
                                        animatingCellsNotifier:
                                            _animatingShotCells,
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          ?bottomFooter,
        ],
      ),
    );
  }

  Widget _buildRadarLockedOverlay() {
    return Container(
      key: const Key('radar-locked-overlay'),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF2),
        border: Border.all(
          color: NotebookColors.inkGraphite.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F2B3440),
            offset: Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 2,
            child: Transform.rotate(
              angle: -0.32,
              child: Container(
                width: 46,
                height: 11,
                decoration: BoxDecoration(
                  color: NotebookColors.postItYellow.withValues(alpha: 0.92),
                  border: Border.all(
                    color: NotebookColors.inkAmber.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 2,
            child: Transform.rotate(
              angle: 0.28,
              child: Container(
                width: 46,
                height: 11,
                decoration: BoxDecoration(
                  color: NotebookColors.postItYellow.withValues(alpha: 0.92),
                  border: Border.all(
                    color: NotebookColors.inkAmber.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SİS PERDESİ',
                      style: NotebookTypography.displayTitle(
                        size: 28,
                        color: NotebookColors.inkGraphite,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Donanmanı çizip savaşı başlat',
                      textAlign: TextAlign.center,
                      style: NotebookTypography.body(
                        size: 14,
                        color: NotebookColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the entire N×N board in a single Canvas pass (replacing 100–144
/// individual CustomPaint + ValueListenableBuilder widgets for instant frame-1
/// arena mounting and silky 60+ FPS page-turn transitions).
class _NotebookBoardGridPainter extends CustomPainter {
  final Board board;
  final bool isDefenseFleet;
  final String themeId;
  final Map<String, String> cellToShipId;
  final int shotsCount;
  final int scansCount;
  final int shieldsCount;
  final String shipsSignature;
  final Set<String> hiddenShotKeys;
  final Set<String> validPreview;
  final Set<String> invalidPreview;
  final Set<String> lanePreview;
  final String? defensePreviewType;
  final Set<String> defensePreviewCells;
  final String? targetPreviewType;
  final Set<String> targetPreviewCells;

  const _NotebookBoardGridPainter({
    required this.board,
    required this.isDefenseFleet,
    required this.themeId,
    required this.cellToShipId,
    required this.shotsCount,
    required this.scansCount,
    required this.shieldsCount,
    required this.shipsSignature,
    required this.hiddenShotKeys,
    required this.validPreview,
    required this.invalidPreview,
    required this.lanePreview,
    required this.defensePreviewType,
    required this.defensePreviewCells,
    required this.targetPreviewType,
    required this.targetPreviewCells,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = board.size;
    if (n <= 0 || size.width <= 0 || size.height <= 0) return;

    final cellW = size.width / n;
    final cellH = size.height / n;
    final cellSize = Size(cellW, cellH);

    // 1. Draw the entire N×N blue graph grid in 2*(N+1) lines (instead of N*N drawRects)
    final gridPaint = Paint()
      ..color = NotebookColors.gridLine.withValues(alpha: 0.72)
      ..strokeWidth = 0.9;
    for (int i = 0; i <= n; i++) {
      final x = i * cellW;
      final y = i * cellH;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 2. Only invoke NotebookCellPainter for cells that actually have content or preview
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final key = '$r,$c';
        final shipId = cellToShipId[key];
        final hasShip = shipId != null;
        final rawShot = board.shots[key];
        final visibleShot = hiddenShotKeys.contains(key) ? null : rawShot;
        final scan = board.radarScans[key];
        final isObstacle = board.isObstacle(r, c);
        final isShielded = isDefenseFleet && board.isShielded(r, c);
        final isValid = validPreview.contains(key);
        final isInvalid = invalidPreview.contains(key);
        final isLane = lanePreview.contains(key);
        final defType =
            defensePreviewCells.contains(key) ? defensePreviewType : null;
        final tgtType =
            targetPreviewCells.contains(key) ? targetPreviewType : null;

        if (!hasShip &&
            visibleShot == null &&
            scan == null &&
            !isObstacle &&
            !isShielded &&
            !isValid &&
            !isInvalid &&
            !isLane &&
            defType == null &&
            tgtType == null) {
          continue;
        }

        final painter = NotebookCellPainter(
          row: r,
          col: c,
          hasShip: hasShip,
          sameShipTop: hasShip && cellToShipId['${r - 1},$c'] == shipId,
          sameShipBottom: hasShip && cellToShipId['${r + 1},$c'] == shipId,
          sameShipLeft: hasShip && cellToShipId['$r,${c - 1}'] == shipId,
          sameShipRight: hasShip && cellToShipId['$r,${c + 1}'] == shipId,
          shot: visibleShot,
          scan: scan,
          isObstacle: isObstacle,
          themeId: themeId,
          isShielded: isShielded,
          isPlacementValid: isValid,
          isPlacementInvalid: isInvalid,
          isLanePreview: isLane,
          defensePreviewType: defType,
          targetPreviewType: tgtType,
        );

        canvas.save();
        canvas.translate(c * cellW, r * cellH);
        painter.paint(canvas, cellSize);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NotebookBoardGridPainter old) {
    return board != old.board ||
        isDefenseFleet != old.isDefenseFleet ||
        themeId != old.themeId ||
        shotsCount != old.shotsCount ||
        scansCount != old.scansCount ||
        shieldsCount != old.shieldsCount ||
        shipsSignature != old.shipsSignature ||
        hiddenShotKeys.length != old.hiddenShotKeys.length ||
        !_sameSet(hiddenShotKeys, old.hiddenShotKeys) ||
        !_sameSet(validPreview, old.validPreview) ||
        !_sameSet(invalidPreview, old.invalidPreview) ||
        !_sameSet(lanePreview, old.lanePreview) ||
        defensePreviewType != old.defensePreviewType ||
        !_sameSet(defensePreviewCells, old.defensePreviewCells) ||
        targetPreviewType != old.targetPreviewType ||
        !_sameSet(targetPreviewCells, old.targetPreviewCells);
  }

  static bool _sameSet(Set<String> a, Set<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (final v in a) {
      if (!b.contains(v)) return false;
    }
    return true;
  }
}
