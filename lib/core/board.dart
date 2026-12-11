import 'dart:math';

import 'constants.dart';
import 'ship.dart';

class CollateralHit {
  final int r;
  final int c;
  final Ship ship;

  const CollateralHit({
    required this.r,
    required this.c,
    required this.ship,
  });
}

class ChainDetonationResult {
  final bool triggered;
  final List<CollateralHit> collateralHits;

  const ChainDetonationResult({
    this.triggered = false,
    this.collateralHits = const [],
  });
}

class AffectedCell {
  final int r;
  final int c;
  final CellStatus status;
  final Ship? ship;

  const AffectedCell({
    required this.r,
    required this.c,
    required this.status,
    this.ship,
  });
}

class PatrolMoveEvent {
  final Ship ship;
  final List<GridCoord> fromCoordinates;
  final List<GridCoord> toCoordinates;
  final bool reversed;

  const PatrolMoveEvent({
    required this.ship,
    required this.fromCoordinates,
    required this.toCoordinates,
    required this.reversed,
  });
}

class MirrorCounterResult {
  final bool triggered;
  final GridCoord coord;
  final bool hit;
  final bool sunk;
  final Ship? ship;

  const MirrorCounterResult({
    required this.triggered,
    required this.coord,
    required this.hit,
    required this.sunk,
    this.ship,
  });
}

class BoardActionResult {
  final bool valid;
  final String? error;
  final bool hit;
  final bool sunk;
  final bool phantomSunk;
  final bool armorHit;
  final bool shielded;
  final bool overcharge;
  final bool overchargeArmed;
  final bool keepsTurn;
  final bool gameOver;
  final String? winner;
  final int stolenMana;
  final Ship? ship;
  final GridCoord? coord;
  final ChainDetonationResult chainDetonation;
  final MirrorCounterResult? mirrorCounter;
  final List<PatrolMoveEvent> patrolMoves;

  // Ability-specific fields
  final List<AffectedCell> affectedCells;
  final int hitsCount;
  final List<Ship> sunkShips;
  final bool shieldTriggered;
  final bool detected;
  final int detectedCount;
  final List<GridCoord> detectedCells;
  final GridCoord? center;
  final List<GridCoord> scannedCells;
  final List<GridCoord> shieldedCells;
  final bool moved;
  final List<GridCoord> fromCoords;
  final List<GridCoord> toCoords;
  final int? direction;

  const BoardActionResult({
    required this.valid,
    this.error,
    this.hit = false,
    this.sunk = false,
    this.phantomSunk = false,
    this.armorHit = false,
    this.shielded = false,
    this.overcharge = false,
    this.overchargeArmed = false,
    this.keepsTurn = false,
    this.gameOver = false,
    this.winner,
    this.stolenMana = 0,
    this.ship,
    this.coord,
    this.chainDetonation = const ChainDetonationResult(),
    this.mirrorCounter,
    this.patrolMoves = const [],
    this.affectedCells = const [],
    this.hitsCount = 0,
    this.sunkShips = const [],
    this.shieldTriggered = false,
    this.detected = false,
    this.detectedCount = 0,
    this.detectedCells = const [],
    this.center,
    this.scannedCells = const [],
    this.shieldedCells = const [],
    this.moved = false,
    this.fromCoords = const [],
    this.toCoords = const [],
    this.direction,
  });

