import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../theme/notebook_theme.dart';
import 'sketch_primitives.dart';

/// Paints a single graph-paper grid cell with hand-sketched ship contours,
/// diagonal pencil hatching, red-pen hits/sunk scribbles, blue-ink misses,
/// armor cracks, radar highlights, shields, and theme-specific obstacles.
class NotebookCellPainter extends CustomPainter {
  final int row;
  final int col;
  final bool hasShip;
  final bool sameShipTop;
  final bool sameShipBottom;
  final bool sameShipLeft;
  final bool sameShipRight;
  final CellStatus? shot;
  final CellStatus? scan;
  final bool isObstacle;
  final String themeId;
  final bool isShielded;
  final bool isPlacementValid;
  final bool isPlacementInvalid;
  final bool isLanePreview;
  final String? defensePreviewType;
  final String? targetPreviewType;

  const NotebookCellPainter({
    required this.row,
    required this.col,
    this.hasShip = false,
    this.sameShipTop = false,
    this.sameShipBottom = false,
    this.sameShipLeft = false,
    this.sameShipRight = false,
    this.shot,
    this.scan,
    this.isObstacle = false,
    this.themeId = 'ocean',
    this.isShielded = false,
    this.isPlacementValid = false,
    this.isPlacementInvalid = false,
    this.isLanePreview = false,
    this.defensePreviewType,
    this.targetPreviewType,
  });

  int get _seed => row * 31 + col * 17 + 5;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Subtle paper cell base + light blue graph line border
    final cellGridPaint = Paint()
      ..color = NotebookColors.gridLine.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawRect(rect, cellGridPaint);

    // 2. Placement & ability preview washes
    if (isLanePreview) {
      canvas.drawRect(
        rect,
        Paint()..color = NotebookColors.inkBlue.withValues(alpha: 0.08),
      );
    }
    if (isPlacementValid) {
      canvas.drawRect(
        rect,
        Paint()..color = NotebookColors.inkGreen.withValues(alpha: 0.14),
      );
      _drawDashedFrame(canvas, rect.deflate(2), NotebookColors.inkGreen);
    } else if (isPlacementInvalid) {
      canvas.drawRect(
        rect,
        Paint()..color = NotebookColors.inkRed.withValues(alpha: 0.14),
      );
      SketchPrimitives.drawRedCross(
        canvas,
        rect.deflate(2),
        Paint()
          ..color = NotebookColors.inkRed.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
        seed: _seed + 3,
      );
    }

    if (defensePreviewType != null) {
      final color = defensePreviewType == 'emp'
          ? NotebookColors.inkBlue
          : NotebookColors.inkAmber;
      canvas.drawRect(rect, Paint()..color = color.withValues(alpha: 0.15));
      _drawDashedFrame(canvas, rect.deflate(2), color);
    }

    if (targetPreviewType != null) {
      final color = targetPreviewType == 'radar' || targetPreviewType == 'recon'
          ? NotebookColors.inkAmber
          : NotebookColors.inkRed;
      final fill = targetPreviewType == 'radar' || targetPreviewType == 'recon'
          ? NotebookColors.postItYellow.withValues(alpha: 0.55)
          : color.withValues(alpha: 0.13);
      canvas.drawRect(rect, Paint()..color = fill);
      _drawDashedFrame(canvas, rect.deflate(2), color);
    }

    // 3. Obstacle sketch
    if (isObstacle) {
      _drawObstacle(canvas, rect);
      return;
    }

    // 4. Ship segment (friendly fleet)
    if (hasShip) {
      _drawShipSegment(canvas, rect);
    }

    // 5. Shield frame
    if (isShielded) {
      _drawDashedFrame(
        canvas,
        rect.deflate(2.2),
        NotebookColors.inkBlue,
        strokeWidth: 1.6,
      );
    }

    // 6. Radar scan overlays (when not overwritten by shot)
    if (shot == null && scan != null) {
      if (scan == CellStatus.radarDetected) {
        canvas.drawRect(
          rect.deflate(1.5),
          Paint()..color = NotebookColors.postItYellow.withValues(alpha: 0.8),
        );
        SketchPrimitives.drawSketchCircle(
          canvas,
          rect.center,
          math.min(size.width, size.height) * 0.34,
          Paint()
            ..color = NotebookColors.inkAmber
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
          seed: _seed + 41,
        );
      } else if (scan == CellStatus.radarEmpty) {
        SketchPrimitives.drawSketchCircle(
          canvas,
          rect.center,
          math.min(size.width, size.height) * 0.24,
          Paint()
            ..color = NotebookColors.inkMuted.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
          seed: _seed + 47,
        );
      }
    }

