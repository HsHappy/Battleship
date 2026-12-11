import 'package:flutter/material.dart';

import '../theme/notebook_theme.dart';

/// Paints a school graph-paper notebook page: 24px light-blue grid lines,
/// decorative vertical red margin rule, and binder punch holes on desktop.
class NotebookPaperPainter extends CustomPainter {
  const NotebookPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Base crisp off-white paper
    final bgPaint = Paint()..color = NotebookColors.paperBase;
    canvas.drawRect(Offset.zero & size, bgPaint);

    // 5mm-feel graph paper grid (24px step)
    final gridPaint = Paint()
      ..color = NotebookColors.gridLine.withValues(alpha: 0.55)
      ..strokeWidth = 1.0;

    const step = 24.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Subtle decorative red vertical margin line (never reserves layout gutter)
    final marginX = size.width >= 460 ? 34.0 : 20.0;
    final marginPaint = Paint()
      ..color = NotebookColors.marginRed.withValues(alpha: 0.28)
      ..strokeWidth = 1.3;
    canvas.drawLine(
      Offset(marginX, 0),
      Offset(marginX, size.height),
      marginPaint,
    );

    // Decorative binder punch holes on wide screens
    if (size.width >= 900 && size.height >= 360) {
      const holeCount = 5;
      const holeRadius = 6.5;
      const holeX = 16.0;
      final holeFill = Paint()..color = const Color(0xFFE2E8F0);
      final holeStroke = Paint()
        ..color = NotebookColors.inkMuted.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      for (int i = 0; i < holeCount; i++) {
        final y = size.height * (0.12 + (i * 0.76 / (holeCount - 1)));
        canvas.drawCircle(Offset(holeX, y), holeRadius, holeFill);
        canvas.drawCircle(Offset(holeX, y), holeRadius, holeStroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