  BoardActionResult copyWith({
    bool? valid,
    String? error,
    bool? hit,
    bool? sunk,
    bool? phantomSunk,
    bool? armorHit,
    bool? shielded,
    bool? overcharge,
    bool? overchargeArmed,
    bool? keepsTurn,
    bool? gameOver,
    String? winner,
    int? stolenMana,
    Ship? ship,
    GridCoord? coord,
    ChainDetonationResult? chainDetonation,
    MirrorCounterResult? mirrorCounter,
    List<PatrolMoveEvent>? patrolMoves,
    List<AffectedCell>? affectedCells,
    int? hitsCount,
    List<Ship>? sunkShips,
    bool? shieldTriggered,
    bool? detected,
    int? detectedCount,
    List<GridCoord>? detectedCells,
    GridCoord? center,
    List<GridCoord>? scannedCells,
    List<GridCoord>? shieldedCells,
    bool? moved,
    List<GridCoord>? fromCoords,
    List<GridCoord>? toCoords,
    int? direction,
  }) {
    return BoardActionResult(
      valid: valid ?? this.valid,
      error: error ?? this.error,
      hit: hit ?? this.hit,
      sunk: sunk ?? this.sunk,
      phantomSunk: phantomSunk ?? this.phantomSunk,
      armorHit: armorHit ?? this.armorHit,
      shielded: shielded ?? this.shielded,
      overcharge: overcharge ?? this.overcharge,
      overchargeArmed: overchargeArmed ?? this.overchargeArmed,
      keepsTurn: keepsTurn ?? this.keepsTurn,
      gameOver: gameOver ?? this.gameOver,
      winner: winner ?? this.winner,
      stolenMana: stolenMana ?? this.stolenMana,
      ship: ship ?? this.ship,
      coord: coord ?? this.coord,
      chainDetonation: chainDetonation ?? this.chainDetonation,
      mirrorCounter: mirrorCounter ?? this.mirrorCounter,
      patrolMoves: patrolMoves ?? this.patrolMoves,
      affectedCells: affectedCells ?? this.affectedCells,
      hitsCount: hitsCount ?? this.hitsCount,
      sunkShips: sunkShips ?? this.sunkShips,
      shieldTriggered: shieldTriggered ?? this.shieldTriggered,
      detected: detected ?? this.detected,
      detectedCount: detectedCount ?? this.detectedCount,
      detectedCells: detectedCells ?? this.detectedCells,
      center: center ?? this.center,
      scannedCells: scannedCells ?? this.scannedCells,
      shieldedCells: shieldedCells ?? this.shieldedCells,
      moved: moved ?? this.moved,
      fromCoords: fromCoords ?? this.fromCoords,
      toCoords: toCoords ?? this.toCoords,
      direction: direction ?? this.direction,
    );
  }
}

class Board {
  final int size;
  List<Ship> ships = [];
  final Map<String, CellStatus> shots = {};
  final Map<String, CellStatus> radarScans = {};
  final Set<String> obstacles = {};
  final Set<String> shield = {};
  final Random _random;

  Board([this.size = defaultBoardSize, Random? random])
      : _random = random ?? Random();

  void setObstacles(Iterable<dynamic>? coords) {
    obstacles.clear();
    if (coords == null) return;
    for (final c in coords) {
      if (c is String) {
        obstacles.add(c);
      } else if (c is GridCoord) {
        obstacles.add(c.key);
      }
    }
  }

  bool isObstacle(int r, int c) {
    return obstacles.contains('$r,$c');
  }

  bool isWithinBounds(int r, int c) {
    return r >= 0 && r < size && c >= 0 && c < size;
  }

  Ship? getShipAt(int r, int c) {
    for (final ship in ships) {
      if (ship.occupies(r, c)) return ship;
    }
    return null;
  }

  /// Rule 00: Check if placement is valid (in-bounds, not on obstacle, and no overlap).
  /// Also enforces Rule A: Dedicated Patrol Lane.
  bool isValidPlacement(
    List<GridCoord> coordinates, {
    String? ignoreShipId,
    Object? shipContext,
  }) {
    if (coordinates.isEmpty) return false;

    // 1. Basic coordinate bounds & overlap checks
    for (final coord in coordinates) {
      if (!isWithinBounds(coord.r, coord.c)) {
        return false;
      }
      if (isObstacle(coord.r, coord.c)) {
        return false;
      }
      final existing = getShipAt(coord.r, coord.c);
      if (existing != null && existing.id != ignoreShipId) {
        return false;
      }
    }

    // 2. Rule A: Dedicated Patrol Lane check
    bool isContextPatrol = false;
    if (shipContext is Ship) {
      isContextPatrol =
          shipContext.trait == ShipTrait.patrol || shipContext.id == 'patrol';
    } else if (shipContext is ShipTemplate) {
      isContextPatrol =
          shipContext.trait == ShipTrait.patrol || shipContext.id == 'patrol';
    }

    final isPlacingPatrol = isContextPatrol || ignoreShipId == 'patrol';
    final isVertical =
        coordinates.length >= 2 ? (coordinates[0].c == coordinates[1].c) : false;

    if (isPlacingPatrol) {
      if (isVertical) {
        final laneCol = coordinates[0].c;
        for (final s in ships) {
          if (s.id == ignoreShipId) continue;
          if (s.coordinates.any((coord) => coord.c == laneCol)) {
            return false;
          }
        }
      } else {
        final laneRow = coordinates[0].r;
        for (final s in ships) {
          if (s.id == ignoreShipId) continue;
          if (s.coordinates.any((coord) => coord.r == laneRow)) {
            return false;
          }
        }
      }
    } else {
      // Placing a non-patrol ship: ensure none of its coordinates intersect an existing patrol lane
      for (final s in ships) {
        if (s.id == ignoreShipId) continue;
        if (s.trait == ShipTrait.patrol || s.id == 'patrol') {
          if (s.isVertical) {
            final laneCol = s.coordinates[0].c;
            if (coordinates.any((coord) => coord.c == laneCol)) {
              return false;
            }
          } else {
            final laneRow = s.coordinates[0].r;
            if (coordinates.any((coord) => coord.r == laneRow)) {
              return false;
            }
          }
        }
      }
    }

    return true;
  }

