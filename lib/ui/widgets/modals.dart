import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/ship.dart';
import '../../view_models/game_view_model.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

class ShipInspectorContent extends StatelessWidget {
  final Object templateOrShip;
  final List<ShipTemplate> fleetTemplates;

  const ShipInspectorContent({
    super.key,
    required this.templateOrShip,
    required this.fleetTemplates,
  });

  @override
  Widget build(BuildContext context) {
    final isPlacedShip = templateOrShip is Ship;
    final ship = isPlacedShip ? templateOrShip as Ship : null;
    final template = NotebookColors.resolveTemplate(
      templateOrShip,
      fleetTemplates,
    );

    final icon = NotebookColors.getShipIcon(
      shape: template.shape,
      trait: template.trait,
    );
    final traitIcon = NotebookColors.getTraitIcon(template.trait);
    final traitTitle =
        template.traitName.isNotEmpty ? template.traitName : 'Standart Gövde';
    final traitDesc = template.traitDesc.isNotEmpty
        ? template.traitDesc
        : 'Klasik donanma standartlarına uygun sağlam harp gemisi.';

    Widget statusBadge;
    if (ship != null) {
      if (ship.isSunk()) {
        statusBadge = Text(
          '✕ Battı',
          style: NotebookTypography.body(
            size: 13,
            color: NotebookColors.inkRed,
            fontWeight: FontWeight.w600,
          ),
        );
      } else if (ship.hits.isNotEmpty) {
        statusBadge = Text(
          '⚠ Hasarlı (${ship.hits.length}/${ship.coordinates.length})',
          style: NotebookTypography.body(
            size: 13,
            color: NotebookColors.inkAmber,
            fontWeight: FontWeight.w600,
          ),
        );
      } else {
        statusBadge = Text(
          '✓ Sağlam (%100)',
          style: NotebookTypography.body(
            size: 13,
            color: NotebookColors.inkGreen,
            fontWeight: FontWeight.w600,
          ),
        );
      }
    } else {
      statusBadge = Text(
        'Konuşlandırma Bekliyor',
        style: NotebookTypography.label(
          size: 12.5,
          color: NotebookColors.inkMuted,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 6),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: NotebookColors.inkGraphite.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 21)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.name,
                      style: NotebookTypography.sectionHeader(
                        size: 16,
                        color: NotebookColors.inkBlue,
                      ),
                    ),
                    Text(
                      '${template.size} Blokluk Harp Gemisi',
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: NotebookColors.postItYellow,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: NotebookColors.inkGraphite.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(traitIcon, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  traitTitle,
                  style: NotebookTypography.body(
                    size: 13,
                    color: NotebookColors.inkGraphite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          traitDesc,
          style: NotebookTypography.body(
            size: 13,
            color: NotebookColors.inkGraphite,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: NotebookColors.inkGraphite.withValues(alpha: 0.16),
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filo Durumu:',
                style: NotebookTypography.label(
                  size: 12.5,
                  color: NotebookColors.inkMuted,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(child: statusBadge),
            ],
          ),
        ),
      ],
    );
  }
}

class ShipInspectorHoverOverlay extends StatelessWidget {
  final GameViewModel viewModel;

