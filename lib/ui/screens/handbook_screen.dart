import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

/// 4th Screen: Kaptan El Kitabı — Donanma pasifleri, özel yetenekler ve
/// harita/kurallar rehberi (doğrudan core/constants.dart verilerinden beslenir).
class HandbookScreen extends StatefulWidget {
  const HandbookScreen({super.key});

  @override
  State<HandbookScreen> createState() => _HandbookScreenState();
}

class _HandbookScreenState extends State<HandbookScreen> {
  int _activeTab = 0; // 0: Donanma, 1: Yetenekler, 2: Harita & Kurallar

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 680;

    return Scaffold(
      key: const Key('handbook-screen'),
      backgroundColor: NotebookColors.paperBase,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(
            child: NotebookPaperBackground(child: SizedBox.expand()),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: NotebookColors.paperPanelTranslucent,
                    border: Border(
                      bottom: BorderSide(
                        color: NotebookColors.inkGraphite.withValues(alpha: 0.3),
                        width: 1.3,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        key: const Key('btn-handbook-back'),
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(5),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: NotebookColors.paperPanel,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: NotebookColors.inkGraphite
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            '← Geri',
                            style: NotebookTypography.body(
                              size: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '📖 KAPTAN EL KİTABI',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NotebookTypography.displayTitle(
                            size: isWide ? 30 : 24,
                            color: NotebookColors.inkBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Notebook Tabs
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isWide ? 24 : 12,
                        12,
                        isWide ? 24 : 12,
                        4,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildTabButton(
                              key: const Key('handbook-tab-fleet'),
                              label: '🚢 Donanma',
                              isSelected: _activeTab == 0,
                              onTap: () => setState(() => _activeTab = 0),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTabButton(
                              key: const Key('handbook-tab-abilities'),
                              label: '⚡ Yetenekler',
                              isSelected: _activeTab == 1,
                              onTap: () => setState(() => _activeTab = 1),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTabButton(
                              key: const Key('handbook-tab-maps'),
                              label: '🗺️ Harita',
                              isSelected: _activeTab == 2,
                              onTap: () => setState(() => _activeTab = 2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: ListView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isWide ? 24 : 12,
                          vertical: 10,
                        ),
                        children: switch (_activeTab) {
                          0 => _buildFleetTab(),
                          1 => _buildAbilitiesTab(),
                          _ => _buildMapsAndRulesTab(),
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required Key key,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? NotebookColors.postItYellow
              : NotebookColors.paperPanel,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: isSelected
                ? NotebookColors.inkBlue
                : NotebookColors.inkGraphite.withValues(alpha: 0.35),
            width: isSelected ? 1.7 : 1.0,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: NotebookTypography.body(
            size: 13.5,
            color: isSelected
                ? NotebookColors.inkBlue
                : NotebookColors.inkGraphite,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFleetTab() {
    return [
      for (int i = 0; i < defaultFleet.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildShipCard(defaultFleet[i], seed: i * 17 + 11),
        ),
    ];
  }

  Widget _buildShipCard(ShipTemplate ship, {required int seed}) {
    final icon = NotebookColors.getShipIcon(
      shape: ship.shape,
      trait: ship.trait,
    );
    final traitIcon = NotebookColors.getTraitIcon(ship.trait);

    return SketchBorderBox(
      padding: const EdgeInsets.all(12),
      backgroundColor: NotebookColors.paperPanelTranslucent,
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
      seed: seed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ship.name,
                  style: NotebookTypography.sectionHeader(
                    size: 16.5,
                    color: NotebookColors.inkBlue,
                  ),
                ),
              ),
              // Mini sketched blocks
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(ship.size, (_) {
                  return Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(left: 2.5),
                    decoration: BoxDecoration(
                      color: NotebookColors.inkGraphite.withValues(alpha: 0.25),
                      border: Border.all(
                        color: NotebookColors.inkGraphite,
                        width: 1.1,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: NotebookColors.postItYellow,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: NotebookColors.inkGraphite.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              '$traitIcon ${ship.traitName.isNotEmpty ? ship.traitName : "Standart Gövde"} (${ship.size} Kare${ship.shape == "L" ? " · L-Şekli" : ""})',
              style: NotebookTypography.label(
                size: 12.5,
                color: NotebookColors.inkGraphite,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ship.traitDesc.isNotEmpty
                ? ship.traitDesc
                : 'Klasik donanma standartlarına uygun sağlam harp gemisi.',
            style: NotebookTypography.body(size: 14),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAbilitiesTab() {
    return [
      for (int i = 0; i < Abilities.values.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildAbilityCard(Abilities.values[i], seed: i * 19 + 29),
        ),
    ];
  }

  Widget _buildAbilityCard(AbilityConfig ability, {required int seed}) {
    return SketchBorderBox(
      padding: const EdgeInsets.all(12),
      backgroundColor: NotebookColors.paperPanelTranslucent,
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
      seed: seed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(ability.icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ability.name,
                  style: NotebookTypography.sectionHeader(
                    size: 16,
                    color: NotebookColors.inkBlue,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: NotebookColors.postItYellow,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: NotebookColors.inkBlue),
                ),
                child: Text(
                  '${ability.manaCost} Mana · Tuş ${ability.shortcut}',
                  style: NotebookTypography.label(
                    size: 12,
                    color: NotebookColors.inkBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Etki Alanı: ${ability.areaLabel}',
            style: NotebookTypography.label(
              size: 12.5,
              color: NotebookColors.inkAmber,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ability.description,
            style: NotebookTypography.body(size: 14),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMapsAndRulesTab() {
    return [
      SketchBorderBox(
        padding: const EdgeInsets.all(12),
        backgroundColor: NotebookColors.postItYellow.withValues(alpha: 0.72),
        borderColor: NotebookColors.inkAmber,
        seed: 71,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '⚡ Temel Savaş Kuralları & Aşırı Yükleme',
              style: NotebookTypography.sectionHeader(
                size: 16,
                color: NotebookColors.inkAmber,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '• İsabetli her atış sana ekstra tur kazandırır.\n'
              '• Üst üste 3 isabet yaparsan Aşırı Yükleme (Overcharge) açılır ve sonraki atışın artı (+) şeklinde 5 kareyi birden vurur.\n'
              '• Her tur +1 Mana kazanırsın; istersen turunu pas geçip +2 Mana doldurabilirsin.\n'
              '• Klavye kısayolları: R ile gemi döndür, 1–6 ile yetenek seç, ESC ile iptal et.',
              style: NotebookTypography.body(size: 14),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      for (int i = 0; i < MapThemes.values.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SketchBorderBox(
            padding: const EdgeInsets.all(12),
            backgroundColor: NotebookColors.paperPanelTranslucent,
            borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
            seed: i * 23 + 83,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      MapThemes.values[i].icon,
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            MapThemes.values[i].name,
                            style: NotebookTypography.sectionHeader(
                              size: 16,
                              color: NotebookColors.inkBlue,
                            ),
                          ),
                          Text(
                            MapThemes.values[i].modalShortDesc,
                            style: NotebookTypography.label(
                              size: 12,
                              color: NotebookColors.inkAmber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  MapThemes.values[i].desc,
                  style: NotebookTypography.body(size: 14),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}