  bool placeShip(Ship ship) {
    if (!isValidPlacement(
      ship.coordinates,
      ignoreShipId: ship.id,
      shipContext: ship,
    )) {
      throw StateError('Invalid ship placement for ship ${ship.id} (${ship.name})');
    }
    removeShip(ship.id);
    ships.add(ship);
    return true;
  }

  Ship? removeShip(String shipId) {
    final index = ships.indexWhere((s) => s.id == shipId);
    if (index != -1) {
      return ships.removeAt(index);
    }
    return null;
  }

  void clearShips() {
    ships = [];
    shots.clear();
    radarScans.clear();
    shield.clear();
  }

  BoardActionResult setShield(int startR, int startC) {
    shield.clear();
    final shieldedCells = <GridCoord>[];
    for (var dr = 0; dr <= 1; dr++) {
      for (var dc = 0; dc <= 1; dc++) {
        final r = startR + dr;
        final c = startC + dc;
        if (isWithinBounds(r, c)) {
          shield.add('$r,$c');
          shieldedCells.add(GridCoord(r, c));
        }
      }
    }
    return BoardActionResult(valid: true, shieldedCells: shieldedCells);
  }

  bool isShielded(int r, int c) {
    return shield.contains('$r,$c');
  }

  void clearShield() {
    shield.clear();
  }

  bool triggerShield(int r, int c) {
    if (isShielded(r, c)) {
      shield.clear();
      return true;
    }
    return false;
  }

