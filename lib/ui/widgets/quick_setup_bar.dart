import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../view_models/game_view_model.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

class FleetSetupQuickBar extends StatelessWidget {
  final GameViewModel viewModel;

  const FleetSetupQuickBar({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final board = viewModel.getActiveSetupBoard();
    final placedCount = board.ships.length;
    final totalCount = viewModel.engine.fleetTemplates.length;
    final isComplete = placedCount == totalCount;
    final selected = viewModel.selectedShipTemplate;

    final String indicatorText;
    if (isComplete) {
      indicatorText = '✓ Donanma Hazır!';
    } else if (selected != null) {
      indicatorText = '✎ Seçili: ${selected.name} (${selected.size})';
    } else {
      indicatorText = '⚓ Gemi Seçin';
    }

    final String startLabel;
    if (viewModel.mode == GameMode.localPvp &&
        viewModel.setupPlayer == 'player') {
      startLabel = '2. Oyuncuya →';
    } else {
      startLabel = 'Savaşa Başla';
    }

    return SketchBorderBox(
      key: const Key('fleet-setup-quickbar'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      backgroundColor: NotebookColors.paperPanelTranslucent,
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
      seed: 55,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        indicatorText,
                        key: const Key('quick-ship-indicator'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NotebookTypography.body(
                          size: 13.5,
                          color: isComplete
                              ? NotebookColors.inkGreen
                              : NotebookColors.inkBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (selected != null) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        key: const Key('btn-quick-ship-info'),
                        onTap: () =>
                            viewModel.showShipInspectorModal(selected),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: NotebookColors.postItYellow,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: NotebookColors.inkGraphite
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: const Text(
                            'ℹ️',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '$placedCount / $totalCount',
                key: const Key('quick-placed-indicator'),
                style: NotebookTypography.body(
                  size: 13,
                  color: NotebookColors.inkGraphite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildQuickButton(
                  key: const Key('btn-quick-rotate'),
                  onTap: viewModel.toggleOrientation,
                  label: '🔄 ${viewModel.isVertical ? "Dikey" : "Yatay"}',
                  borderColor: NotebookColors.inkBlue,
                  textColor: NotebookColors.inkBlue,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: _buildQuickButton(
                  key: const Key('btn-quick-random'),
                  onTap: viewModel.randomizePlayerFleet,
                  label: '🎲 Rastgele',
                  borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.5),
                  textColor: NotebookColors.inkGraphite,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 2,
                child: _buildQuickButton(
                  key: const Key('btn-quick-clear'),
                  onTap: viewModel.clearPlayerFleet,
                  label: '🗑️',
                  borderColor: NotebookColors.inkRed.withValues(alpha: 0.5),
                  textColor: NotebookColors.inkRed,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: Opacity(
                  opacity: isComplete ? 1.0 : 0.4,
                  child: InkWell(
                    key: const Key('btn-quick-start'),
                    onTap: isComplete ? viewModel.handleSetupContinue : null,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: NotebookColors.postItYellow,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: NotebookColors.inkGreen,
                          width: 1.6,
                        ),
                      ),
                      child: Text(
                        startLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NotebookTypography.body(
                          size: 12.5,
                          color: NotebookColors.inkGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickButton({
    required Key key,
    required VoidCallback onTap,
    required String label,
    required Color borderColor,
    required Color textColor,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: NotebookColors.paperPanel,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: NotebookTypography.body(
            size: 12.5,
            color: textColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
