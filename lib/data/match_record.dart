import '../core/constants.dart';

/// Immutable record of a completed Battleship match persisted in SQLite.
class MatchRecord {
  final int? id;
  final DateTime playedAt;
  final GameMode mode;
  final int boardSize;
  final String mapThemeId;
  final String mapThemeName;
  final String winner; // 'player' | 'opponent'
  final int playerShots;
  final int playerHits;
  final int durationSeconds;

  const MatchRecord({
    this.id,
    required this.playedAt,
    required this.mode,
    required this.boardSize,
    required this.mapThemeId,
    required this.mapThemeName,
    required this.winner,
    required this.playerShots,
    required this.playerHits,
    required this.durationSeconds,
  });

  double get accuracy =>
      playerShots <= 0 ? 0.0 : (playerHits / playerShots) * 100.0;

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'played_at': playedAt.toIso8601String(),
      'mode': mode == GameMode.localPvp ? 'local_pvp' : 'vs_bot',
      'board_size': boardSize,
      'map_theme_id': mapThemeId,
      'map_theme_name': mapThemeName,
      'winner': winner,
      'player_shots': playerShots,
      'player_hits': playerHits,
      'duration_seconds': durationSeconds,
    };
  }

  factory MatchRecord.fromMap(Map<String, Object?> map) {
    final modeStr = map['mode'] as String? ?? 'vs_bot';
    return MatchRecord(
      id: map['id'] as int?,
      playedAt: DateTime.tryParse(map['played_at'] as String? ?? '') ??
          DateTime.now(),
      mode: modeStr == 'local_pvp' ? GameMode.localPvp : GameMode.vsBot,
      boardSize: (map['board_size'] as num?)?.toInt() ?? defaultBoardSize,
      mapThemeId: map['map_theme_id'] as String? ?? MapThemes.ocean.id,
      mapThemeName: map['map_theme_name'] as String? ?? MapThemes.ocean.name,
      winner: map['winner'] as String? ?? 'player',
      playerShots: (map['player_shots'] as num?)?.toInt() ?? 0,
      playerHits: (map['player_hits'] as num?)?.toInt() ?? 0,
      durationSeconds: (map['duration_seconds'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Aggregated all-time statistics shown at the top of the Logbook screen.
class MatchStats {
  final int totalMatches;
  final int botWins;
  final int botLosses;
  final int pvpMatches;
  final double? botWinRate;
  final double? averageAccuracy;
  final int bestWinStreak;

  const MatchStats({
    required this.totalMatches,
    required this.botWins,
    required this.botLosses,
    required this.pvpMatches,
    required this.botWinRate,
    required this.averageAccuracy,
    required this.bestWinStreak,
  });

  factory MatchStats.fromRecords(List<MatchRecord> records) {
    if (records.isEmpty) {
      return const MatchStats(
        totalMatches: 0,
        botWins: 0,
        botLosses: 0,
        pvpMatches: 0,
        botWinRate: null,
        averageAccuracy: null,
        bestWinStreak: 0,
      );
    }

    int botWins = 0;
    int botLosses = 0;
    int pvpMatches = 0;
    double accuracySum = 0.0;
    int accuracyCount = 0;

    for (final r in records) {
      if (r.mode == GameMode.vsBot) {
        if (r.winner == 'player') {
          botWins++;
        } else {
          botLosses++;
        }
      } else {
        pvpMatches++;
      }

      if (r.playerShots > 0) {
        accuracySum += r.accuracy;
        accuracyCount++;
      }
    }

    // Compute best consecutive bot win streak in chronological order
    final chronologicalBotMatches = records
        .where((r) => r.mode == GameMode.vsBot)
        .toList()
      ..sort((a, b) => a.playedAt.compareTo(b.playedAt));

    int bestStreak = 0;
    int currentStreak = 0;
    for (final r in chronologicalBotMatches) {
      if (r.winner == 'player') {
        currentStreak++;
        if (currentStreak > bestStreak) bestStreak = currentStreak;
      } else {
        currentStreak = 0;
      }
    }

    final totalBot = botWins + botLosses;
    return MatchStats(
      totalMatches: records.length,
      botWins: botWins,
      botLosses: botLosses,
      pvpMatches: pvpMatches,
      botWinRate: totalBot == 0 ? null : (botWins / totalBot) * 100.0,
      averageAccuracy:
          accuracyCount == 0 ? null : accuracySum / accuracyCount,
      bestWinStreak: bestStreak,
    );
  }
}
