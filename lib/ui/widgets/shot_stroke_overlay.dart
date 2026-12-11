import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

/// Non-blocking overlay that animates newly added combat shots (hit X / miss dot)
/// simultaneously over ~220ms without blocking rapid clicks or multi-cell bursts.
class ShotStrokeOverlay extends StatefulWidget {
  final int gridSize;
  final Map<String, CellStatus> shots;
  final ValueNotifier<Set<String>>? animatingCellsNotifier;

  const ShotStrokeOverlay({
    super.key,
    required this.gridSize,
    required this.shots,
    this.animatingCellsNotifier,
  });

  @override
  State<ShotStrokeOverlay> createState() => _ShotStrokeOverlayState();
}

class _ShotStrokeOverlayState extends State<ShotStrokeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Map<String, CellStatus> _knownShots = {};
  Map<String, CellStatus> _activeBurst = {};
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _knownShots = Map<String, CellStatus>.from(widget.shots);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          final notifier = widget.animatingCellsNotifier;
          if (notifier != null && notifier.value.isNotEmpty) {
            notifier.value = const {};
          }
          setState(() {
            _isAnimating = false;
            _activeBurst = {};
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant ShotStrokeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.shots.isEmpty) {
      _knownShots = {};
      if (_isAnimating || _controller.isAnimating) {
        _controller.stop();
        _controller.reset();
        _isAnimating = false;
        _activeBurst = {};
      }
      return;
    }

    final newlyAdded = <String, CellStatus>{};
    widget.shots.forEach((key, status) {
      if (_knownShots[key] != status) {
        newlyAdded[key] = status;
      }
    });
    _knownShots = Map<String, CellStatus>.from(widget.shots);

    if (newlyAdded.isEmpty) return;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.reset();
      _isAnimating = false;
      _activeBurst = {};
      return;
    }

    _activeBurst = newlyAdded;
    _isAnimating = true;
    final notifier = widget.animatingCellsNotifier;
    if (notifier != null) {
      final keys = newlyAdded.keys.toSet();
      scheduleMicrotask(() {
        if (mounted && _isAnimating) {
          notifier.value = keys;
        }
      });
    }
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
          if (!_isAnimating || _activeBurst.isEmpty) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            key: const Key('shot-stroke-canvas'),
            painter: _ShotStrokeCanvasPainter(
              gridSize: widget.gridSize,
              burst: _activeBurst,
              progress: _controller.value,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _ShotStrokeCanvasPainter extends CustomPainter {
  final int gridSize;
  final Map<String, CellStatus> burst;
  final double progress;

  const _ShotStrokeCanvasPainter({
    required this.gridSize,
    required this.burst,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (gridSize <= 0 || size.width <= 0 || size.height <= 0) return;
    final cellW = size.width / gridSize;
    final cellH = size.height / gridSize;

    burst.forEach((key, status) {
      final parts = key.split(',');
      if (parts.length != 2) return;
      final r = int.tryParse(parts[0]);
      final c = int.tryParse(parts[1]);
      if (r == null || c == null) return;

      final rect = Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH);
      final seed = r * 31 + c * 17 + 61;

      if (status == CellStatus.hit || status == CellStatus.sunk) {
        // Red pen flash highlight + animated X stroke
        canvas.drawRect(
          rect.deflate(1),
          Paint()
            ..color = NotebookColors.inkRed
                .withValues(alpha: 0.22 * (1.0 - progress)),
        );
        SketchPrimitives.drawRedCross(
          canvas,
          rect,
          Paint()
            ..color = NotebookColors.inkRed
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, cellW * 0.09)
            ..strokeCap = StrokeCap.round,
          progress: progress,
          seed: seed,
        );
      } else if (status == CellStatus.miss) {
        SketchPrimitives.drawInkDot(
          canvas,
          rect.center,
          math.min(cellW, cellH) * 0.17,
          Paint()..color = NotebookColors.inkBlue,
          progress: progress,
          seed: seed,
        );
      }
    });
  }

  @override
  bool shouldRepaint(covariant _ShotStrokeCanvasPainter old) {
    return progress != old.progress ||
        burst.length != old.burst.length ||
        gridSize != old.gridSize;
  }
}
