import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/match_history_repository.dart';
import '../../data/match_record.dart';
import '../painters/sketch_primitives.dart';
import '../theme/notebook_theme.dart';

/// 3rd Screen: Seyir Defteri (Skor & Maç Geçmişi) backed by embedded SQLite.
class LogbookScreen extends StatefulWidget {
  final MatchHistoryRepository repository;

  const LogbookScreen({super.key, required this.repository});

  @override
  State<LogbookScreen> createState() => _LogbookScreenState();
}

class _LogbookScreenState extends State<LogbookScreen> {
  GameMode? _modeFilter;
  List<MatchRecord> _allRecords = const [];
  List<MatchRecord> _visibleRecords = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final all = await widget.repository.getMatches();
      final visible = _modeFilter == null
          ? all
          : await widget.repository.getMatches(modeFilter: _modeFilter);
      if (!mounted) return;
      setState(() {
        _allRecords = all;
        _visibleRecords = visible;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _setFilter(GameMode? filter) async {
    if (_modeFilter == filter) return;
    setState(() {
      _modeFilter = filter;
    });
    await _loadData();
  }

  Future<void> _deleteMatch(MatchRecord record) async {
    final id = record.id;
    if (id == null) return;
    await widget.repository.deleteMatch(id);
    await _loadData();
  }

  Future<void> _confirmClearAll() async {
    if (_allRecords.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NotebookColors.paperPanel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: NotebookColors.inkAmber, width: 1.6),
        ),
        title: Text(
          'Seyir Defterini Temizle',
          style: NotebookTypography.displayTitle(
            size: 26,
            color: NotebookColors.inkAmber,
          ),
        ),
        content: Text(
          'Kaydedilmiş tüm maç geçmişi ve istatistikler silinecek. Emin misin?',
          style: NotebookTypography.body(size: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Vazgeç',
              style: NotebookTypography.body(
                size: 14,
                color: NotebookColors.inkMuted,
              ),
            ),
          ),
          TextButton(
            key: const Key('btn-confirm-clear-logbook'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Tümünü Sil',
              style: NotebookTypography.body(
                size: 14,
                color: NotebookColors.inkRed,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.repository.clearAll();
      await _loadData();
    }
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} $h:$min';
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '< 1dk';
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    if (m == 0) return '${s}sn';
    return '${m}dk ${s}sn';
  }

  @override
  Widget build(BuildContext context) {
    final stats = MatchStats.fromRecords(_allRecords);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 680;

    return Scaffold(
      key: const Key('logbook-screen'),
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
                // Top Notebook Header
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
                        key: const Key('btn-logbook-back'),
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
                          '📓 SEYİR DEFTERİ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NotebookTypography.displayTitle(
                            size: isWide ? 30 : 24,
                            color: NotebookColors.inkBlue,
                          ),
                        ),
                      ),
                      if (_allRecords.isNotEmpty)
                        InkWell(
                          key: const Key('btn-clear-logbook'),
                          onTap: _confirmClearAll,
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
                                color: NotebookColors.inkRed
                                    .withValues(alpha: 0.65),
                              ),
                            ),
                            child: Text(
                              isWide ? '🗑️ Temizle' : '🗑️',
                              style: NotebookTypography.body(
                                size: 13.5,
                                color: NotebookColors.inkRed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: ListView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isWide ? 24 : 12,
                          vertical: 14,
                        ),
                        children: [
                          _buildStatsGrid(stats, isWide: isWide),
                          const SizedBox(height: 14),
                          _buildFilterRow(),
                          const SizedBox(height: 12),
                          if (!_loading)
                            if (_visibleRecords.isEmpty)
                              _buildEmptyState()
                            else
                              ..._visibleRecords.map(_buildMatchCard),
                        ],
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

  Widget _buildStatsGrid(MatchStats stats, {required bool isWide}) {
    final cards = [
      _StatCardData(
        label: 'Toplam Maç',
        value: '${stats.totalMatches}',
        accent: NotebookColors.inkBlue,
        seed: 11,
      ),
      _StatCardData(
        label: 'Bot Galibiyet',
        value: stats.botWinRate == null
            ? '—'
            : '%${stats.botWinRate!.round()}',
        accent: NotebookColors.inkGreen,
        seed: 23,
      ),
      _StatCardData(
        label: 'Ort. İsabet',
        value: stats.averageAccuracy == null
            ? '—'
            : '%${stats.averageAccuracy!.round()}',
        accent: NotebookColors.inkAmber,
        seed: 37,
      ),
      _StatCardData(
        label: 'En İyi Seri',
        value: '${stats.bestWinStreak} Maç',
        accent: NotebookColors.inkRed,
        seed: 51,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: _buildStatCard(cards[i])),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatCard(cards[0])),
            const SizedBox(width: 8),
            Expanded(child: _buildStatCard(cards[1])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildStatCard(cards[2])),
            const SizedBox(width: 8),
            Expanded(child: _buildStatCard(cards[3])),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(_StatCardData data) {
    return SketchBorderBox(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      backgroundColor: NotebookColors.postItYellow.withValues(alpha: 0.72),
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.65),
      seed: data.seed,
      child: Column(
        children: [
          Text(
            data.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NotebookTypography.label(
              size: 12.5,
              color: NotebookColors.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NotebookTypography.displayTitle(
              size: 28,
              color: data.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildFilterChip(
          key: const Key('filter-all'),
          label: 'Tümü',
          selected: _modeFilter == null,
          onTap: () => _setFilter(null),
        ),
        _buildFilterChip(
          key: const Key('filter-bot'),
          label: '🤖 Bota Karşı',
          selected: _modeFilter == GameMode.vsBot,
          onTap: () => _setFilter(GameMode.vsBot),
        ),
        _buildFilterChip(
          key: const Key('filter-pvp'),
          label: '👥 2 Oyuncu',
          selected: _modeFilter == GameMode.localPvp,
          onTap: () => _setFilter(GameMode.localPvp),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? NotebookColors.postItYellow
              : NotebookColors.paperPanel,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: selected
                ? NotebookColors.inkBlue
                : NotebookColors.inkGraphite.withValues(alpha: 0.35),
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: NotebookTypography.body(
            size: 13.5,
            color:
                selected ? NotebookColors.inkBlue : NotebookColors.inkGraphite,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SketchBorderBox(
      key: const Key('logbook-empty-state'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      backgroundColor: NotebookColors.paperPanelTranslucent,
      borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.5),
      seed: 99,
      child: Column(
        children: [
          const Text('⚓', style: TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text(
            'Henüz deftere işlenmiş bir savaş yok',
            textAlign: TextAlign.center,
            style: NotebookTypography.displayTitle(
              size: 26,
              color: NotebookColors.inkGraphite,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Bir maçı tamamladığında sonuçlar ve isabet istatistikleri buraya otomatik olarak kaydedilir.',
            textAlign: TextAlign.center,
            style: NotebookTypography.body(
              size: 14,
              color: NotebookColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchCard(MatchRecord record) {
    final isBot = record.mode == GameMode.vsBot;
    final String resultLabel;
    final Color resultColor;
    if (isBot) {
      if (record.winner == 'player') {
        resultLabel = '🏆 ZAFER';
        resultColor = NotebookColors.inkGreen;
      } else {
        resultLabel = '💀 YENİLGİ';
        resultColor = NotebookColors.inkRed;
      }
    } else {
      resultLabel =
          record.winner == 'player' ? '🏆 1. OYUNCU' : '🏆 2. OYUNCU';
      resultColor = record.winner == 'player'
          ? NotebookColors.inkBlue
          : NotebookColors.inkAmber;
    }

    final modeText = isBot ? 'Bota Karşı' : '2 Oyuncu';
    final accuracyText = record.playerShots > 0
        ? '${record.playerHits}/${record.playerShots} isabet (%${record.accuracy.round()})'
        : 'Atış yok';

    return Padding(
      key: Key('logbook-row-${record.id ?? 0}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: SketchBorderBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        backgroundColor: NotebookColors.paperPanelTranslucent,
        borderColor: NotebookColors.inkGraphite.withValues(alpha: 0.55),
        seed: (record.id ?? 1) * 13 + 7,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: resultColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: resultColor),
                        ),
                        child: Text(
                          resultLabel,
                          style: NotebookTypography.body(
                            size: 13,
                            color: resultColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '$modeText • ${record.boardSize}×${record.boardSize} • ${record.mapThemeName}',
                        style: NotebookTypography.body(
                          size: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_formatDate(record.playedAt)} • $accuracyText • ${_formatDuration(record.durationSeconds)}',
                    style: NotebookTypography.label(
                      size: 12.5,
                      color: NotebookColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (record.id != null) ...[
              const SizedBox(width: 8),
              IconButton(
                key: Key('btn-delete-match-${record.id}'),
                onPressed: () => _deleteMatch(record),
                tooltip: 'Kaydı Sil',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: NotebookColors.inkRed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCardData {
  final String label;
  final String value;
  final Color accent;
  final int seed;

  const _StatCardData({
    required this.label,
    required this.value,
    required this.accent,
    required this.seed,
  });
}
