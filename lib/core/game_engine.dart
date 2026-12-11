import 'dart:math';

import 'board.dart';
import 'constants.dart';
import 'ship.dart';
import 'terrain_generator.dart';

class StartBattleResult {
  final bool valid;
  final String? error;

  const StartBattleResult({required this.valid, this.error});
}

class AbilityUseResult {
  final bool valid;
  final String? error;
  final AbilityConfig? ability;
  final BoardActionResult? result;
  final bool keepsTurn;
  final bool gameOver;
  final String? winner;
  final List<PatrolMoveEvent> patrolMoves;

  const AbilityUseResult({
    required this.valid,
    this.error,
    this.ability,
    this.result,
    this.keepsTurn = false,
    this.gameOver = false,
    this.winner,
    this.patrolMoves = const [],
  });
}

class GameEngine {
  final int boardSize;
  final GameMode mode;
  final List<ShipTemplate> fleetTemplates;
  final int maxMana;
  final int manaPerRound;
  GamePhase phase;

  late final Board playerBoard;
  late final Board opponentBoard;

  late final MapTheme theme;
  late final List<GridCoord> obstacles;

  String currentTurn = 'player';
  final List<dynamic> turnHistory = [];
  int roundCount = 1;
  final Set<String> playersMovedThisRound = {};

  late final Map<String, int> mana;
  final Map<String, int> hitStreak = {'player': 0, 'opponent': 0};
  final Map<String, bool> overchargeReady = {'player': false, 'opponent': false};

  String? winner;
  bool isOver = false;

  GameEngine({
    this.boardSize = defaultBoardSize,
    String? themeId,
    this.fleetTemplates = defaultFleet,
    int startingMana = GameRules.startingMana,
    this.maxMana = GameRules.maxMana,
    this.manaPerRound = GameRules.manaPerRound,
    this.phase = GamePhase.battle,
    this.mode = GameMode.vsBot,
  }) {
    playerBoard = Board(boardSize);
    opponentBoard = Board(boardSize);

    if (themeId != null && themeId.isNotEmpty) {
      final terrain = TerrainGenerator.generateTerrain(
        boardSize: boardSize,
        themeId: themeId,
        fleetTemplates: fleetTemplates,
      );
      theme = terrain.theme;
      obstacles = terrain.obstacles;
      playerBoard.setObstacles(terrain.obstacles);
      opponentBoard.setObstacles(terrain.obstacles);
    } else {
      theme = MapThemes.ocean;
      obstacles = const [];
    }

    mana = {
      'player': startingMana,
      'opponent': startingMana,
    };
  }

  void setupBoards({
    bool autoPlacePlayer = false,
    bool? autoPlaceOpponent,
  }) {
    final effectiveAutoOpponent =
        autoPlaceOpponent ?? (mode != GameMode.localPvp);
    if (autoPlacePlayer) {
      playerBoard.randomizeFleet(fleetTemplates);
      phase = GamePhase.battle;
    } else {
      phase = GamePhase.setup;
    }
    if (effectiveAutoOpponent) {
      opponentBoard.randomizeFleet(fleetTemplates);
    }
  }

  /// Starts the battle phase once players have placed all fleet ships.
  StartBattleResult startBattle({bool bypassValidation = false}) {
    if (!bypassValidation) {
      if (playerBoard.ships.length != fleetTemplates.length) {
        return StartBattleResult(
          valid: false,
          error:
              '1. Oyuncu tüm gemileri yerleştirmelidir (${playerBoard.ships.length}/${fleetTemplates.length})',
        );
      }
      if (mode == GameMode.localPvp &&
          opponentBoard.ships.length != fleetTemplates.length) {
        return StartBattleResult(
          valid: false,
          error:
              '2. Oyuncu tüm gemileri yerleştirmelidir (${opponentBoard.ships.length}/${fleetTemplates.length})',
        );
      }
    }

    if (opponentBoard.ships.isEmpty && mode != GameMode.localPvp) {
      opponentBoard.randomizeFleet(fleetTemplates);
    }

    phase = GamePhase.battle;
    return const StartBattleResult(valid: true);
  }

  Board getCurrentPlayerBoard() {
    return currentTurn == 'player' ? playerBoard : opponentBoard;
  }

  Board getCurrentTargetBoard() {
    return currentTurn == 'player' ? opponentBoard : playerBoard;
  }

  String getOpponentRole() {
    return currentTurn == 'player' ? 'opponent' : 'player';
  }

