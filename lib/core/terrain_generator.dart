import 'dart:math';

import 'board.dart';
import 'constants.dart';
import 'ship.dart';

class TerrainData {
  final MapTheme theme;
  final List<GridCoord> obstacles;
  final Set<String> obstacleKeys;

  const TerrainData({
    required this.theme,
    required this.obstacles,
    required this.obstacleKeys,
  });
}

class TerrainGenerator {
  static final Random _random = Random();

  /// Resolves the theme object given a theme ID or 'random'.
  static MapTheme resolveTheme([String? themeId = ThemeSelection.random]) {
    if (themeId == null ||
        themeId.isEmpty ||
        themeId == ThemeSelection.random) {
      return MapThemes.values[_random.nextInt(MapThemes.values.length)];
    }
    for (final t in MapThemes.values) {
      if (t.id == themeId) return t;
    }
    return MapThemes.ocean;
  }

  /// Generates obstacle cells for a given boardSize and theme.
  /// Ensures the fleet can be placed comfortably without deadlock.
  static TerrainData generateTerrain({
    int boardSize = defaultBoardSize,
    String? themeId = ThemeSelection.random,
    List<ShipTemplate> fleetTemplates = defaultFleet,
    int maxRetries = 50,
  }) {
    final theme = resolveTheme(themeId);
    final totalCells = boardSize * boardSize;

    final minDensity = theme.densityRange[0];
    final maxDensity = theme.densityRange[1];
    final targetDensity =
        minDensity + _random.nextDouble() * (maxDensity - minDensity);
    var targetObstacleCount = (totalCells * targetDensity).round();

    // Hard safety clamp: Never allow obstacles to take more than 20% of the board
    targetObstacleCount = min(targetObstacleCount, (totalCells * 0.20).floor());

    if (targetObstacleCount == 0) {
      return TerrainData(
        theme: theme,
        obstacles: const [],
        obstacleKeys: <String>{},
      );
    }

    const dirs = <List<int>>[
      [0, 1],
      [1, 0],
      [0, -1],
      [-1, 0],
    ];

    for (var attempt = 0; attempt < maxRetries; attempt++) {
      final obstacles = <String>{};
      var placedCount = 0;
      var clusterAttempts = 0;

      while (placedCount < targetObstacleCount && clusterAttempts < 200) {
        clusterAttempts++;
        final int clusterSize;
        if (theme.id == MapThemes.archipelago.id) {
          clusterSize = _random.nextInt(3) + 1; // 1 to 3 cells per island
        } else if (theme.id == MapThemes.arctic.id) {
          clusterSize = _random.nextDouble() < 0.6 ? 2 : 1;
        } else {
          clusterSize = 1;
        }

        final seedR = _random.nextInt(boardSize);
        final seedC = _random.nextInt(boardSize);

        final candidates = <GridCoord>[GridCoord(seedR, seedC)];
        if (clusterSize > 1) {
          for (var i = 1; i < clusterSize; i++) {
            final dir = dirs[_random.nextInt(dirs.length)];
            final nr = seedR + dir[0];
            final nc = seedC + dir[1];
            if (nr >= 0 && nr < boardSize && nc >= 0 && nc < boardSize) {
              candidates.add(GridCoord(nr, nc));
            }
          }
        }

        for (final cand in candidates) {
          final key = cand.key;
          if (!obstacles.contains(key) && placedCount < targetObstacleCount) {
            obstacles.add(key);
            placedCount++;
          }
        }
      }

      final coords = obstacles.map(GridCoord.fromKey).toList();

      // Solvability check: Ensure all ships can still be successfully placed
      final testBoard = Board(boardSize);
      testBoard.setObstacles(coords);

      try {
        final fleetPlaced = testBoard.randomizeFleet(fleetTemplates);
        if (fleetPlaced && testBoard.ships.length == fleetTemplates.length) {
          return TerrainData(
            theme: theme,
            obstacles: coords,
            obstacleKeys: obstacles,
          );
        }
      } catch (_) {
        // Retry with a new seed
      }
    }

    return TerrainData(
      theme: theme,
      obstacles: const [],
      obstacleKeys: <String>{},
    );
  }
}
