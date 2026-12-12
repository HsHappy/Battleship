import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/ship.dart';
import '../painters/notebook_paper_painter.dart';

/// School graph-paper notebook color palette (Spec §5.1).
class NotebookColors {
  static const Color paperBase = Color(0xFFF8FAFC);
  static const Color paperPanel = Color(0xFFFFFFFF);
  static const Color paperPanelTranslucent = Color(0xF2FFFFFF);
  static const Color gridLine = Color(0xFFC7DCF0);
  static const Color marginRed = Color(0xFFE36565);

  static const Color inkGraphite = Color(0xFF2B3440);
  static const Color inkBlue = Color(0xFF1D4ED8);
  static const Color inkRed = Color(0xFFD62828);
  static const Color inkAmber = Color(0xFFC26D00);
  static const Color inkGreen = Color(0xFF15803D);
  static const Color postItYellow = Color(0xFFFFF6B8);
  static const Color inkMuted = Color(0xFF64748B);

  static String getShipIcon({required String shape, required ShipTrait trait}) {
    if (shape == 'L') return '⚓';
    if (trait == ShipTrait.submersible) return '🌊';
    if (trait == ShipTrait.patrol) return '⚡';
    if (trait == ShipTrait.mirror) return '🪞';
    return '🚢';
  }

  static String getTraitIcon(ShipTrait trait) {
    if (trait == ShipTrait.patrol) return '⚡';
    if (trait == ShipTrait.mirror) return '🪞';
    if (trait == ShipTrait.submersible) return '🌊';
    return '🛡️';
  }

  static ShipTemplate resolveTemplate(
    Object templateOrShip,
    List<ShipTemplate> fleetTemplates,
  ) {
    if (templateOrShip is ShipTemplate) return templateOrShip;
    if (templateOrShip is Ship) {
      for (final t in fleetTemplates) {
        if (t.id == templateOrShip.id) return t;
      }
      return ShipTemplate(
        id: templateOrShip.id,
        name: templateOrShip.name,
        size: templateOrShip.coordinates.length,
        trait: templateOrShip.trait,
        traitName: templateOrShip.traitName,
        traitDesc: templateOrShip.traitDesc,
      );
    }
    return defaultFleet.first;
  }
}

/// Handwritten typography tokens (Caveat for titles/stamps, PatrickHand for UI).
class NotebookTypography {
  static const String displayFont = 'Caveat';
  static const String bodyFont = 'PatrickHand';

  static TextStyle displayTitle({
    double size = 28,
    Color color = NotebookColors.inkBlue,
    double letterSpacing = 0.6,
  }) {
    return TextStyle(
      fontFamily: displayFont,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: letterSpacing,
      height: 1.05,
    );
  }

  static TextStyle sectionHeader({
    double size = 16,
    Color color = NotebookColors.inkGraphite,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: color,
      letterSpacing: 0.3,
    );
  }

  static TextStyle body({
    double size = 14,
    Color color = NotebookColors.inkGraphite,
    FontWeight fontWeight = FontWeight.w400,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: fontWeight,
      color: color,
      decoration: decoration,
      decorationColor: color,
    );
  }

  static TextStyle label({
    double size = 12.5,
    Color color = NotebookColors.inkMuted,
    FontWeight fontWeight = FontWeight.w400,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static TextStyle coord({
    double size = 11,
    Color color = NotebookColors.inkMuted,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: color,
    );
  }
}

class NotebookPaperBackground extends StatelessWidget {
  final Widget child;

  const NotebookPaperBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const NotebookPaperPainter(),
      child: child,
    );
  }
}

ThemeData buildNotebookTheme() {
  return ThemeData.light(useMaterial3: true).copyWith(
    scaffoldBackgroundColor: NotebookColors.paperBase,
    textTheme: ThemeData.light().textTheme.apply(
          fontFamily: NotebookTypography.bodyFont,
          bodyColor: NotebookColors.inkGraphite,
          displayColor: NotebookColors.inkGraphite,
        ),
    colorScheme: const ColorScheme.light(
      primary: NotebookColors.inkBlue,
      secondary: NotebookColors.inkAmber,
      surface: NotebookColors.paperPanel,
      error: NotebookColors.inkRed,
      onPrimary: Colors.white,
      onSurface: NotebookColors.inkGraphite,
    ),
  );
}

/// Lightweight cached 3D notebook page-turn transition.
///
/// Caches the entire opaque graph-paper sheet once inside a single
/// [RepaintBoundary] passed as [AnimatedBuilder.child], then applies a gentle
/// left-spine perspective turn (~43°) + subtle horizontal glide so it feels
/// like turning a real notebook sheet while staying fast on Flutter Web.
class NotebookPageTurnTransition extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;
  final bool stayFlatOnReverse;

  const NotebookPageTurnTransition({
    super.key,
    required this.animation,
    required this.child,
    this.stayFlatOnReverse = false,
  });

  static Widget switcherBuilder(Widget child, Animation<double> animation) {
    return NotebookPageTurnTransition(
      animation: animation,
      stayFlatOnReverse: true,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    // Build & cache the opaque paper sheet ONCE (never rebuilt per animation frame)
    final cachedSheet = RepaintBoundary(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: NotebookColors.paperBase,
          boxShadow: [
            BoxShadow(
              color: Color(0x382B3440),
              blurRadius: 16,
              offset: Offset(-5, 0),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            const Positioned.fill(
              child: NotebookPaperBackground(child: SizedBox.expand()),
            ),
            child,
          ],
        ),
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: cachedSheet,
      builder: (context, sheet) {
        if (stayFlatOnReverse && animation.status == AnimationStatus.reverse) {
          return sheet!;
        }

        final raw = animation.value.clamp(0.0, 1.0);
        if (raw >= 0.999) {
          return sheet!;
        }
        if (raw <= 0.001) {
          return const SizedBox.shrink();
        }

        final t = animation.status == AnimationStatus.reverse
            ? Curves.easeInCubic.transform(raw)
            : Curves.easeOutCubic.transform(raw);

        final inv = 1.0 - t;
        final angle = inv * (math.pi * 0.24); // ~43° gentle left-spine lift
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.00075)
          ..translateByDouble(inv * 44.0, 0.0, 0.0, 1.0)
          ..rotateY(angle);

        return Transform(
          alignment: Alignment.centerLeft,
          transform: matrix,
          child: sheet,
        );
      },
    );
  }
}

/// GPU-accelerated notebook sheet-turn route transition for secondary screens
/// (LogbookScreen, HandbookScreen).
class NotebookPageRoute<T> extends PageRouteBuilder<T> {
  NotebookPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 240),
          pageBuilder: (context, animation, secondaryAnimation) =>
              RepaintBoundary(child: builder(context)),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return NotebookPageTurnTransition(
              animation: animation,
              child: child,
            );
          },
        );
}
