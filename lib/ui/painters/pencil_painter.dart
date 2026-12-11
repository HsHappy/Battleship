import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/notebook_theme.dart';

/// Draws a classic yellow wooden graphite pencil anchored at its tip [tip].
class PencilPainter {
  static void drawPencil(
    Canvas canvas, {
    required Offset tip,
    double scale = 1.0,
    double opacity = 1.0,
    double liftOffset = 0.0,
    double angleRad = -math.pi / 4,
  }) {
    if (opacity <= 0.01) return;

    canvas.save();
    canvas.translate(tip.dx + liftOffset * 0.6, tip.dy - liftOffset);
    canvas.rotate(angleRad);
    canvas.scale(scale, scale);

    final a = opacity.clamp(0.0, 1.0);

    // Subtle soft pencil shadow on the paper
    final shadowPaint = Paint()
      ..color = NotebookColors.inkGraphite.withValues(alpha: 0.14 * a)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(4, 3, 44, 7),
        const Radius.circular(3),
      ),
      shadowPaint,
    );

    // Graphite tip (0..5)
    final graphiteTip = Path()
      ..moveTo(0, 0)
      ..lineTo(5.5, -2.0)
      ..lineTo(5.5, 2.0)
      ..close();
    canvas.drawPath(
      graphiteTip,
      Paint()..color = NotebookColors.inkGraphite.withValues(alpha: a),
    );

    // Sharpened wood cone (5.5..14)
    final woodCone = Path()
      ..moveTo(5.5, -2.0)
      ..lineTo(14.0, -4.6)
      ..lineTo(14.0, 4.6)
      ..lineTo(5.5, 2.0)
      ..close();
    canvas.drawPath(
      woodCone,
      Paint()..color = const Color(0xFFF3D2A2).withValues(alpha: a),
    );

    // Yellow hexagonal pencil body (14..46)
    final bodyRect = const Rect.fromLTWH(14.0, -4.6, 32.0, 9.2);
    canvas.drawRect(
      bodyRect,
      Paint()..color = const Color(0xFFF5B82E).withValues(alpha: a),
    );
    // Highlight facet stripe
    canvas.drawRect(
      const Rect.fromLTWH(14.0, -1.6, 32.0, 3.2),
      Paint()..color = const Color(0xFFFFD166).withValues(alpha: a),
    );

    // Metal ferrule (46..51)
    canvas.drawRect(
      const Rect.fromLTWH(46.0, -4.6, 5.0, 9.2),
      Paint()..color = const Color(0xFFCBD5E1).withValues(alpha: a),
    );

    // Pink eraser (51..58)
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(51.0, -4.4, 7.0, 8.8),
        topRight: const Radius.circular(3.5),
        bottomRight: const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFFF48FB1).withValues(alpha: a),
    );

    // Crisp graphite outline around the whole pencil
    final outline = Paint()
      ..color = NotebookColors.inkGraphite.withValues(alpha: 0.85 * a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeJoin = StrokeJoin.round;

    final fullOutline = Path()
      ..moveTo(0, 0)
      ..lineTo(14.0, -4.6)
      ..lineTo(55.0, -4.6)
      ..quadraticBezierTo(58.0, -4.6, 58.0, 0)
      ..quadraticBezierTo(58.0, 4.6, 55.0, 4.6)
      ..lineTo(14.0, 4.6)
      ..close();
    canvas.drawPath(fullOutline, outline);

    canvas.restore();
  }
}
