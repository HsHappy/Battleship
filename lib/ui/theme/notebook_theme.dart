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

/// Shared 3D left-spine notebook page-turn transition widget.
/// Hinges on [Alignment.centerLeft] (the notebook spine) with subtle perspective
/// so the right edge lifts toward the viewer like a real turning paper sheet,
/// accompanied by a soft spine crease shadow.
///
/// Performance-optimized: avoids full-screen `Opacity` saveLayers and caches
/// the child behind a [RepaintBoundary] so the GPU transforms a single texture.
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
      child: RepaintBoundary(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, cachedChild) {
        final raw = animation.value.clamp(0.0, 1.0);

        // In AnimatedSwitcher, keep the outgoing page flat underneath so only
        // the incoming page performs the 3D turn (prevents dual full-screen
        // 3D transforms from competing on the same frame).
        if (stayFlatOnReverse && animation.status == AnimationStatus.reverse) {
          return cachedChild!;
        }

        if (raw >= 0.999) {
          return cachedChild!;
        }
        if (raw <= 0.001) {
          return const SizedBox.shrink();
        }

        final t = animation.status == AnimationStatus.reverse
            ? Curves.easeInCubic.transform(raw)
            : Curves.easeOutCubic.transform(raw);

        // Lift angle around the left spine (0 rad when flat, ~76° when lifted)
        final angle = (1.0 - t) * (math.pi * 0.42);
        final shadowAlpha = (1.0 - t) * 0.22;

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0011)
          ..rotateY(angle);

        return Transform(
          alignment: Alignment.centerLeft,
          transform: matrix,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              cachedChild!,
              if (shadowAlpha > 0.005)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            NotebookColors.inkGraphite
                                .withValues(alpha: shadowAlpha * 1.15),
                            NotebookColors.inkGraphite
                                .withValues(alpha: shadowAlpha * 0.35),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.28, 1.0],
                        ),
                        border: Border(
                          right: BorderSide(
                            color: NotebookColors.inkGraphite
                                .withValues(alpha: shadowAlpha * 0.9),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 3D notebook page-turn route transition for pushing/popping secondary screens
/// (LogbookScreen, HandbookScreen) with GPU-cached [RepaintBoundary] frames.
class NotebookPageRoute<T> extends PageRouteBuilder<T> {
  NotebookPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 260),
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