  /// Completes a turn, checks for round transitions, and regenerates mana (Rule 03).
  List<PatrolMoveEvent> endTurn() {
    playersMovedThisRound.add(currentTurn);

    if (playersMovedThisRound.contains('player') &&
        playersMovedThisRound.contains('opponent')) {
      mana['player'] = min(maxMana, (mana['player'] ?? 0) + manaPerRound);
      mana['opponent'] = min(maxMana, (mana['opponent'] ?? 0) + manaPerRound);
      roundCount++;
      playersMovedThisRound.clear();
    }

    currentTurn = getOpponentRole();
    final nextPlayerBoard = getCurrentPlayerBoard();
    return nextPlayerBoard.movePatrolShips();
  }

  /// Normal attack on (r, c).
  /// Rules 02 & 04:
  /// - If hit: player keeps turn (streak).
  /// - If miss: turn passes to opponent.
  /// Plus Overcharge blast, Ayna Gövde reflection, and EMP Shield absorption.
  BoardActionResult attack(int r, int c) {
    if (isOver) {
      return const BoardActionResult(
        valid: false,
        error: 'Game is already over',
      );
    }

    if (phase != GamePhase.battle) {
      return const BoardActionResult(
        valid: false,
        error: 'Oyun henüz başlamadı (Konuşlandırma aşaması)',
      );
    }

    final currentActor = currentTurn;
    final targetBoard = getCurrentTargetBoard();

    // Overcharge Check: If primed, fire 5-cell '+' pattern blast!
    if (overchargeReady[currentActor] == true) {
      overchargeReady[currentActor] = false;
      hitStreak[currentActor] = 0;

      final overchargeResult = targetBoard.receiveOvercharge(r, c);
      if (!overchargeResult.valid) {
        return overchargeResult;
      }

      if (overchargeResult.shieldTriggered) {
        mana[currentActor] = max(0, (mana[currentActor] ?? 0) - 2);
        final defender = getOpponentRole();
        mana[defender] = min(maxMana, (mana[defender] ?? 0) + 2);
      }

      if (targetBoard.allShipsSunk()) {
        isOver = true;
        phase = GamePhase.gameOver;
        winner = currentActor;
        return overchargeResult.copyWith(
          gameOver: true,
          winner: winner,
        );
      }

      if (overchargeResult.hit) {
        return overchargeResult.copyWith(keepsTurn: true);
      } else {
        final patrolMoves = endTurn();
        return overchargeResult.copyWith(
          keepsTurn: false,
          patrolMoves: patrolMoves,
        );
      }
    }

    final result = targetBoard.receiveAttack(r, c);

    if (!result.valid) {
      return result;
    }

    // Shield intercepted attack: absorbs damage, steals 2 mana from attacker, breaks streak
    if (result.shielded) {
      mana[currentActor] = max(0, (mana[currentActor] ?? 0) - 2);
      final defender = getOpponentRole();
      mana[defender] = min(maxMana, (mana[defender] ?? 0) + 2);
      hitStreak[currentActor] = 0;
      overchargeReady[currentActor] = false;

      final patrolMoves = endTurn();
      return result.copyWith(
        stolenMana: 2,
        keepsTurn: false,
        patrolMoves: patrolMoves,
      );
    }

    // Ayna Gövde (Mirror Hull) check: reflects strike to attacker's identical coordinate
    MirrorCounterResult? mirrorCounter;
    if (result.hit &&
        result.ship != null &&
        result.ship!.trait == ShipTrait.mirror) {
      final attackerBoard = getCurrentPlayerBoard();
      if (!attackerBoard.isObstacle(r, c) &&
          !attackerBoard.shots.containsKey('$r,$c')) {
        final counterResult = attackerBoard.receiveAttack(r, c);
        if (counterResult.valid) {
          mirrorCounter = MirrorCounterResult(
            triggered: true,
            coord: GridCoord(r, c),
            hit: counterResult.hit,
            sunk: counterResult.sunk,
            ship: counterResult.ship,
          );
          if (attackerBoard.allShipsSunk()) {
            isOver = true;
            phase = GamePhase.gameOver;
            winner = getOpponentRole();
            return result.copyWith(
              mirrorCounter: mirrorCounter,
              gameOver: true,
              winner: winner,
            );
          }
        }
      }
    }

    // Check game over on target board
    if (targetBoard.allShipsSunk()) {
      isOver = true;
      phase = GamePhase.gameOver;
      winner = currentActor;
      return result.copyWith(
        mirrorCounter: mirrorCounter,
        gameOver: true,
        winner: winner,
      );
    }

    if (result.hit) {
      hitStreak[currentActor] = (hitStreak[currentActor] ?? 0) + 1;
      var overchargeArmed = false;
      if ((hitStreak[currentActor] ?? 0) >= 3) {
        overchargeReady[currentActor] = true;
        overchargeArmed = true;
      }
      // Rule 04: Keep turn on hit
      return result.copyWith(
        mirrorCounter: mirrorCounter,
        overchargeArmed: overchargeArmed,
        keepsTurn: true,
      );
    } else {
      hitStreak[currentActor] = 0;
      overchargeReady[currentActor] = false;
      // Rule 02: Pass turn on miss
      final patrolMoves = endTurn();
      return result.copyWith(
        mirrorCounter: mirrorCounter,
        keepsTurn: false,
        patrolMoves: patrolMoves,
      );
    }
  }