  /// Standard single cell attack.
  BoardActionResult receiveAttack(int r, int c) {
    if (!isWithinBounds(r, c)) {
      return const BoardActionResult(valid: false, error: 'Out of bounds');
    }

    if (isObstacle(r, c)) {
      return const BoardActionResult(
        valid: false,
        error: 'Kayalık veya ada bölgesine atış yapılamaz!',
      );
    }

    final key = '$r,$c';
    if (shots.containsKey(key)) {
      if (shots[key] != CellStatus.armorCracked) {
        return const BoardActionResult(
          valid: false,
          error: 'Already attacked this coordinate',
        );
      }
    }

    if (isShielded(r, c)) {
      triggerShield(r, c);
      shots[key] = CellStatus.miss;
      return BoardActionResult(
        valid: true,
        hit: false,
        sunk: false,
        armorHit: false,
        shielded: true,
        coord: GridCoord(r, c),
      );
    }

    final ship = getShipAt(r, c);
    if (ship != null) {
      // Zırhlı Son Direniş: if armored trait, <= 3 ships alive, and armor intact on (r, c)
      if (ship.trait == ShipTrait.armored &&
          isLastStandActive() &&
          ship.hasArmor(r, c)) {
        ship.hitArmor(r, c);
        shots[key] = CellStatus.armorCracked;
        return BoardActionResult(
          valid: true,
          hit: true,
          armorHit: true,
          sunk: false,
          ship: ship,
          coord: GridCoord(r, c),
        );
      }

      ship.hit(r, c);
      if (ship.isSunk()) {
        // Hayalet Kamuflaj: Stealth ship conceals sunk status from attacker
        if (ship.trait == ShipTrait.stealth) {
          shots[key] = CellStatus.hit;
          return BoardActionResult(
            valid: true,
            hit: true,
            armorHit: false,
            sunk: false,
            phantomSunk: true,
            ship: ship,
            coord: GridCoord(r, c),
          );
        }

        // Mark all ship segments as SUNK
        for (final coord in ship.coordinates) {
          shots[coord.key] = CellStatus.sunk;
        }

        // Zincirleme İnfilak: Explosive ship splash damage
        var chainDetonation = const ChainDetonationResult(triggered: false);
        if (ship.trait == ShipTrait.explosive) {
          final collateralHits = <CollateralHit>[];
          final neighborCoords = <String>{};
          for (final coord in ship.coordinates) {
            for (var dr = -1; dr <= 1; dr++) {
              for (var dc = -1; dc <= 1; dc++) {
                if (dr == 0 && dc == 0) continue;
                final nr = coord.r + dr;
                final nc = coord.c + dc;
                if (isWithinBounds(nr, nc) && !ship.occupies(nr, nc)) {
                  neighborCoords.add('$nr,$nc');
                }
              }
            }
          }

          for (final nKey in neighborCoords) {
            final nCoord = GridCoord.fromKey(nKey);
            final nr = nCoord.r;
            final nc = nCoord.c;
            if (isObstacle(nr, nc)) continue;
            final otherShip = getShipAt(nr, nc);
            if (otherShip != null && otherShip.id != ship.id) {
              if (!otherShip.hits.contains(nKey)) {
                otherShip.hit(nr, nc);
                if (otherShip.isSunk()) {
                  for (final oc in otherShip.coordinates) {
                    shots[oc.key] = CellStatus.sunk;
                  }
                } else {
                  shots[nKey] = CellStatus.hit;
                }
                collateralHits.add(CollateralHit(r: nr, c: nc, ship: otherShip));
              }
            }
          }
          chainDetonation = ChainDetonationResult(
            triggered: true,
            collateralHits: collateralHits,
          );
        }

        return BoardActionResult(
          valid: true,
          hit: true,
          armorHit: false,
          sunk: true,
          ship: ship,
          coord: GridCoord(r, c),
          chainDetonation: chainDetonation,
        );
      }

      shots[key] = CellStatus.hit;
      return BoardActionResult(
        valid: true,
        hit: true,
        armorHit: false,
        sunk: false,
        ship: ship,
        coord: GridCoord(r, c),
      );
    }

    shots[key] = CellStatus.miss;
    return BoardActionResult(
      valid: true,
      hit: false,
      sunk: false,
      armorHit: false,
      coord: GridCoord(r, c),
    );
  }

