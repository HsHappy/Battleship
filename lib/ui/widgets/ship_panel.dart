import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../view_models/game_view_model.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

class ShipListAndSetupPanel extends StatelessWidget {
  final GameViewModel viewModel;

  const ShipListAndSetupPanel({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final isSetup = viewModel.engine.phase == GamePhase.setup;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: SketchBorderBox(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
              backgroundColor: const Color(0xFFFFFCE8),
              borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
              seed: 61,
              child: isSetup ? _buildSetupControls() : _buildBattleShipList(),
            ),
          ),
          // Slightly angled masking tape strip holding the note onto the graph paper
          Positioned(
            top: 0,
            child: Transform.rotate(
              angle: -0.04,
              child: Container(
                width: 64,
                height: 13,
                decoration: BoxDecoration(
                  color: NotebookColors.postItYellow.withValues(alpha: 0.92),
                  border: Border.all(
                    color: NotebookColors.inkAmber.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetupControls() {
    final board = viewModel.getActiveSetupBoard();
    final placedShips = board.ships;
    final placedCount = placedShips.length;
    final totalCount = viewModel.engine.fleetTemplates.length;
    final isComplete = placedCount == totalCount;

    final String setupTitle;
    if (viewModel.mode == GameMode.localPvp) {
      setupTitle = viewModel.setupPlayer == 'player'
          ? '1. Oyuncu Tersanesi'
          : '2. Oyuncu Tersanesi';
    } else {
      setupTitle = 'Tersane Listesi';
    }

    final String startButtonLabel;
    if (viewModel.mode == GameMode.localPvp &&
        viewModel.setupPlayer == 'player') {
      startButtonLabel = '2. Oyuncuya Geç →';
    } else {
      startButtonLabel = 'Savaşa Başla';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Setup Header
        Container(
          padding: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: NotebookColors.inkGraphite.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  setupTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NotebookTypography.sectionHeader(
                    size: 15,
                    color: NotebookColors.inkBlue,
                  ),
                ),
              ),
              Text(
                '$placedCount / $totalCount',
                key: const Key('setup-placed-count'),
                style: NotebookTypography.body(
                  size: 13.5,
                  color: NotebookColors.inkGraphite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // Setup Map Info & Bot Random Reroll Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: NotebookColors.paperBase,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: NotebookColors.inkGraphite.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  key: const Key('theme-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: NotebookColors.postItYellow.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: NotebookColors.inkGraphite.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    '${viewModel.engine.theme.icon} ${viewModel.engine.theme.name} · ${viewModel.boardSize}×${viewModel.boardSize}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NotebookTypography.label(
                      size: 11.5,
                      color: NotebookColors.inkGraphite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (viewModel.mode == GameMode.vsBot) ...[
                const SizedBox(width: 6),
                InkWell(
                  key: const Key('btn-reroll-bot-map'),
                  onTap: viewModel.rerollBotMap,
                  borderRadius: BorderRadius.circular(5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: NotebookColors.paperPanel,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: NotebookColors.inkBlue.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      '🎲 Yeni Harita',
                      style: NotebookTypography.label(
                        size: 11,
                        color: NotebookColors.inkBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),

        // Dock Ship Checklist
        Column(
          children: viewModel.engine.fleetTemplates.map((template) {
            final isPlaced = placedShips.any((s) => s.id == template.id);
            final isSelected =
                viewModel.selectedShipTemplate?.id == template.id;
            final shipIcon = NotebookColors.getShipIcon(
              shape: template.shape,
              trait: template.trait,
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: MouseRegion(
                onEnter: (e) =>
                    viewModel.showShipInspectorHover(template, e.position),
                onHover: (e) =>
                    viewModel.showShipInspectorHover(template, e.position),
                onExit: (_) => viewModel.hideShipInspectorHover(),
                child: InkWell(
                  key: Key('dock-ship-${template.id}'),
                  onTap: () => viewModel.selectDockShip(template),
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? NotebookColors.postItYellow
                          : NotebookColors.paperPanel,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isSelected
                            ? NotebookColors.inkBlue
                            : (isPlaced
                                ? NotebookColors.inkGreen
                                    .withValues(alpha: 0.55)
                                : NotebookColors.inkGraphite
                                    .withValues(alpha: 0.25)),
                        width: isSelected ? 1.6 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                shipIcon,
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  template.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: NotebookTypography.body(
                                    size: 13,
                                    color: isSelected
                                        ? NotebookColors.inkBlue
                                        : (isPlaced
                                            ? NotebookColors.inkMuted
                                            : NotebookColors.inkGraphite),
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    decoration: isPlaced
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              key: Key('btn-ship-info-${template.id}'),
                              onTap: () =>
                                  viewModel.showShipInspectorModal(template),
                              borderRadius: BorderRadius.circular(4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: NotebookColors.paperBase,
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(
                                    color: NotebookColors.inkGraphite
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: const Text(
                                  'ℹ️',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            if (isPlaced)
                              Text(
                                '✓ Yerleşti',
                                style: NotebookTypography.label(
                                  size: 11.5,
                                  color: NotebookColors.inkGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            else
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(template.size, (_) {
                                  return Container(
                                    width: 7,
                                    height: 7,
                                    margin: const EdgeInsets.only(left: 2),
                                    decoration: BoxDecoration(
                                      color: NotebookColors.inkGraphite
                                          .withValues(alpha: 0.25),
                                      border: Border.all(
                                        color: NotebookColors.inkGraphite,
                                        width: 0.9,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        // Setup Actions
        Container(
          padding: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: NotebookColors.inkGraphite.withValues(alpha: 0.18),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Rotate Button
              InkWell(
                key: const Key('btn-rotate'),
                onTap: viewModel.toggleOrientation,
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: NotebookColors.paperPanel,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: NotebookColors.inkBlue,
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🔄', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 6),
                      Text(
                        viewModel.isVertical ? 'Dikey' : 'Yatay',
                        key: const Key('rotate-label'),
                        style: NotebookTypography.body(
                          size: 13.5,
                          color: NotebookColors.inkBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: NotebookColors.paperBase,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                            color: NotebookColors.inkGraphite
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'R',
                          style: NotebookTypography.coord(
                            size: 10,
                            color: NotebookColors.inkGraphite,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 5),

              // Random & Clear Row
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      key: const Key('btn-random-fleet'),
                      onTap: viewModel.randomizePlayerFleet,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: NotebookColors.paperPanel,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: NotebookColors.inkGraphite
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          '🎲 Rastgele',
                          style: NotebookTypography.body(
                            size: 12.5,
                            color: NotebookColors.inkGraphite,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: InkWell(
                      key: const Key('btn-clear-fleet'),
                      onTap: viewModel.clearPlayerFleet,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: NotebookColors.paperPanel,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color:
                                NotebookColors.inkRed.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          '🗑️ Temizle',
                          style: NotebookTypography.body(
                            size: 12.5,
                            color: NotebookColors.inkRed,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Start Battle Button
              InkWell(
                key: const Key('btn-start-battle'),
                onTap: isComplete ? viewModel.handleSetupContinue : null,
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isComplete
                        ? NotebookColors.postItYellow
                        : NotebookColors.paperBase,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: isComplete
                          ? NotebookColors.inkGreen
                          : NotebookColors.inkGraphite.withValues(alpha: 0.35),
                      width: isComplete ? 1.8 : 1.1,
                    ),
                  ),
                  child: Text(
                    startButtonLabel,
                    style: NotebookTypography.sectionHeader(
                      size: 15,
                      color: isComplete
                          ? NotebookColors.inkGreen
                          : NotebookColors.inkMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBattleShipList() {
    final role = viewModel.currentPerspectiveRole;
    final targetBoard = viewModel.getActiveAttackingBoard(role);
    final targetShips = targetBoard.ships;
    final aliveCount = targetShips.where((s) => !s.isSunk()).length;

    final String title;
    if (viewModel.mode == GameMode.localPvp) {
      title = role == 'player' ? '2. Oyuncu Filosu' : '1. Oyuncu Filosu';
    } else {
      title = 'Düşman Filosu';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: NotebookColors.inkGraphite.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NotebookTypography.sectionHeader(
                    size: 15,
                    color: NotebookColors.inkRed,
                  ),
                ),
              ),
              Text(
                '$aliveCount / ${targetShips.length}',
                key: const Key('ships-alive-count'),
                style: NotebookTypography.body(
                  size: 13.5,
                  color: NotebookColors.inkGraphite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Column(
          children: targetShips.map((ship) {
            final isSunk = ship.isSunk();
            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: MouseRegion(
                onEnter: (e) =>
                    viewModel.showShipInspectorHover(ship, e.position),
                onHover: (e) =>
                    viewModel.showShipInspectorHover(ship, e.position),
                onExit: (_) => viewModel.hideShipInspectorHover(),
                child: Opacity(
                  opacity: isSunk ? 0.55 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isSunk
                          ? NotebookColors.inkRed.withValues(alpha: 0.06)
                          : NotebookColors.paperPanel,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isSunk
                            ? NotebookColors.inkRed.withValues(alpha: 0.5)
                            : NotebookColors.inkGraphite
                                .withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () =>
                                    viewModel.showShipInspectorModal(ship),
                                borderRadius: BorderRadius.circular(4),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: NotebookColors.paperBase,
                                    borderRadius: BorderRadius.circular(3),
                                    border: Border.all(
                                      color: NotebookColors.inkGraphite
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: const Text(
                                    'ℹ️',
                                    style: TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  ship.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: NotebookTypography.body(
                                    size: 13.5,
                                    color: isSunk
                                        ? NotebookColors.inkRed
                                        : NotebookColors.inkGraphite,
                                    decoration: isSunk
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(
                            ship.coordinates.length,
                            (index) {
                              final isDamaged = index < ship.hits.length;
                              return Container(
                                width: 9,
                                height: 9,
                                margin: const EdgeInsets.only(left: 2.5),
                                decoration: BoxDecoration(
                                  color: isDamaged
                                      ? NotebookColors.inkRed
                                      : NotebookColors.inkGraphite
                                          .withValues(alpha: 0.2),
                                  border: Border.all(
                                    color: isDamaged
                                        ? NotebookColors.inkRed
                                        : NotebookColors.inkGraphite,
                                    width: 1.0,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
