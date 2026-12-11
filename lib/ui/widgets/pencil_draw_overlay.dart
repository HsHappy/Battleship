import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/ship.dart';
import '../painters/pencil_painter.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

/// Non-blocking overlay mounted over the defense grid that animates a yellow
/// graphite pencil sketching newly placed ships along their exact coordinates.
///
/// During the draw phase (`0.0..0.78`), masks the actively-drawing ship cells
/// and renders the exact same contour + 2-layer graphite scribble progressively
/// so there is never any double-drawing overlap with the static grid underneath.
/// At `0.78..1.0`, hands off seamlessly to the static cells while the pencil
/// lifts and fades away.
class PencilDrawOverlay extends StatefulWidget {
  final int gridSize;
  final List<Ship> ships;
  final GridCoord? hoverCell;
  final bool isHoverValid;
  final ValueNotifier<Set<String>>? animatingCellsNotifier;

  const PencilDrawOverlay({
    super.key,
    required this.gridSize,
    required this.ships,
    this.hoverCell,
    this.isHoverValid = true,
    this.animatingCellsNotifier,
  });

  @override
  State<PencilDrawOverlay> createState() => _PencilDrawOverlayState();
}

class _PencilDrawOverlayState extends State<PencilDrawOverlay>
    with SingleTickerProviderStateMixin {
  static const double _drawPhaseEnd = 0.78;

  late final AnimationController _controller;
  Set<String> _knownShipSignatures = {};
  List<Ship> _activeShips = const [];
  List<GridCoord> _activeCoords = const [];
  bool _isAnimating = false;
  bool _releasedCells = false;

  @override
  void initState() {
    super.initState();
    _knownShipSignatures = _signaturesFor(widget.ships);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )
      ..addListener(_handleTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _clearAnimatingCells();
          setState(() {
            _isAnimating = false;
            _activeShips = const [];
            _activeCoords = const [];
          });
        }
      });
  }

  void _handleTick() {
    if (_isAnimating && !_releasedCells && _controller.value >= _drawPhaseEnd) {
      _releasedCells = true;
      _clearAnimatingCells();
    }
  }

  void _setAnimatingCells(Set<String> keys) {
    final notifier = widget.animatingCellsNotifier;
    if (notifier == null) return;
    scheduleMicrotask(() {
      if (mounted && _isAnimating && !_releasedCells) {
        notifier.value = keys;
      }
    });
  }

  void _clearAnimatingCells() {
    final notifier = widget.animatingCellsNotifier;
    if (notifier == null) return;
    if (notifier.value.isNotEmpty) {
      notifier.value = const {};
    }
  }

  Set<String> _signaturesFor(List<Ship> ships) {
    return {
      for (final s in ships)
        '${s.id}:${s.coordinates.map((c) => c.key).join("|")}',
    };
  }

  @override
  void didUpdateWidget(covariant PencilDrawOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentSigs = _signaturesFor(widget.ships);

    if (widget.ships.isEmpty) {
      _knownShipSignatures = const {};
      if (_isAnimating || _controller.isAnimating) {
        _controller.stop();
        _controller.reset();
        _isAnimating = false;
        _activeShips = const [];
        _activeCoords = const [];
        _releasedCells = true;
        scheduleMicrotask(_clearAnimatingCells);
      }
      return;
    }

    final addedShips = <Ship>[];
    for (final s in widget.ships) {
      final sig = '${s.id}:${s.coordinates.map((c) => c.key).join("|")}';
      if (!_knownShipSignatures.contains(sig)) {
        addedShips.add(s);
      }
    }
    _knownShipSignatures = currentSigs;

    if (addedShips.isEmpty) return;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
      _controller.reset();
      _isAnimating = false;
      _activeShips = const [];
      _activeCoords = const [];
      _releasedCells = true;
      scheduleMicrotask(_clearAnimatingCells);
      return;
    }

    final coords = <GridCoord>[
      for (final s in addedShips) ...s.coordinates,
    ];
    if (coords.isEmpty) return;

    _controller.duration = Duration(
      milliseconds: addedShips.length > 1 ? 620 : 560,
    );
    _activeShips = addedShips;
    _activeCoords = coords;
    _isAnimating = true;
    _releasedCells = false;
    _setAnimatingCells({for (final c in coords) c.key});
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_isAnimating && widget.hoverCell == null) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            key: const Key('pencil-draw-canvas'),
            painter: _PencilDrawCanvasPainter(
              gridSize: widget.gridSize,
              activeShips: _activeShips,
              activeCoords: _activeCoords,
              progress: _controller.value,
              isAnimating: _isAnimating,
              hoverCell: widget.hoverCell,
              isHoverValid: widget.isHoverValid,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _PencilDrawCanvasPainter extends CustomPainter {
  static const double _drawPhaseEnd = 0.78;
  static const Color _charcoalLead = Color(0xFF1F242B);

  final int gridSize;
  final List<Ship> activeShips;
  final List<GridCoord> activeCoords;
  final double progress;
  final bool isAnimating;
  final GridCoord? hoverCell;
  final bool isHoverValid;

  const _PencilDrawCanvasPainter({
    required this.gridSize,
    required this.activeShips,
    required this.activeCoords,
    required this.progress,
    required this.isAnimating,
    required this.hoverCell,
    required this.isHoverValid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (gridSize <= 0 || size.width <= 0 || size.height <= 0) return;
    final cellW = size.width / gridSize;
    final cellH = size.height / gridSize;
    final pencilScale = (math.min(cellW, cellH) / 34.0).clamp(0.55, 1.15);

    if (isAnimating && activeCoords.isNotEmpty) {
      final drawT = (progress / _drawPhaseEnd).clamp(0.0, 1.0);
      final isLiftPhase = progress >= _drawPhaseEnd;
      final liftT = isLiftPhase
          ? ((progress - _drawPhaseEnd) / (1.0 - _drawPhaseEnd)).clamp(0.0, 1.0)
          : 0.0;

      final totalCells = activeCoords.length;
      final scaledIndex = drawT * totalCells;
      final activeIndex = scaledIndex.floor().clamp(0, totalCells - 1);
      final localT = isLiftPhase ? 1.0 : (scaledIndex - activeIndex).clamp(0.0, 1.0);

      // Build ship membership map so borders match NotebookCellPainter 1:1
      final cellToShipId = <String, String>{
        for (final s in activeShips)
          for (final c in s.coordinates) c.key: s.id,
      };

      // During draw phase only: mask underlying static cells cleanly and draw
      // progressively so there is ZERO double-drawing overlap.
      if (!isLiftPhase) {
        final paperMask = Paint()..color = NotebookColors.paperPanel;
        final cellGridPaint = Paint()
          ..color = NotebookColors.gridLine.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9;

        for (final coord in activeCoords) {
          final rect = Rect.fromLTWH(
            coord.c * cellW,
            coord.r * cellH,
            cellW,
            cellH,
          );
          canvas.drawRect(rect, paperMask);
          canvas.drawRect(rect, cellGridPaint);
        }

        // Draw progressive scribble + outline for cells reached so far
        final softShadePaint = Paint()
          ..color = _charcoalLead.withValues(alpha: 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cellW * 0.135).clamp(2.4, 4.8)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

        final scribblePaint = Paint()
          ..color = _charcoalLead.withValues(alpha: 0.88)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (cellW * 0.082).clamp(1.5, 2.7)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

        final dividerPaint = Paint()
          ..color = NotebookColors.inkGraphite.withValues(alpha: 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..strokeCap = StrokeCap.round;

        final outlinePaint = Paint()
          ..color = NotebookColors.inkGraphite.withValues(alpha: 0.86)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, cellW * 0.06)
          ..strokeCap = StrokeCap.round;

        for (int i = 0; i <= activeIndex; i++) {
          final coord = activeCoords[i];
          final rect = Rect.fromLTWH(
            coord.c * cellW,
            coord.r * cellH,
            cellW,
            cellH,
          );
          final shipId = cellToShipId[coord.key];
          final sameTop = cellToShipId['${coord.r - 1},${coord.c}'] == shipId;
          final sameBottom =
              cellToShipId['${coord.r + 1},${coord.c}'] == shipId;
          final sameLeft = cellToShipId['${coord.r},${coord.c - 1}'] == shipId;
          final sameRight = cellToShipId['${coord.r},${coord.c + 1}'] == shipId;

          final inset = math.max(1.5, cellW * 0.06);
          final inner = Rect.fromLTRB(
            sameLeft ? rect.left : rect.left + inset,
            sameTop ? rect.top : rect.top + inset,
            sameRight ? rect.right : rect.right - inset,
            sameBottom ? rect.bottom : rect.bottom - inset,
          );

          final segT = i < activeIndex ? 1.0 : localT;
          final baseSeed = coord.r * 31 + coord.c * 17 + 5;

          SketchPrimitives.drawScribbleFill(
            canvas,
            inner,
            softShadePaint,
            seed: baseSeed + 13,
            passes: 11,
            progress: segT,
          );
          SketchPrimitives.drawScribbleFill(
            canvas,
            inner,
            scribblePaint,
            seed: baseSeed + 13,
            passes: 11,
            progress: segT,
          );

          // Draw matching box borders progressively as cell completes
          final borderT = (segT * 1.25).clamp(0.0, 1.0);
          if (sameRight) {
            SketchPrimitives.drawSketchLine(
              canvas,
              inner.topRight,
              inner.bottomRight,
              dividerPaint,
              seed: baseSeed + 21,
              jitter: 0.35,
              progress: borderT,
            );
          }
          if (sameBottom) {
            SketchPrimitives.drawSketchLine(
              canvas,
              inner.bottomLeft,
              inner.bottomRight,
              dividerPaint,
              seed: baseSeed + 22,
              jitter: 0.35,
              progress: borderT,
            );
          }
          if (!sameTop) {
            SketchPrimitives.drawSketchLine(
              canvas,
              inner.topLeft,
              inner.topRight,
              outlinePaint,
              seed: baseSeed + 1,
              jitter: 0.65,
              progress: borderT,
            );
          }
          if (!sameBottom) {
            SketchPrimitives.drawSketchLine(
              canvas,
              inner.bottomLeft,
              inner.bottomRight,
              outlinePaint,
              seed: baseSeed + 2,
              jitter: 0.65,
              progress: borderT,
            );
          }
          if (!sameLeft) {
            SketchPrimitives.drawSketchLine(
              canvas,
              inner.topLeft,
              inner.bottomLeft,
              outlinePaint,
              seed: baseSeed + 3,
              jitter: 0.65,
              progress: borderT,
            );
          }
          if (!sameRight) {
            SketchPrimitives.drawSketchLine(
              canvas,
              inner.topRight,
              inner.bottomRight,
              outlinePaint,
              seed: baseSeed + 4,
              jitter: 0.65,
              progress: borderT,
            );
          }
        }
      }

      // Pencil tip tracks the active scribble cell, then lifts smoothly
      final currentCoord = activeCoords[activeIndex];
      final currentRect = Rect.fromLTWH(
        currentCoord.c * cellW,
        currentCoord.r * cellH,
        cellW,
        cellH,
      );
      final shipId = cellToShipId[currentCoord.key];
      final sameTop =
          cellToShipId['${currentCoord.r - 1},${currentCoord.c}'] == shipId;
      final sameBottom =
          cellToShipId['${currentCoord.r + 1},${currentCoord.c}'] == shipId;
      final sameLeft =
          cellToShipId['${currentCoord.r},${currentCoord.c - 1}'] == shipId;
      final sameRight =
          cellToShipId['${currentCoord.r},${currentCoord.c + 1}'] == shipId;
      final inset = math.max(1.5, cellW * 0.06);
      final activeInner = Rect.fromLTRB(
        sameLeft ? currentRect.left : currentRect.left + inset,
        sameTop ? currentRect.top : currentRect.top + inset,
        sameRight ? currentRect.right : currentRect.right - inset,
        sameBottom ? currentRect.bottom : currentRect.bottom - inset,
      );
      final activeSeed = currentCoord.r * 31 + currentCoord.c * 17 + 18;
      final tip = SketchPrimitives.sampleScribblePoint(
        activeInner,
        progress: localT,
        seed: activeSeed,
        passes: 11,
      );

      PencilPainter.drawPencil(
        canvas,
        tip: tip,
        scale: pencilScale,
        opacity: 1.0 - liftT,
        liftOffset: liftT * 14.0,
        angleRad: -math.pi / 4 + math.sin(drawT * 28.0) * 0.06 * (1.0 - liftT),
      );
      return;
    }

    // Subtle desktop hover cursor-hint when idle
    if (hoverCell != null) {
      final tip = Offset(
        hoverCell!.c * cellW + cellW * 0.55,
        hoverCell!.r * cellH + cellH * 0.45,
      );
      PencilPainter.drawPencil(
        canvas,
        tip: tip,
        scale: pencilScale * 0.85,
        opacity: isHoverValid ? 0.78 : 0.45,
        liftOffset: 3.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PencilDrawCanvasPainter old) {
    return progress != old.progress ||
        isAnimating != old.isAnimating ||
        hoverCell != old.hoverCell ||
        isHoverValid != old.isHoverValid ||
        activeCoords.length != old.activeCoords.length ||
        gridSize != old.gridSize;
  }
}