  /// Bomba Ability: 3x3 area damage.
  BoardActionResult receiveBomb(int centerR, int centerC) {
    if (!isWithinBounds(centerR, centerC)) {
      return const BoardActionResult(valid: false, error: 'Center out of bounds');
    }

    final affectedCells = <AffectedCell>[];
    final sunkShips = <Ship>{};
    var hitsCount = 0;
    var shieldTriggered = false;

    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final r = centerR + dr;
        final c = centerC + dc;
        if (!isWithinBounds(r, c)) continue;
        if (isObstacle(r, c)) continue; // Natural barrier absorbs blast

        final key = '$r,$c';
        final currentShot = shots[key];
        if (currentShot == CellStatus.hit || currentShot == CellStatus.sunk) {
          continue; // Already processed
        }

        if (isShielded(r, c)) {
          triggerShield(r, c);
          shieldTriggered = true;
          shots[key] = CellStatus.miss;
          affectedCells.add(AffectedCell(r: r, c: c, status: CellStatus.miss));
          continue;
        }

        final ship = getShipAt(r, c);
        if (ship != null) {
          if (ship.trait == ShipTrait.submersible) {
            continue; // Submarine dives safely under surface bomb blast
          }
          ship.hit(r, c);
          hitsCount++;
          if (ship.isSunk()) {
            sunkShips.add(ship);
            for (final coord in ship.coordinates) {
              shots[coord.key] = CellStatus.sunk;
            }
          } else {
            shots[key] = CellStatus.hit;
          }
          affectedCells.add(
            AffectedCell(
              r: r,
              c: c,
              status: ship.isSunk() ? CellStatus.sunk : CellStatus.hit,
              ship: ship,
            ),
          );
        } else {
          shots[key] = CellStatus.miss;
          affectedCells.add(AffectedCell(r: r, c: c, status: CellStatus.miss));
        }
      }
    }

    return BoardActionResult(
      valid: true,
      affectedCells: affectedCells,
      hitsCount: hitsCount,
      sunkShips: sunkShips.toList(),
      shieldTriggered: shieldTriggered,
    );
  }

  /// Radar Ability: 3x3 scan for ship presence without dealing damage.
  BoardActionResult receiveRadar(int centerR, int centerC) {
    if (!isWithinBounds(centerR, centerC)) {
      return const BoardActionResult(valid: false, error: 'Center out of bounds');
    }

    final scannedCells = <GridCoord>[];
    final detectedCells = <GridCoord>[];

    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final r = centerR + dr;
        final c = centerC + dc;
        if (!isWithinBounds(r, c)) continue;

        final coord = GridCoord(r, c);
        scannedCells.add(coord);
        final ship = getShipAt(r, c);

        if (ship != null && !ship.isSunk()) {
          detectedCells.add(coord);
          radarScans[coord.key] = CellStatus.radarDetected;
        } else {
          if (radarScans[coord.key] != CellStatus.radarDetected) {
            radarScans[coord.key] = CellStatus.radarEmpty;
          }
        }
      }
    }

    return BoardActionResult(
      valid: true,
      detected: detectedCells.isNotEmpty,
      detectedCount: detectedCells.length,
      detectedCells: detectedCells,
      center: GridCoord(centerR, centerC),
      scannedCells: scannedCells,
    );
  }

  /// Enkaz Keşfi (Wreckage Recon): 5x5 scan centered exclusively on a sunken ship coordinate.
  BoardActionResult receiveRecon(int centerR, int centerC) {
    if (!isWithinBounds(centerR, centerC)) {
      return const BoardActionResult(valid: false, error: 'Center out of bounds');
    }

    final targetKey = '$centerR,$centerC';
    final targetShot = shots[targetKey];
    final shipAtTarget = getShipAt(centerR, centerC);
    final isWreckage = targetShot == CellStatus.sunk ||
        (shipAtTarget != null && shipAtTarget.isSunk());

    if (!isWreckage) {
      return const BoardActionResult(
        valid: false,
        error:
            'Enkaz Keşfi yalnızca batırılmış bir gemi enkazı üzerinde kullanılabilir!',
      );
    }

    final scannedCells = <GridCoord>[];
    final detectedCells = <GridCoord>[];

    for (var dr = -2; dr <= 2; dr++) {
      for (var dc = -2; dc <= 2; dc++) {
        final r = centerR + dr;
        final c = centerC + dc;
        if (!isWithinBounds(r, c)) continue;

        final coord = GridCoord(r, c);
        scannedCells.add(coord);
        final ship = getShipAt(r, c);

        if (ship != null && !ship.isSunk()) {
          detectedCells.add(coord);
          radarScans[coord.key] = CellStatus.radarDetected;
        } else {
          if (radarScans[coord.key] != CellStatus.radarDetected) {
            radarScans[coord.key] = CellStatus.radarEmpty;
          }
        }
      }
    }

    return BoardActionResult(
      valid: true,
      detected: detectedCells.isNotEmpty,
      detectedCount: detectedCells.length,
      detectedCells: detectedCells,
      center: GridCoord(centerR, centerC),
      scannedCells: scannedCells,
    );
  }

  /// Overcharge Delici Vuruş: 5-cell '+' pattern centered on (centerR, centerC).
  BoardActionResult receiveOvercharge(int centerR, int centerC) {
    if (!isWithinBounds(centerR, centerC)) {
      return const BoardActionResult(valid: false, error: 'Center out of bounds');
    }

    final targetCoords = <GridCoord>[
      GridCoord(centerR, centerC),
      GridCoord(centerR - 1, centerC),
      GridCoord(centerR + 1, centerC),
      GridCoord(centerR, centerC - 1),
      GridCoord(centerR, centerC + 1),
    ];

    final affectedCells = <AffectedCell>[];
    final sunkShips = <Ship>{};
    var hitsCount = 0;
    var shieldTriggered = false;

    for (final coord in targetCoords) {
      final r = coord.r;
      final c = coord.c;
      if (!isWithinBounds(r, c)) continue;
      if (isObstacle(r, c)) continue;

      final key = coord.key;
      final currentShot = shots[key];
      if (currentShot == CellStatus.hit || currentShot == CellStatus.sunk) {
        continue;
      }

      if (isShielded(r, c)) {
        triggerShield(r, c);
        shieldTriggered = true;
        shots[key] = CellStatus.miss;
        affectedCells.add(AffectedCell(r: r, c: c, status: CellStatus.miss));
        continue;
      }

      final ship = getShipAt(r, c);
      if (ship != null) {
        ship.hit(r, c);
        hitsCount++;
        if (ship.isSunk()) {
          sunkShips.add(ship);
          for (final sc in ship.coordinates) {
            shots[sc.key] = CellStatus.sunk;
          }
        } else {
          shots[key] = CellStatus.hit;
        }
        affectedCells.add(
          AffectedCell(
            r: r,
            c: c,
            status: ship.isSunk() ? CellStatus.sunk : CellStatus.hit,
            ship: ship,
          ),
        );
      } else {
        shots[key] = CellStatus.miss;
        affectedCells.add(AffectedCell(r: r, c: c, status: CellStatus.miss));
      }
    }

    return BoardActionResult(
      valid: true,
      hit: hitsCount > 0,
      hitsCount: hitsCount,
      sunkShips: sunkShips.toList(),
      affectedCells: affectedCells,
      shieldTriggered: shieldTriggered,
      overcharge: true,
      coord: GridCoord(centerR, centerC),
    );
  }

  /// Nükleer Ability: If it hits a ship piece, the entire ship sinks instantly!
  BoardActionResult receiveNuke(int r, int c) {
    if (!isWithinBounds(r, c)) {
      return const BoardActionResult(valid: false, error: 'Out of bounds');
    }

    if (isObstacle(r, c)) {
      return const BoardActionResult(
        valid: false,
        error: 'Kayalık veya ada bölgesine nükleer atılamaz!',
      );
    }

    final key = '$r,$c';
    if (shots.containsKey(key)) {
      return const BoardActionResult(
        valid: false,
        error:
            'Bu koordinata daha önce atış yapıldı! Başka bir koordinat seçin.',
      );
    }

    if (isShielded(r, c)) {
      triggerShield(r, c);
      shots[key] = CellStatus.miss;
      return BoardActionResult(
        valid: true,
        hit: false,
        sunk: false,
        shielded: true,
        coord: GridCoord(r, c),
      );
    }

    final ship = getShipAt(r, c);
    if (ship != null) {
      ship.hitAll();
      for (final coord in ship.coordinates) {
        shots[coord.key] = CellStatus.sunk;
      }
      return BoardActionResult(
        valid: true,
        hit: true,
        sunk: true,
        ship: ship,
        coord: GridCoord(r, c),
      );
    }

    shots[key] = CellStatus.miss;
    return BoardActionResult(
      valid: true,
      hit: false,
      sunk: false,
      coord: GridCoord(r, c),
    );
  }

  int getAliveShipCount() {
    return ships.where((ship) => !ship.isSunk()).length;
  }

  bool isLastStandActive() {
    return getAliveShipCount() <= 3;
  }

  bool allShipsSunk() {
    return ships.isNotEmpty && ships.every((ship) => ship.isSunk());
  }

  /// Moves all undamaged patrol ships along their dedicated lane by 1 cell.
  /// Rebounds (reverses direction) when reaching the board edge, an obstacle, or an attacked cell.
  List<PatrolMoveEvent> movePatrolShips() {
    final moveEvents = <PatrolMoveEvent>[];

    for (final ship in ships) {
      if (ship.trait != ShipTrait.patrol && ship.id != 'patrol') continue;
      if (ship.engineDamaged || ship.isSunk()) continue;

      final currentCoords = List<GridCoord>.from(ship.coordinates);
      final isVert = ship.isVertical;
      var dir = ship.direction == 0 ? 1 : ship.direction;

      List<GridCoord> tryMove(int d) {
        return currentCoords
            .map(
              (coord) => GridCoord(
                isVert ? coord.r + d : coord.r,
                isVert ? coord.c : coord.c + d,
              ),
            )
            .toList();
      }

      bool isMoveValid(List<GridCoord> coords) {
        for (final coord in coords) {
          if (!isWithinBounds(coord.r, coord.c)) return false;
          if (isObstacle(coord.r, coord.c)) return false;
          if (shots.containsKey(coord.key)) return false;
        }
        return true;
      }

      var nextCoords = tryMove(dir);
      var reversed = false;

      if (!isMoveValid(nextCoords)) {
        dir = -dir;
        nextCoords = tryMove(dir);
        reversed = true;
      }

      if (isMoveValid(nextCoords)) {
        ship.coordinates = nextCoords;
        ship.direction = dir;
        moveEvents.add(
          PatrolMoveEvent(
            ship: ship,
            fromCoordinates: currentCoords,
            toCoordinates: nextCoords,
            reversed: reversed,
          ),
        );
      } else {
        if (reversed) {
          ship.direction = -dir;
        }
      }
    }

    return moveEvents;
  }

  /// Taktiksel Manevra: Moves an undamaged living ship 1 cell along its longitudinal axis into free waters.
  BoardActionResult relocateShip(int r, int c) {
    if (!isWithinBounds(r, c)) {
      return const BoardActionResult(
        valid: false,
        error: 'Seçilen koordinat harita sınırları dışında!',
      );
    }

    final ship = getShipAt(r, c);
    if (ship == null) {
      return const BoardActionResult(
        valid: false,
        error: 'Bu koordinatta manevra yapacak bir gemi bulunamadı!',
      );
    }

    if (ship.isSunk() || ship.hits.isNotEmpty || ship.armorHits.isNotEmpty) {
      return const BoardActionResult(
        valid: false,
        error: 'Yalnızca hasar almamış gemiler taktiksel manevra yapabilir!',
      );
    }

    final isVert = ship.coordinates.length >= 2
        ? (ship.coordinates[0].c == ship.coordinates[1].c)
        : ship.isVertical;

    List<GridCoord> tryShift(int d) {
      return ship.coordinates
          .map(
            (coord) => GridCoord(
              isVert ? coord.r + d : coord.r,
              isVert ? coord.c : coord.c + d,
            ),
          )
          .toList();
    }

    bool canOccupy(List<GridCoord> coords) {
      if (!isValidPlacement(
        coords,
        ignoreShipId: ship.id,
        shipContext: ship,
      )) {
        return false;
      }
      for (final coord in coords) {
        if (shots.containsKey(coord.key)) {
          return false;
        }
      }
      return true;
    }

    var nextCoords = tryShift(1);
    var movedDir = 1;
    if (!canOccupy(nextCoords)) {
      nextCoords = tryShift(-1);
      movedDir = -1;
    }

    if (!canOccupy(nextCoords)) {
      return const BoardActionResult(
        valid: false,
        error:
            'Geminin rotasında hareket edebileceği boş ve emniyetli su alanı yok!',
      );
    }

    final fromCoords = List<GridCoord>.from(ship.coordinates);
    ship.coordinates = nextCoords;

    return BoardActionResult(
      valid: true,
      moved: true,
      ship: ship,
      fromCoords: fromCoords,
      toCoords: nextCoords,
      direction: movedDir,
    );
  }

  /// Generates a random fleet placement without overlaps, honoring dedicated patrol lanes.
  bool randomizeFleet(List<ShipTemplate> fleetTemplates, [int retryDepth = 0]) {
    if (retryDepth > 25) {
      throw StateError('Unable to randomize fleet on cramped board');
    }

    ships = [];
    shots.clear();
    radarScans.clear();

    final sortedTemplates = List<ShipTemplate>.from(fleetTemplates)
      ..sort((a, b) {
        final aIsPatrol = a.trait == ShipTrait.patrol || a.id == 'patrol';
        final bIsPatrol = b.trait == ShipTrait.patrol || b.id == 'patrol';
        if (aIsPatrol && !bIsPatrol) return -1;
        if (!aIsPatrol && bIsPatrol) return 1;
        return b.size.compareTo(a.size);
      });

    for (final template in sortedTemplates) {
      var placed = false;
      var attempts = 0;
      const maxAttempts = 1000;

      while (!placed && attempts < maxAttempts) {
        attempts++;
        final isVertical = _random.nextBool();
        final originR = _random.nextInt(size);
        final originC = _random.nextInt(size);

        final coords = Ship.generateCoordinates(
          originR,
          originC,
          template.size,
          shape: template.shape,
          isVertical: isVertical,
        );

        if (isValidPlacement(coords, shipContext: template)) {
          final ship = Ship(
            id: template.id,
            name: template.name,
            coordinates: coords,
            trait: template.trait,
            traitName: template.traitName,
            traitDesc: template.traitDesc,
            isVertical: isVertical,
          );
          placeShip(ship);
          placed = true;
        }
      }

      if (!placed) {
        return randomizeFleet(fleetTemplates, retryDepth + 1);
      }
    }

    return true;
  }
}
