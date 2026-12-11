import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Deterministic hand-drawn drawing helpers for the school graph-paper theme.
class SketchPrimitives {
  /// Returns a deterministic pseudo-random value in [-1.0, 1.0] for [seed].
  static double _signedNoise(int seed) {
    final x = math.sin(seed * 12.9898 + 78.233) * 43758.5453;
    final frac = x - x.floorToDouble();
    return frac * 2.0 - 1.0;
  }

  /// Offsets [point] deterministically within +/-[jitter] pixels using [seed].
  static Offset jitteredPoint(
    Offset point, {
    required int seed,
    double jitter = 1.1,
  }) {
    final dx = _signedNoise(seed * 17 + 3) * jitter;
    final dy = _signedNoise(seed * 31 + 11) * jitter;
    return Offset(point.dx + dx, point.dy + dy);
  }

  /// Draws a slightly curved hand-drawn line from [p1] to [p2].
  static void drawSketchLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Paint paint, {
    int seed = 1,
    double jitter = 0.9,
    double progress = 1.0,
  }) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final start = jitteredPoint(p1, seed: seed, jitter: jitter * 0.6);
    final end = jitteredPoint(p2, seed: seed + 7, jitter: jitter * 0.6);
    final mid = Offset(
      (start.dx + end.dx) / 2 + _signedNoise(seed + 19) * jitter,
      (start.dy + end.dy) / 2 + _signedNoise(seed + 23) * jitter,
    );

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);

    if (clamped >= 1.0) {
      canvas.drawPath(path, paint);
      return;
    }

    for (final metric in path.computeMetrics()) {
      final sub = metric.extractPath(0, metric.length * clamped);
      canvas.drawPath(sub, paint);
    }
  }

  /// Draws a hand-sketched rectangle (4 independent organic strokes).
  static void drawSketchRect(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    int seed = 1,
    double jitter = 0.85,
  }) {
    drawSketchLine(canvas, rect.topLeft, rect.topRight, paint,
        seed: seed + 1, jitter: jitter);
    drawSketchLine(canvas, rect.topRight, rect.bottomRight, paint,
        seed: seed + 2, jitter: jitter);
    drawSketchLine(canvas, rect.bottomRight, rect.bottomLeft, paint,
        seed: seed + 3, jitter: jitter);
    drawSketchLine(canvas, rect.bottomLeft, rect.topLeft, paint,
        seed: seed + 4, jitter: jitter);
  }

  /// Draws 45-degree diagonal pencil hatching clipped inside [rect].
  static void drawHatching(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    double spacing = 6.0,
    int seed = 1,
    double progress = 1.0,
  }) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    canvas.save();
    canvas.clipRect(rect);
    final totalSpan = rect.width + rect.height;
    final maxOffset = totalSpan * clamped;
    int idx = 0;
    for (double d = -rect.height; d < rect.width + rect.height; d += spacing) {
      final currentSpan = d + rect.height;
      if (currentSpan > maxOffset) break;
      final start = Offset(rect.left + d, rect.top);
      final end = Offset(rect.left + d - rect.height, rect.bottom);
      drawSketchLine(
        canvas,
        start,
        end,
        paint,
        seed: seed + idx * 5,
        jitter: 0.45,
      );
      idx++;
    }
    canvas.restore();
  }

  /// Builds a smooth, C1-continuous back-and-forth diagonal pencil scribble
  /// using a quadratic midpoint spline so every turnaround is a soft rounded
  /// wrist loop rather than a sharp angular corner.
  static Path buildScribblePath(
    Rect rect, {
    required int seed,
    int passes = 11,
  }) {
    final path = Path();
    if (rect.width <= 1 || rect.height <= 1 || passes <= 1) return path;

    const pad = 0.06;
    final pts = <Offset>[];

    // Slight per-cell angle wobble so adjacent cells never look stamped
    final skew = _signedNoise(seed + 5) * 0.08;

    // Start near top-left
    pts.add(
      Offset(
        rect.left + rect.width * (pad + 0.05 + _signedNoise(seed + 1) * 0.03),
        rect.top + rect.height * (pad + 0.05 + _signedNoise(seed + 2) * 0.03),
      ),
    );

    for (int i = 0; i < passes; i++) {
      // Sweep diagonal parameter u smoothly from top-left (0) to bottom-right (1)
      final u = (i + 0.5) / passes;
      final diagSum = 2.0 * (pad + u * (1.0 - 2.0 * pad));

      final xHi = (diagSum - pad + skew).clamp(pad, 1.0 - pad);
      final yHi = (diagSum - xHi).clamp(pad, 1.0 - pad);

      final yLo = (diagSum - pad - skew).clamp(pad, 1.0 - pad);
      final xLo = (diagSum - yLo).clamp(pad, 1.0 - pad);

      final jx = _signedNoise(seed + i * 19 + 7) * 0.04;
      final jy = _signedNoise(seed + i * 29 + 13) * 0.04;

      // Alternate sides on each pass -> genuine continuous back-and-forth
      final targetX = i.isEven ? xHi : xLo;
      final targetY = i.isEven ? yHi : yLo;

      pts.add(
        Offset(
          rect.left + rect.width * (targetX + jx).clamp(0.04, 0.96),
          rect.top + rect.height * (targetY + jy).clamp(0.04, 0.96),
        ),
      );
    }

    // Finish near bottom-right
    pts.add(
      Offset(
        rect.right - rect.width * (pad + 0.04 + _signedNoise(seed + 97) * 0.03),
        rect.bottom -
            rect.height * (pad + 0.04 + _signedNoise(seed + 101) * 0.03),
      ),
    );

    // Quadratic midpoint spline: smooth rounded U-turns with zero sharp corners
    path.moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length - 1; i++) {
      final curr = pts[i];
      final next = pts[i + 1];
      final mid = Offset((curr.dx + next.dx) * 0.5, (curr.dy + next.dy) * 0.5);
      path.quadraticBezierTo(curr.dx, curr.dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  /// Draws the continuous diagonal scribble inside [rect], clipped to [progress]
  /// in [0..1] for animated pencil-filling.
  static void drawScribbleFill(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    required int seed,
    int passes = 11,
    double progress = 1.0,
  }) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final path = buildScribblePath(rect, seed: seed, passes: passes);
    if (clamped >= 1.0) {
      canvas.drawPath(path, paint);
      return;
    }

    for (final metric in path.computeMetrics()) {
      final sub = metric.extractPath(0, metric.length * clamped);
      canvas.drawPath(sub, paint);
    }
  }

  /// Samples the exact [Offset] along the scribble path at [progress] in [0..1]
  /// so the animated pencil tip tracks the back-and-forth scribble motion.
  static Offset sampleScribblePoint(
    Rect rect, {
    required double progress,
    required int seed,
    int passes = 11,
  }) {
    final path = buildScribblePath(rect, seed: seed, passes: passes);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return rect.center;
    final metric = metrics.first;
    final dist = (metric.length * progress.clamp(0.0, 1.0))
        .clamp(0.0, metric.length);
    return metric.getTangentForOffset(dist)?.position ?? rect.center;
  }

  /// Draws a red grading-pen cross (X) with slight organic curvature.
  /// [progress] in [0..1]: 0..0.5 draws first stroke, 0.5..1.0 draws second.
  static void drawRedCross(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    double progress = 1.0,
    int seed = 1,
  }) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final inset = math.min(rect.width, rect.height) * 0.2;
    final inner = rect.deflate(inset);

    final p1 = (clamped * 2.0).clamp(0.0, 1.0);
    drawSketchLine(
      canvas,
      inner.topLeft,
      inner.bottomRight,
      paint,
      seed: seed + 11,
      jitter: 1.0,
      progress: p1,
    );

    if (clamped > 0.5) {
      final p2 = ((clamped - 0.5) * 2.0).clamp(0.0, 1.0);
      drawSketchLine(
        canvas,
        inner.topRight,
        inner.bottomLeft,
        paint,
        seed: seed + 29,
        jitter: 1.0,
        progress: p2,
      );
    }
  }

  /// Draws a small ballpoint miss dot / short diagonal tick.
  static void drawInkDot(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint, {
    double progress = 1.0,
    int seed = 1,
  }) {
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final c = jitteredPoint(center, seed: seed, jitter: 0.6);
    final fillPaint = Paint()
      ..color = paint.color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(c, radius * clamped, fillPaint);
  }

  /// Draws a slightly imperfect hand-drawn circle (radar scan / pill highlight).
  static void drawSketchCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint, {
    int seed = 1,
    double jitter = 0.8,
  }) {
    const segments = 16;
    final path = Path();
    for (int i = 0; i <= segments; i++) {
      final angle = (i / segments) * math.pi * 2;
      final r = radius + _signedNoise(seed + i * 7) * jitter;
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(path, paint);
  }
}

/// Paper card container with a subtle hand-drawn graphite border and crisp
/// paper edge shadow (replaces dark neon glassmorphism panels).
class SketchBorderBox extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final int seed;
  final bool showShadow;

  const SketchBorderBox({
    super.key,
    required this.child,
    this.backgroundColor = const Color(0xF2FFFFFF),
    this.borderColor = const Color(0xFF2B3440),
    this.borderWidth = 1.25,
    this.padding,
    this.margin,
    this.borderRadius = 4.0,
    this.seed = 7,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: Color(0x1A2B3440),
                  offset: Offset(2, 2),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _SketchBoxBorderPainter(
          color: borderColor,
          strokeWidth: borderWidth,
          seed: seed,
        ),
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      ),
    );
  }
}

class _SketchBoxBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int seed;

  const _SketchBoxBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final rect = Offset.zero & size;
    SketchPrimitives.drawSketchRect(
      canvas,
      rect.deflate(strokeWidth * 0.5),
      paint,
      seed: seed,
      jitter: 0.75,
    );
  }

  @override
  bool shouldRepaint(covariant _SketchBoxBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.seed != seed;
  }
}