  const ShipInspectorHoverOverlay({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: ValueListenableBuilder<({Object target, Offset position})?>(
          valueListenable: viewModel.hoverInspectorNotifier,
          builder: (context, hoverState, _) {
            if (hoverState == null) return const SizedBox.shrink();

            final screenSize = MediaQuery.sizeOf(context);
            const cardWidth = 270.0;
            const cardHeight = 185.0;
            const padding = 15.0;

            var x = hoverState.position.dx + padding;
            var y = hoverState.position.dy + padding;

            if (x + cardWidth > screenSize.width) {
              x = hoverState.position.dx - cardWidth - padding;
            }
            if (y + cardHeight > screenSize.height) {
              y = hoverState.position.dy - cardHeight - padding;
            }

            return Stack(
              children: [
                Positioned(
                  left: x.clamp(
                    10.0,
                    (screenSize.width - cardWidth - 10)
                        .clamp(10.0, double.infinity),
                  ),
                  top: y.clamp(
                    10.0,
                    (screenSize.height - cardHeight - 10)
                        .clamp(10.0, double.infinity),
                  ),
                  child: RepaintBoundary(
                    child: SizedBox(
                      key: const Key('ship-inspector-card'),
                      width: cardWidth,
                      child: SketchBorderBox(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        backgroundColor: NotebookColors.paperPanel,
                        borderColor: NotebookColors.inkGraphite,
                        borderWidth: 1.5,
                        seed: 88,
                        child: ShipInspectorContent(
                          templateOrShip: hoverState.target,
                          fleetTemplates: viewModel.engine.fleetTemplates,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class ShipInspectorModalOverlay extends StatelessWidget {
  final GameViewModel viewModel;

  const ShipInspectorModalOverlay({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final target = viewModel.inspectorModalTarget;
    if (target == null) return const SizedBox.shrink();

    return GestureDetector(
      key: const Key('ship-inspector-modal'),
      onTap: viewModel.hideShipInspectorModal,
      child: Container(
        color: NotebookColors.inkGraphite.withValues(alpha: 0.45),
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {},
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SketchBorderBox(
              padding: const EdgeInsets.all(20),
              backgroundColor: NotebookColors.paperPanel,
              borderColor: NotebookColors.inkGraphite,
              borderWidth: 1.6,
              seed: 91,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShipInspectorContent(
                    templateOrShip: target,
                    fleetTemplates: viewModel.engine.fleetTemplates,
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    key: const Key('btn-close-inspector'),
                    onTap: viewModel.hideShipInspectorModal,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: NotebookColors.paperBase,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: NotebookColors.inkGraphite
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'Kapat',
                        style: NotebookTypography.body(
                          size: 14,
                          color: NotebookColors.inkGraphite,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ConfirmActionModalOverlay extends StatelessWidget {
  final GameViewModel viewModel;

  const ConfirmActionModalOverlay({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final config = viewModel.confirmModal;
    if (config == null) return const SizedBox.shrink();

    return Container(
      key: const Key('confirm-modal'),
      color: NotebookColors.inkGraphite.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SketchBorderBox(
          padding: const EdgeInsets.all(22),
          backgroundColor: NotebookColors.paperPanel,
          borderColor: NotebookColors.inkAmber,
          borderWidth: 1.8,
          seed: 95,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 30)),
              const SizedBox(height: 6),
              Text(
                config.title,
                textAlign: TextAlign.center,
                style: NotebookTypography.displayTitle(
                  size: 28,
                  color: NotebookColors.inkAmber,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                config.desc,
                textAlign: TextAlign.center,
                style: NotebookTypography.body(
                  size: 15,
                  color: NotebookColors.inkGraphite,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  InkWell(
                    key: const Key('btn-confirm-cancel'),
                    onTap: viewModel.closeConfirmModal,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: NotebookColors.paperBase,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: NotebookColors.inkGraphite
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        config.cancelText,
                        style: NotebookTypography.body(
                          size: 14,
                          color: NotebookColors.inkGraphite,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key('btn-confirm-action'),
                    onTap: viewModel.executeConfirmModal,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: NotebookColors.inkRed,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: NotebookColors.inkRed),
                      ),
                      child: Text(
                        config.actionText,
                        style: NotebookTypography.body(
                          size: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HotseatPrivacyCurtainOverlay extends StatelessWidget {
  final GameViewModel viewModel;

  const HotseatPrivacyCurtainOverlay({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final config = viewModel.hotseatCurtain;
    if (config == null) return const SizedBox.shrink();

    return Container(
      key: const Key('hotseat-curtain'),
      color: NotebookColors.paperBase,
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SketchBorderBox(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          backgroundColor: NotebookColors.paperPanel,
          borderColor: NotebookColors.inkAmber,
          borderWidth: 2.0,
          seed: 109,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: NotebookColors.postItYellow,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: NotebookColors.inkAmber, width: 1.3),
                ),
                child: Text(
                  '🔒 DEFTER KAPAĞI — GİZLİLİK PERDESİ',
                  style: NotebookTypography.body(
                    size: 13,
                    color: NotebookColors.inkAmber,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('📓', style: TextStyle(fontSize: 38)),
              const SizedBox(height: 12),
              Text(
                config.title,
                key: const Key('hotseat-title'),
                textAlign: TextAlign.center,
                style: NotebookTypography.displayTitle(
                  size: 32,
                  color: NotebookColors.inkBlue,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                config.desc,
                key: const Key('hotseat-desc'),
                textAlign: TextAlign.center,
                style: NotebookTypography.body(
                  size: 15,
                  color: NotebookColors.inkGraphite,
                ),
              ),
              const SizedBox(height: 22),
              InkWell(
                key: const Key('btn-hotseat-ready'),
                onTap: viewModel.acceptHotseatCurtain,
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 11,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: NotebookColors.postItYellow,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: NotebookColors.inkBlue,
                      width: 1.8,
                    ),
                  ),
                  child: Text(
                    config.btnText,
                    style: NotebookTypography.sectionHeader(
                      size: 17,
                      color: NotebookColors.inkBlue,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GameOverModalOverlay extends StatelessWidget {
  final GameViewModel viewModel;

  const GameOverModalOverlay({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    if (!viewModel.isGameOverModalOpen) return const SizedBox.shrink();

    final winner = viewModel.engine.winner;
    late final String title;
    late final Color titleColor;
    late final String desc;

    if (viewModel.mode == GameMode.localPvp) {
      final winnerName = winner == 'player' ? '1. OYUNCU' : '2. OYUNCU';
      title = '🏆 $winnerName KAZANDI!';
      titleColor = winner == 'player'
          ? NotebookColors.inkBlue
          : NotebookColors.inkAmber;
      desc = '$winnerName rakibinin tüm donanmasını batırarak zafere ulaştı!';
    } else {
      if (winner == 'player') {
        title = '🏆 BÜYÜK ZAFER!';
        titleColor = NotebookColors.inkGreen;
        desc =
            'Düşman donanmasının tüm gemilerini batırarak denizlerin hakimi oldunuz!';
      } else {
        title = '💀 MAĞLUBİYET...';
        titleColor = NotebookColors.inkRed;
        desc =
            'Filomuz batırıldı. Düşman sularında taktiksel bir yenilgi aldınız.';
      }
    }

    return Container(
      key: const Key('game-over-modal'),
      color: NotebookColors.inkGraphite.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SketchBorderBox(
          padding: const EdgeInsets.all(24),
          backgroundColor: NotebookColors.paperPanel,
          borderColor: titleColor,
          borderWidth: 2.0,
          seed: 121,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Angled school-stamp style result badge
              Transform.rotate(
                angle: -0.04 * math.pi / 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: titleColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: titleColor, width: 2.0),
                  ),
                  child: Text(
                    title,
                    key: const Key('modal-title'),
                    textAlign: TextAlign.center,
                    style: NotebookTypography.displayTitle(
                      size: 32,
                      color: titleColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                desc,
                key: const Key('modal-desc'),
                textAlign: TextAlign.center,
                style: NotebookTypography.body(
                  size: 15,
                  color: NotebookColors.inkGraphite,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  InkWell(
                    key: const Key('btn-restart'),
                    onTap: viewModel.restartGame,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: NotebookColors.postItYellow,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: NotebookColors.inkBlue,
                          width: 1.8,
                        ),
                      ),
                      child: Text(
                        'Tekrar Oyna',
                        style: NotebookTypography.sectionHeader(
                          size: 15.5,
                          color: NotebookColors.inkBlue,
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key('btn-gameover-main-menu'),
                    onTap: viewModel.returnToMainMenu,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: NotebookColors.paperBase,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: NotebookColors.inkGraphite
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '🏠 Ana Menü',
                        style: NotebookTypography.body(
                          size: 15,
                          color: NotebookColors.inkGraphite,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
