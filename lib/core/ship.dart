import 'constants.dart';

class GridCoord {
  final int r;
  final int c;

  const GridCoord(this.r, this.c);

  String get key => '$r,$c';

  factory GridCoord.fromKey(String key) {
    final parts = key.split(',');
    return GridCoord(int.parse(parts[0]), int.parse(parts[1]));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridCoord &&
          runtimeType == other.runtimeType &&
          r == other.r &&
          c == other.c;

  @override
  int get hashCode => Object.hash(r, c);

  @override
  String toString() => '($r, $c)';
}

class Ship {
  final String id;
  final String name;
  List<GridCoord> coordinates;
  final ShipTrait trait;
  final String traitName;
  final String traitDesc;
  bool isVertical;
  int direction;
  bool engineDamaged;
  final Set<String> hits;
  final Set<String> armorHits;

  Ship({
    required this.id,
    required this.name,
    List<GridCoord>? coordinates,
    ShipTrait? trait,
    this.traitName = '',
    this.traitDesc = '',
    bool isVertical = false,
    this.direction = 1,
  })  : coordinates = List<GridCoord>.from(coordinates ?? const []),
        trait = trait ??
            (id == 'patrol' ? ShipTrait.patrol : ShipTrait.standard),
        isVertical = (coordinates != null && coordinates.length >= 2)
            ? (coordinates[0].c == coordinates[1].c)
            : isVertical,
        engineDamaged = false,
        hits = <String>{},
        armorHits = <String>{};

  bool hasArmor(int r, int c) {
    return trait == ShipTrait.armored && !armorHits.contains('$r,$c');
  }

  bool hitArmor(int r, int c) {
    if (occupies(r, c)) {
      armorHits.add('$r,$c');
      return true;
    }
    return false;
  }

  bool occupies(int r, int c) {
    return coordinates.any((coord) => coord.r == r && coord.c == c);
  }

  bool hit(int r, int c) {
    if (occupies(r, c)) {
      hits.add('$r,$c');
      if (trait == ShipTrait.patrol) {
        engineDamaged = true; // Rule B: Engine destroyed on first hit!
      }
      return true;
    }
    return false;
  }

  bool isSunk() {
    return coordinates.isNotEmpty && hits.length == coordinates.length;
  }

  void hitAll() {
    for (final coord in coordinates) {
      hits.add(coord.key);
    }
    if (trait == ShipTrait.patrol) {
      engineDamaged = true;
    }
  }

  /// Creates coordinates for a ship based on origin, size, shape, and orientation.
  static List<GridCoord> generateCoordinates(
    int originR,
    int originC,
    int size, {
    String shape = 'linear',
    bool isVertical = false,
  }) {
    final coords = <GridCoord>[];

    if (shape == 'linear') {
      for (var i = 0; i < size; i++) {
        coords.add(
          GridCoord(
            isVertical ? originR + i : originR,
            isVertical ? originC : originC + i,
          ),
        );
      }
    } else if (shape == 'L') {
      // 4-cell L shape (sketch: 3 long base, 1 wing)
      if (!isVertical) {
        coords.add(GridCoord(originR, originC));
        coords.add(GridCoord(originR, originC + 1));
        coords.add(GridCoord(originR, originC + 2));
        coords.add(GridCoord(originR + 1, originC));
      } else {
        coords.add(GridCoord(originR, originC));
        coords.add(GridCoord(originR + 1, originC));
        coords.add(GridCoord(originR + 2, originC));
        coords.add(GridCoord(originR, originC + 1));
      }
    }

    return coords;
  }
}
