import 'package:flutter/material.dart';

import '../../view_models/game_view_model.dart';
import '../theme/notebook_theme.dart';

class AppHeaderBar extends StatelessWidget {
  final GameViewModel viewModel;

  const AppHeaderBar({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isSmallMobile = screenWidth < 460;

    Color turnColor = NotebookColors.inkBlue;
    if (viewModel.turnPillStyle == 'opponent') {
      turnColor = NotebookColors.inkAmber;
    } else if (viewModel.turnPillStyle == 'player-2') {
      turnColor = NotebookColors.inkAmber;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallMobile ? 8 : 16,
        vertical: isSmallMobile ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: NotebookColors.paperBase.withValues(alpha: 0.76),
        border: Border(
          bottom: BorderSide(
            color: NotebookColors.inkGraphite.withValues(alpha: 0.32),
            width: 1.4,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.edit_rounded,
                size: 18,
                color: NotebookColors.inkBlue,
              ),
              const SizedBox(width: 6),
              Text(
                'AMİRAL BATTI',
                style: NotebookTypography.displayTitle(
                  size: isSmallMobile ? 21 : 25,
                  color: NotebookColors.inkBlue,
                  letterSpacing: isSmallMobile ? 0.4 : 1.0,
                ),
              ),
            ],
          ),
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Hand-circled Turn Pill
                  Container(
                    key: const Key('turn-pill'),
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallMobile ? 8 : 12,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: NotebookColors.postItYellow.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: turnColor, width: 1.5),
                    ),
                    child: Text(
                      viewModel.turnPillText,
                      style: NotebookTypography.body(
                        size: isSmallMobile ? 12 : 13.5,
                        color: turnColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // Overcharge Stamp
                  if (viewModel.isOverchargeArmed) ...[
                    const SizedBox(width: 6),
                    Container(
                      key: const Key('overcharge-badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: NotebookColors.inkAmber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: NotebookColors.inkAmber,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        '⚡ AŞIRI YÜKLEME',
                        style: NotebookTypography.body(
                          size: 12,
                          color: NotebookColors.inkAmber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(width: 6),

                  // Quit Button
                  InkWell(
                    key: const Key('btn-quit-game'),
                    onTap: viewModel.requestQuitGame,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallMobile ? 8 : 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: NotebookColors.paperPanel,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: NotebookColors.inkRed.withValues(alpha: 0.65),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🏳️', style: TextStyle(fontSize: 12)),
                          if (!isSmallMobile) ...[
                            const SizedBox(width: 4),
                            Text(
                              'Çıkış',
                              style: NotebookTypography.body(
                                size: 13,
                                color: NotebookColors.inkRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(width: 4),

                  // Sound Button
                  IconButton(
                    key: const Key('sound-btn'),
                    onPressed: viewModel.toggleMute,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: const EdgeInsets.all(4),
                    tooltip: 'Sesi Aç/Kapat',
                    icon: Text(
                      viewModel.isMuted ? '🔇' : '🔊',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MobileTabsBar extends StatelessWidget {
  final GameViewModel viewModel;

  const MobileTabsBar({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('mobile-tabs'),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      decoration: BoxDecoration(
        color: NotebookColors.paperBase.withValues(alpha: 0.92),
        border: Border(
          bottom: BorderSide(
            color: NotebookColors.inkGraphite.withValues(alpha: 0.28),
            width: 1.2,
          ),
        ),
      ),
      child: Row(
        children: [
          _buildTabButton(
            key: const Key('tab-radar'),
            tabId: 'radar',
            label: '🎯 Düşman Radarı',
          ),
          const SizedBox(width: 6),
          _buildTabButton(
            key: const Key('tab-fleet'),
            tabId: 'fleet',
            label: '🛡️ Filom',
          ),
          const SizedBox(width: 6),
          _buildTabButton(
            key: const Key('tab-ships'),
            tabId: 'ships',
            label: '📋 Gemi Listesi',
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required Key key,
    required String tabId,
    required String label,
  }) {
    final isActive = viewModel.activeMobileTab == tabId;
    return Expanded(
      child: InkWell(
        key: key,
        onTap: () => viewModel.switchMobileTab(tabId),
        borderRadius: BorderRadius.circular(5),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive
                ? NotebookColors.postItYellow
                : NotebookColors.paperPanel.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isActive
                  ? NotebookColors.inkBlue
                  : NotebookColors.inkGraphite.withValues(alpha: 0.28),
              width: isActive ? 1.6 : 1.0,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NotebookTypography.body(
              size: 13,
              color: isActive
                  ? NotebookColors.inkBlue
                  : NotebookColors.inkGraphite,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