  /// Use a special ability.
  /// Rule 01: Once used, player cannot perform another attack or ability; turn finishes immediately!
  AbilityUseResult useAbility(String abilityId, int r, int c) {
    if (isOver) {
      return const AbilityUseResult(
        valid: false,
        error: 'Game is already over',
      );
    }

    if (phase != GamePhase.battle) {
      return const AbilityUseResult(
        valid: false,
        error: 'Oyun henüz başlamadı (Konuşlandırma aşaması)',
      );
    }

    final ability = Abilities.byId(abilityId);
    if (ability == null) {
      return AbilityUseResult(
        valid: false,
        error: 'Unknown ability: $abilityId',
      );
    }

    final currentMana = mana[currentTurn] ?? 0;
    if (currentMana < ability.manaCost) {
      return AbilityUseResult(
        valid: false,
        error:
            'Insufficient mana: requires ${ability.manaCost}, have $currentMana',
      );
    }

    final currentActor = currentTurn;
    final targetBoard = getCurrentTargetBoard();
    final ownBoard = getCurrentPlayerBoard();
    late final BoardActionResult abilityResult;

    if (ability.id == Abilities.bomb.id) {
      abilityResult = targetBoard.receiveBomb(r, c);
      if (abilityResult.shieldTriggered) {
        mana[currentActor] = max(0, (mana[currentActor] ?? 0) - 2);
        final defender = getOpponentRole();
        mana[defender] = min(maxMana, (mana[defender] ?? 0) + 2);
      }
    } else if (ability.id == Abilities.radar.id) {
      abilityResult = targetBoard.receiveRadar(r, c);
    } else if (ability.id == Abilities.nuke.id) {
      abilityResult = targetBoard.receiveNuke(r, c);
      if (abilityResult.shielded) {
        mana[currentActor] = max(0, (mana[currentActor] ?? 0) - 2);
        final defender = getOpponentRole();
        mana[defender] = min(maxMana, (mana[defender] ?? 0) + 2);
      }
    } else if (ability.id == Abilities.recon.id) {
      abilityResult = targetBoard.receiveRecon(r, c);
    } else if (ability.id == Abilities.shield.id) {
      abilityResult = ownBoard.setShield(r, c);
    } else if (ability.id == Abilities.maneuver.id) {
      abilityResult = ownBoard.relocateShip(r, c);
    } else {
      return AbilityUseResult(
        valid: false,
        error: 'Unknown ability: $abilityId',
      );
    }

    if (!abilityResult.valid) {
      return AbilityUseResult(
        valid: false,
        error: abilityResult.error,
        result: abilityResult,
      );
    }

    // Deduct mana
    mana[currentActor] = (mana[currentActor] ?? 0) - ability.manaCost;

    // Reset hit streak upon tactical ability use
    hitStreak[currentActor] = 0;
    overchargeReady[currentActor] = false;

    // Check game over
    if (targetBoard.allShipsSunk()) {
      isOver = true;
      phase = GamePhase.gameOver;
      winner = currentActor;
      return AbilityUseResult(
        valid: true,
        ability: ability,
        result: abilityResult,
        gameOver: true,
        winner: winner,
      );
    }

    // Rule 01: Turn ends immediately upon ability use
    final patrolMoves = endTurn();

    return AbilityUseResult(
      valid: true,
      ability: ability,
      result: abilityResult,
      keepsTurn: false,
      patrolMoves: patrolMoves,
    );
  }
}