    // 7. Combat shot marks
    if (shot == CellStatus.miss) {
      SketchPrimitives.drawInkDot(
        canvas,
        rect.center,
        math.min(size.width, size.height) * 0.15,
        Paint()..color = NotebookColors.inkBlue.withValues(alpha: 0.8),
        seed: _seed + 53,
      );
    } else if (shot == CellStatus.armorCracked) {
      _drawArmorCrack(canvas, rect);
    } else if (shot == CellStatus.hit) {
      canvas.drawRect(
        rect.deflate(1),
        Paint()..color = NotebookColors.inkRed.withValues(alpha: 0.09),
      );
      SketchPrimitives.drawRedCross(
        canvas,
        rect,
        Paint()
          ..color = NotebookColors.inkRed
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.8, size.width * 0.08)
          ..strokeCap = StrokeCap.round,
        seed: _seed + 61,
      );
    } else if (shot == CellStatus.sunk) {
      canvas.drawRect(
        rect.deflate(1),
        Paint()..color = NotebookColors.inkRed.withValues(alpha: 0.16),
      );
      SketchPrimitives.drawScribbleFill(
        canvas,
        rect.deflate(1.5),
        Paint()
          ..color = NotebookColors.inkRed.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (size.width * 0.075).clamp(1.4, 2.4)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
        seed: _seed + 71,
        passes: 6,
      );
      SketchPrimitives.drawRedCross(
        canvas,
        rect,
        Paint()
          ..color = NotebookColors.inkRed
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.1, size.width * 0.095)
          ..strokeCap = StrokeCap.round,
        seed: _seed + 79,
      );
    }
  }

  void _drawShipSegment(Canvas canvas, Rect rect) {
    final inset = math.max(1.5, rect.width * 0.06);
    final inner = Rect.fromLTRB(
      sameShipLeft ? rect.left : rect.left + inset,
      sameShipTop ? rect.top : rect.top + inset,
      sameShipRight ? rect.right : rect.right - inset,
      sameShipBottom ? rect.bottom : rect.bottom - inset,
    );

    // Layer 1: Soft dark-charcoal graphite under-shading (2B lead body)
    const charcoalLead = Color(0xFF1F242B);
    final softShadePaint = Paint()
      ..color = charcoalLead.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (rect.width * 0.135).clamp(2.4, 4.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    SketchPrimitives.drawScribbleFill(
      canvas,
      inner,
      softShadePaint,
      seed: _seed + 13,
      passes: 11,
    );

    // Layer 2: Rich dark graphite pencil core (crisp, non-washed-out lead)
    final scribblePaint = Paint()
      ..color = charcoalLead.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (rect.width * 0.082).clamp(1.5, 2.7)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    SketchPrimitives.drawScribbleFill(
      canvas,
      inner,
      scribblePaint,
      seed: _seed + 13,
      passes: 11,
    );

    // Subtle graphite cell divider between adjacent cells of the same ship
    final dividerPaint = Paint()
      ..color = NotebookColors.inkGraphite.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;

    if (sameShipRight) {
      SketchPrimitives.drawSketchLine(
        canvas,
        inner.topRight,
        inner.bottomRight,
        dividerPaint,
        seed: _seed + 21,
        jitter: 0.35,
      );
    }
    if (sameShipBottom) {
      SketchPrimitives.drawSketchLine(
        canvas,
        inner.bottomLeft,
        inner.bottomRight,
        dividerPaint,
        seed: _seed + 22,
        jitter: 0.35,
      );
    }

    // Softened outer hand-sketched graphite contour
    final outlinePaint = Paint()
      ..color = NotebookColors.inkGraphite.withValues(alpha: 0.86)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, rect.width * 0.06)
      ..strokeCap = StrokeCap.round;

    if (!sameShipTop) {
      SketchPrimitives.drawSketchLine(
        canvas,
        inner.topLeft,
        inner.topRight,
        outlinePaint,
        seed: _seed + 1,
        jitter: 0.65,
      );
    }
    if (!sameShipBottom) {
      SketchPrimitives.drawSketchLine(
        canvas,
        inner.bottomLeft,
        inner.bottomRight,
        outlinePaint,
        seed: _seed + 2,
        jitter: 0.65,
      );
    }
    if (!sameShipLeft) {
      SketchPrimitives.drawSketchLine(
        canvas,
        inner.topLeft,
        inner.bottomLeft,
        outlinePaint,
        seed: _seed + 3,
        jitter: 0.65,
      );
    }
    if (!sameShipRight) {
      SketchPrimitives.drawSketchLine(
        canvas,
        inner.topRight,
        inner.bottomRight,
        outlinePaint,
        seed: _seed + 4,
        jitter: 0.65,
      );
    }
  }

  void _drawObstacle(Canvas canvas, Rect rect) {
    final inner = rect.deflate(math.max(2.0, rect.width * 0.1));
    final isArctic = themeId == MapThemes.arctic.id;
    final strokeColor = isArctic
        ? NotebookColors.inkBlue.withValues(alpha: 0.72)
        : NotebookColors.inkGraphite.withValues(alpha: 0.72);
    final fillColor = isArctic
        ? NotebookColors.gridLine.withValues(alpha: 0.45)
        : NotebookColors.inkMuted.withValues(alpha: 0.16);

    final path = Path();
    if (isArctic) {
      // Jagged iceberg polygon
      path
        ..moveTo(inner.left + inner.width * 0.15, inner.bottom)
        ..lineTo(inner.left + inner.width * 0.35, inner.top + inner.height * 0.18)
        ..lineTo(inner.left + inner.width * 0.56, inner.top + inner.height * 0.35)
        ..lineTo(inner.left + inner.width * 0.72, inner.top + inner.height * 0.08)
        ..lineTo(inner.right - inner.width * 0.08, inner.bottom)
        ..close();
    } else {
      // Hand-drawn rocky island / reef blob
      path
        ..moveTo(inner.left + inner.width * 0.12, inner.bottom - inner.height * 0.2)
        ..quadraticBezierTo(
          inner.left + inner.width * 0.25,
          inner.top + inner.height * 0.1,
          inner.center.dx,
          inner.top + inner.height * 0.18,
        )
        ..quadraticBezierTo(
          inner.right - inner.width * 0.08,
          inner.top + inner.height * 0.22,
          inner.right - inner.width * 0.12,
          inner.bottom - inner.height * 0.18,
        )
        ..quadraticBezierTo(
          inner.center.dx,
          inner.bottom,
          inner.left + inner.width * 0.12,
          inner.bottom - inner.height * 0.2,
        )
        ..close();
    }

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.save();
    canvas.clipPath(path);
    SketchPrimitives.drawHatching(
      canvas,
      inner,
      Paint()
        ..color = strokeColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
      spacing: math.max(4.5, rect.width * 0.18),
      seed: _seed + 91,
    );
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawArmorCrack(Canvas canvas, Rect rect) {
    final inner = rect.deflate(rect.width * 0.2);
    final paint = Paint()
      ..color = NotebookColors.inkAmber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(inner.left + inner.width * 0.2, inner.top)
      ..lineTo(inner.center.dx + inner.width * 0.12, inner.center.dy - inner.height * 0.1)
      ..lineTo(inner.center.dx - inner.width * 0.15, inner.center.dy + inner.height * 0.12)
      ..lineTo(inner.right - inner.width * 0.15, inner.bottom);
    canvas.drawPath(path, paint);
  }

  void _drawDashedFrame(
    Canvas canvas,
    Rect rect,
    Color color, {
    double strokeWidth = 1.3,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const dash = 4.0;
    const gap = 3.0;
    void drawDashedEdge(Offset a, Offset b) {
      final total = (b - a).distance;
      if (total <= 0) return;
      final dir = (b - a) / total;
      double d = 0;
      while (d < total) {
        final end = math.min(d + dash, total);
        canvas.drawLine(a + dir * d, a + dir * end, paint);
        d += dash + gap;
      }
    }

    drawDashedEdge(rect.topLeft, rect.topRight);
    drawDashedEdge(rect.topRight, rect.bottomRight);
    drawDashedEdge(rect.bottomRight, rect.bottomLeft);
    drawDashedEdge(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(covariant NotebookCellPainter old) {
    return row != old.row ||
        col != old.col ||
        hasShip != old.hasShip ||
        sameShipTop != old.sameShipTop ||
        sameShipBottom != old.sameShipBottom ||
        sameShipLeft != old.sameShipLeft ||
        sameShipRight != old.sameShipRight ||
        shot != old.shot ||
        scan != old.scan ||
        isObstacle != old.isObstacle ||
        themeId != old.themeId ||
        isShielded != old.isShielded ||
        isPlacementValid != old.isPlacementValid ||
        isPlacementInvalid != old.isPlacementInvalid ||
        isLanePreview != old.isLanePreview ||
        defensePreviewType != old.defensePreviewType ||
        targetPreviewType != old.targetPreviewType;
  }
}
