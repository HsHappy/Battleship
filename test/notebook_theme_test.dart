import 'package:amiral_batti/ui/painters/sketch_primitives.dart';
import 'package:amiral_batti/ui/theme/notebook_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('NotebookColors exposes exact spec hex tokens and light theme', () {
    expect(NotebookColors.paperBase, const Color(0xFFF8FAFC));
    expect(NotebookColors.gridLine, const Color(0xFFC7DCF0));
    expect(NotebookColors.marginRed, const Color(0xFFE36565));
    expect(NotebookColors.inkGraphite, const Color(0xFF2B3440));
    expect(NotebookColors.inkBlue, const Color(0xFF1D4ED8));
    expect(NotebookColors.inkRed, const Color(0xFFD62828));
    expect(NotebookColors.inkAmber, const Color(0xFFC26D00));
    expect(NotebookColors.inkGreen, const Color(0xFF15803D));
    expect(NotebookColors.postItYellow, const Color(0xFFFFF6B8));
    expect(NotebookColors.inkMuted, const Color(0xFF64748B));

    final theme = buildNotebookTheme();
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, NotebookColors.paperBase);
  });

  test('SketchPrimitives jitter is deterministic for the same seed', () {
    final a = SketchPrimitives.jitteredPoint(
      const Offset(10, 20),
      seed: 42,
      jitter: 1.2,
    );
    final b = SketchPrimitives.jitteredPoint(
      const Offset(10, 20),
      seed: 42,
      jitter: 1.2,
    );
    final c = SketchPrimitives.jitteredPoint(
      const Offset(10, 20),
      seed: 99,
      jitter: 1.2,
    );
    expect(a, b);
    expect(a, isNot(c));
  });

  test('SketchPrimitives.buildScribblePath is deterministic, unique per seed, and samples points along stroke', () {
    const rect = Rect.fromLTWH(0, 0, 40, 40);
    final p1 = SketchPrimitives.sampleScribblePoint(rect, progress: 0.5, seed: 11);
    final p2 = SketchPrimitives.sampleScribblePoint(rect, progress: 0.5, seed: 11);
    final p3 = SketchPrimitives.sampleScribblePoint(rect, progress: 0.5, seed: 29);

    expect(p1, p2);
    expect(p1, isNot(p3));
    expect(rect.inflate(4).contains(p1), isTrue);

    final start = SketchPrimitives.sampleScribblePoint(rect, progress: 0.0, seed: 11);
    final end = SketchPrimitives.sampleScribblePoint(rect, progress: 1.0, seed: 11);
    expect(start.dx, lessThan(rect.center.dx));
    expect(start.dy, lessThan(rect.center.dy));
    expect(end.dx, greaterThan(rect.center.dx));
    expect(end.dy, greaterThan(rect.center.dy));
  });

  testWidgets(
    'NotebookPaperBackground renders cleanly at desktop and small mobile sizes',
    (tester) async {
      for (final size in const [Size(1280, 800), Size(360, 640)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildNotebookTheme(),
            home: const Scaffold(
              body: NotebookPaperBackground(child: SizedBox.expand()),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
