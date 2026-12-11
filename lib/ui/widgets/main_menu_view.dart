import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/match_history_repository.dart';
import '../../view_models/game_view_model.dart';
import '../painters/pencil_painter.dart';
import '../painters/sketch_primitives.dart';
import '../screens/handbook_screen.dart';
import '../screens/logbook_screen.dart';
import '../theme/notebook_theme.dart';

class MainMenuView extends StatelessWidget {
  final GameViewModel viewModel;
  final MatchHistoryRepository? matchHistoryRepository;

  const MainMenuView({
    super.key,
    required this.viewModel,
    this.matchHistoryRepository,
  });

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;

    return LayoutBuilder(
      key: const Key('main-menu-view'),
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final horizontalPad = isWide ? 32.0 : 14.0;

        return Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPad,
                vertical: 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - 36),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 22),
                        _buildNotebookHeader(isWide),
                        SizedBox(height: isWide ? 24 : 18),

                        // Play + Game Mode
                        if (isWide)
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: _buildPlayButton(vm, isWide: true),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 6,
                                  child: _buildModeSelectorPanel(vm),
                                ),
                              ],
                            ),
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildPlayButton(vm, isWide: false),
                              const SizedBox(height: 12),
                              _buildModeSelectorPanel(vm),
                            ],
                          ),

                        const SizedBox(height: 14),

                        // Map Size & Map Theme Settings Panel
                        _buildMapConfigPanel(vm, isWide: isWide),

                        const SizedBox(height: 12),

                        // Secondary Screens: Logbook (SQLite) & Handbook
                        _buildSecondaryNavigationRow(context),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Top-right audio toggle
            Positioned(
              top: 10,
              right: 14,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('btn-menu-mute'),
                  onTap: vm.toggleMute,
                  borderRadius: BorderRadius.circular(6),
                  child: SketchBorderBox(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    backgroundColor: NotebookColors.paperPanelTranslucent,
                    borderColor:
                        NotebookColors.inkGraphite.withValues(alpha: 0.7),
                    seed: 101,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          vm.isMuted ? '🔇' : '🔊',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          vm.isMuted ? 'Sessiz' : 'Ses Açık',
                          style: NotebookTypography.label(
                            size: 13,
                            color: NotebookColors.inkGraphite,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNotebookHeader(bool isWide) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Hand-sketched battleship & pencil doodle
        SizedBox(
          width: isWide ? 240 : 190,
          height: isWide ? 70 : 58,
          child: const CustomPaint(
            painter: _NotebookShipDoodlePainter(),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'AMİRAL BATTI',
          textAlign: TextAlign.center,
          style: NotebookTypography.displayTitle(
            size: isWide ? 50 : 38,
            color: NotebookColors.inkBlue,
            letterSpacing: isWide ? 2.0 : 1.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Kareli Defter Deniz Savaşı',
          textAlign: TextAlign.center,
          style: NotebookTypography.body(
            size: isWide ? 16 : 14.5,
            color: NotebookColors.inkMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildPlayButton(GameViewModel vm, {required bool isWide}) {
    final modeLabel = vm.mode == GameMode.localPvp ? '2 Oyuncu' : 'Bota Karşı';
    final summary = '$modeLabel • ${vm.boardSize}×${vm.boardSize}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('btn-menu-play'),
        onTap: vm.startGameFromMenu,
        borderRadius: BorderRadius.circular(6),
        child: SketchBorderBox(
          padding: EdgeInsets.symmetric(
            horizontal: 22,
            vertical: isWide ? 22 : 16,
          ),
          backgroundColor: NotebookColors.postItYellow,
          borderColor: NotebookColors.inkBlue,
          borderWidth: 2.0,
          seed: 17,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.edit_rounded,
                    color: NotebookColors.inkBlue,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'OYNA',
                    style: NotebookTypography.displayTitle(
                      size: isWide ? 36 : 30,
                      color: NotebookColors.inkBlue,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                summary,
                textAlign: TextAlign.center,
                style: NotebookTypography.body(
                  size: 14,
                  color: NotebookColors.inkGraphite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeSelectorPanel(GameViewModel vm) {
    final isVsBot = vm.mode == GameMode.vsBot;

    return SketchBorderBox(
      padding: const EdgeInsets.all(14),
      backgroundColor: NotebookColors.paperPanelTranslucent,
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.7),
      seed: 29,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              'Oyun Modu',
              style: NotebookTypography.sectionHeader(
                size: 16,
                color: NotebookColors.inkBlue,
              ),
            ),
          ),
          _buildModeTile(
            key: const Key('btn-menu-mode-bot'),
            icon: '🤖',
            title: 'Bota Karşı',
            subtitle: 'Taktiksel yapay zekaya karşı tek oyunculu',
            isSelected: isVsBot,
            onTap: () => vm.selectMenuMode(GameMode.vsBot),
          ),
          const SizedBox(height: 8),
          _buildModeTile(
            key: const Key('btn-menu-mode-pvp'),
            icon: '👥',
            title: '2 Oyuncu (Sırayla)',
            subtitle: 'Aynı cihazda gizlilik perdeli maç',
            isSelected: !isVsBot,
            onTap: () => vm.selectMenuMode(GameMode.localPvp),
          ),
        ],
      ),
    );
  }

  Widget _buildMapConfigPanel(GameViewModel vm, {required bool isWide}) {
    final isVsBot = vm.mode == GameMode.vsBot;

    return SketchBorderBox(
      padding: const EdgeInsets.all(14),
      backgroundColor: NotebookColors.paperPanelTranslucent,
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.7),
      seed: 43,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              'Harita Boyutu',
              style: NotebookTypography.sectionHeader(
                size: 16,
                color: NotebookColors.inkBlue,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _buildSizeTile(
                  vm: vm,
                  size: BoardSizes.small.size,
                  title: BoardSizes.small.label,
                  desc: BoardSizes.small.description,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSizeTile(
                  vm: vm,
                  size: BoardSizes.standard.size,
                  title: BoardSizes.standard.label,
                  desc: BoardSizes.standard.description,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSizeTile(
                  vm: vm,
                  size: BoardSizes.large.size,
                  title: BoardSizes.large.label,
                  desc: BoardSizes.large.description,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text(
                  'Harita Şekli & Engeller',
                  style: NotebookTypography.sectionHeader(
                    size: 16,
                    color: NotebookColors.inkBlue,
                  ),
                ),
              ),
              if (isVsBot)
                Text(
                  'Botta rastgele (tersanede yenilenebilir)',
                  style: NotebookTypography.label(
                    size: 12,
                    color: NotebookColors.inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildThemeChip(
                vm: vm,
                themeId: ThemeSelection.random,
                icon: '🎲',
                title: 'Rastgele',
                isActive: isVsBot || vm.selectedTheme == ThemeSelection.random,
                isDisabled: false,
              ),
              for (final theme in MapThemes.values)
                _buildThemeChip(
                  vm: vm,
                  themeId: theme.id,
                  icon: theme.icon,
                  title: theme.modalShortTitle,
                  isActive: !isVsBot && vm.selectedTheme == theme.id,
                  isDisabled: isVsBot,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSizeTile({
    required GameViewModel vm,
    required int size,
    required String title,
    required String desc,
  }) {
    final isSelected = vm.boardSize == size;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('btn-menu-size-$size'),
        onTap: () => vm.selectMenuBoardSize(size),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? NotebookColors.postItYellow
                : NotebookColors.paperPanel,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isSelected
                  ? NotebookColors.inkBlue
                  : NotebookColors.inkGraphite.withValues(alpha: 0.35),
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: NotebookTypography.body(
                  size: 13.5,
                  color: isSelected
                      ? NotebookColors.inkBlue
                      : NotebookColors.inkGraphite,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NotebookTypography.label(
                  size: 11.5,
                  color: NotebookColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeChip({
    required GameViewModel vm,
    required String themeId,
    required String icon,
    required String title,
    required bool isActive,
    required bool isDisabled,
  }) {
    return Opacity(
      opacity: isDisabled ? 0.42 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('btn-menu-theme-$themeId'),
          onTap: isDisabled ? null : () => vm.selectMenuTheme(themeId),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: isActive
                  ? NotebookColors.postItYellow
                  : NotebookColors.paperPanel,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: isActive
                    ? NotebookColors.inkBlue
                    : NotebookColors.inkGraphite.withValues(alpha: 0.35),
                width: isActive ? 1.6 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(icon, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: NotebookTypography.body(
                    size: 13.5,
                    color: isActive
                        ? NotebookColors.inkBlue
                        : NotebookColors.inkGraphite,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeTile({
    required Key key,
    required String icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: isSelected
                ? NotebookColors.postItYellow.withValues(alpha: 0.85)
                : NotebookColors.paperPanel,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isSelected
                  ? NotebookColors.inkBlue
                  : NotebookColors.inkGraphite.withValues(alpha: 0.32),
              width: isSelected ? 1.7 : 1.0,
            ),
          ),
          child: Row(
            children: [
              // Notebook checkbox
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: NotebookColors.paperPanel,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: isSelected
                        ? NotebookColors.inkBlue
                        : NotebookColors.inkGraphite.withValues(alpha: 0.6),
                    width: 1.6,
                  ),
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: NotebookColors.inkBlue,
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Text(icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: NotebookTypography.body(
                        size: 15,
                        color: isSelected
                            ? NotebookColors.inkBlue
                            : NotebookColors.inkGraphite,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: NotebookTypography.label(
                        size: 12,
                        color: NotebookColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryNavigationRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('btn-menu-logbook'),
              onTap: () {
                final repo = matchHistoryRepository ??
                    viewModel.matchHistoryRepository ??
                    InMemoryMatchHistoryRepository();
                Navigator.of(context).push(
                  NotebookPageRoute<void>(
                    builder: (_) => LogbookScreen(repository: repo),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(6),
              child: SketchBorderBox(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                backgroundColor: NotebookColors.paperPanelTranslucent,
                borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
                seed: 77,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('📓', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seyir Defteri',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NotebookTypography.sectionHeader(
                              size: 15,
                              color: NotebookColors.inkBlue,
                            ),
                          ),
                          Text(
                            'Skor & Maç Geçmişi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NotebookTypography.label(
                              size: 11.5,
                              color: NotebookColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('btn-menu-handbook'),
              onTap: () {
                Navigator.of(context).push(
                  NotebookPageRoute<void>(
                    builder: (_) => const HandbookScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(6),
              child: SketchBorderBox(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                backgroundColor: NotebookColors.paperPanelTranslucent,
                borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
                seed: 89,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('📖', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kaptan El Kitabı',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NotebookTypography.sectionHeader(
                              size: 15,
                              color: NotebookColors.inkBlue,
                            ),
                          ),
                          Text(
                            'Gemiler & Kurallar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: NotebookTypography.label(
                              size: 11.5,
                              color: NotebookColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Static hand-drawn battleship + wave doodle + tilted yellow pencil for cover.
class _NotebookShipDoodlePainter extends CustomPainter {
  const _NotebookShipDoodlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final graphite = Paint()
      ..color = NotebookColors.inkGraphite
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final blueWave = Paint()
      ..color = NotebookColors.inkBlue.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.44;
    final hullY = size.height * 0.68;

    // Hull trapezoid
    final hull = Path()
      ..moveTo(cx - 54, hullY - 12)
      ..lineTo(cx + 56, hullY - 12)
      ..lineTo(cx + 42, hullY + 4)
      ..lineTo(cx - 42, hullY + 4)
      ..close();
    canvas.drawPath(
      hull,
      Paint()..color = NotebookColors.inkGraphite.withValues(alpha: 0.1),
    );
    canvas.save();
    canvas.clipPath(hull);
    SketchPrimitives.drawHatching(
      canvas,
      Rect.fromLTRB(cx - 56, hullY - 14, cx + 58, hullY + 6),
      Paint()
        ..color = NotebookColors.inkGraphite.withValues(alpha: 0.3)
        ..strokeWidth = 1.0,
      spacing: 6,
      seed: 12,
    );
    canvas.restore();
    canvas.drawPath(hull, graphite);

    // Bridge & smokestack
    final bridge = Rect.fromLTWH(cx - 18, hullY - 26, 28, 14);
    SketchPrimitives.drawSketchRect(canvas, bridge, graphite, seed: 22);
    final stack = Rect.fromLTWH(cx - 6, hullY - 38, 10, 12);
    SketchPrimitives.drawSketchRect(canvas, stack, graphite, seed: 33);

    // Turret barrel
    SketchPrimitives.drawSketchLine(
      canvas,
      Offset(cx + 12, hullY - 18),
      Offset(cx + 34, hullY - 24),
      graphite,
      seed: 44,
    );

    // Wavy blue ink water line
    final wavePath = Path()..moveTo(cx - 72, hullY + 8);
    for (int i = 0; i < 6; i++) {
      final x0 = cx - 72 + i * 26.0;
      wavePath.quadraticBezierTo(
        x0 + 6.5,
        hullY + 3,
        x0 + 13,
        hullY + 8,
      );
      wavePath.quadraticBezierTo(
        x0 + 19.5,
        hullY + 13,
        x0 + 26,
        hullY + 8,
      );
    }
    canvas.drawPath(wavePath, blueWave);

    // Tilted pencil resting at the bow of the sketched ship
    PencilPainter.drawPencil(
      canvas,
      tip: Offset(cx + 52, hullY - 14),
      scale: 0.82,
      opacity: 0.95,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
