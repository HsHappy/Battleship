import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../view_models/game_view_model.dart';
import '../theme/notebook_theme.dart';

class TacticalHudBar extends StatelessWidget {
  final GameViewModel viewModel;
  final bool isDesktop;

  const TacticalHudBar({
    super.key,
    required this.viewModel,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    final currentMana = viewModel.currentActiveMana;
    final maxMana = viewModel.engine.maxMana;
    final manaPerRound = viewModel.engine.manaPerRound;
    final canChargeMana = viewModel.engine.phase == GamePhase.battle &&
        !viewModel.isTransitioning &&
        currentMana < maxMana &&
        (viewModel.mode == GameMode.localPvp ||
            viewModel.engine.currentTurn == 'player');

    final manaSection = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Mana Gücü',
                  style: NotebookTypography.sectionHeader(
                    size: 14.5,
                    color: NotebookColors.inkBlue,
                  ),
                ),
                const SizedBox(width: 8),
                Opacity(
                  opacity: canChargeMana ? 1.0 : 0.42,
                  child: InkWell(
                    key: const Key('btn-mana-charge'),
                    onTap: viewModel.chargeMana,
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: canChargeMana
                            ? NotebookColors.postItYellow
                            : NotebookColors.paperPanel,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: canChargeMana
                              ? NotebookColors.inkBlue
                              : NotebookColors.inkGraphite
                                  .withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        '⚡ +2 Mana',
                        style: NotebookTypography.label(
                          size: 11.5,
                          color: canChargeMana
                              ? NotebookColors.inkBlue
                              : NotebookColors.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$currentMana / $maxMana (+$manaPerRound/Tur)',
                key: const Key('mana-count-text'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NotebookTypography.body(
                  size: 13,
                  color: NotebookColors.inkGraphite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 13,
          child: Row(
            children: List.generate(maxMana, (index) {
              final isFilled = index < currentMana;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: index < maxMana - 1 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: isFilled
                        ? NotebookColors.postItYellow
                        : NotebookColors.paperBase,
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(
                      color: isFilled
                          ? NotebookColors.inkBlue
                          : NotebookColors.inkGraphite.withValues(alpha: 0.35),
                      width: isFilled ? 1.4 : 1.0,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );

    final abilitiesSection = Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: Abilities.values.map((ability) {
        return Expanded(
          child: _buildAbilityCard(ability),
        );
      }).toList(),
    );

    return Container(
      key: const Key('hud-bar'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 20 : 10,
        vertical: isDesktop ? 6 : 7,
      ),
      decoration: BoxDecoration(
        color: NotebookColors.paperBase.withValues(alpha: 0.78),
        border: Border(
          top: BorderSide(
            color: NotebookColors.inkGraphite.withValues(alpha: 0.32),
            width: 1.3,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 1020 : 600),
          child: isDesktop
              ? Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: manaSection,
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      flex: 7,
                      child: abilitiesSection,
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    manaSection,
                    const SizedBox(height: 8),
                    abilitiesSection,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildAbilityCard(AbilityConfig ability) {
    final isSelected = viewModel.selectedAbility == ability.id;
    final isEnabled = viewModel.isAbilityEnabled(ability);
    final isShaking = viewModel.shakingAbilityId == ability.id;

    return TweenAnimationBuilder<double>(
      key: ValueKey('${ability.id}_$isShaking'),
      tween: Tween<double>(begin: 0, end: isShaking ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 350),
      builder: (context, value, child) {
        final dx = isShaking
            ? (value < 0.25
                ? -5.0
                : (value < 0.5 ? 5.0 : (value < 0.75 ? -4.0 : 0.0)))
            : 0.0;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: Opacity(
        opacity: isEnabled || isSelected ? 1.0 : 0.42,
        child: InkWell(
          key: Key('btn-ability-${ability.id}'),
          onTap: () => viewModel.toggleAbility(ability.id),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.only(top: 9, left: 2, right: 2),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                // Post-it note ability card
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  transform: isSelected
                      ? Matrix4.translationValues(0, -3, 0)
                      : Matrix4.identity(),
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? NotebookColors.postItYellow
                        : NotebookColors.paperPanel,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isSelected
                          ? NotebookColors.inkBlue
                          : NotebookColors.inkGraphite.withValues(alpha: 0.45),
                      width: isSelected ? 1.8 : 1.1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A2B3440),
                        offset: Offset(1.5, 1.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Text(
                            ability.icon,
                            style: const TextStyle(fontSize: 18),
                          ),
                          Positioned(
                            bottom: -2,
                            right: -12,
                            child: Container(
                              width: 14,
                              height: 14,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: NotebookColors.paperBase,
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                  color: NotebookColors.inkGraphite
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                ability.shortcut,
                                style: NotebookTypography.coord(
                                  size: 9.5,
                                  color: NotebookColors.inkGraphite,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ability.hudLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NotebookTypography.body(
                          size: 11.5,
                          color: isSelected
                              ? NotebookColors.inkBlue
                              : NotebookColors.inkGraphite,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        ability.areaLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NotebookTypography.label(
                          size: 10,
                          color: NotebookColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                // Mana Cost Tape Tag
                Positioned(
                  top: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? NotebookColors.inkBlue
                          : NotebookColors.paperPanel,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: NotebookColors.inkBlue,
                        width: 1.1,
                      ),
                    ),
                    child: Text(
                      '${ability.manaCost} M',
                      style: NotebookTypography.label(
                        size: 10,
                        color: isSelected
                            ? Colors.white
                            : NotebookColors.inkBlue,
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
    );
  }
}
