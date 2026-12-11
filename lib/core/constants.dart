const int defaultBoardSize = 10;

class BoardSizeConfig {
  final int size;
  final String label;
  final String description;

  const BoardSizeConfig({
    required this.size,
    required this.label,
    required this.description,
  });
}

class BoardSizes {
  static const BoardSizeConfig small = BoardSizeConfig(
    size: 8,
    label: '8×8 Hızlı',
    description: 'Kompakt çatışma',
  );
  static const BoardSizeConfig standard = BoardSizeConfig(
    size: 10,
    label: '10×10 Standart',
    description: 'Klasik filo taktiği',
  );
  static const BoardSizeConfig large = BoardSizeConfig(
    size: 12,
    label: '12×12 Epik',
    description: 'Geniş deniz savaşı',
  );

  static const List<int> supported = [8, 10, 12];
}

enum CellStatus {
  empty('empty'),
  miss('miss'),
  hit('hit'),
  sunk('sunk'),
  radarDetected('radar_detected'),
  radarEmpty('radar_empty'),
  obstacle('obstacle'),
  armorCracked('armor_cracked');

  final String value;
  const CellStatus(this.value);
}

class MapTheme {
  final String id;
  final String name;
  final String icon;
  final List<double> densityRange;
  final String obstacleName;
  final String obstacleIcon;
  final String desc;
  final String modalShortTitle;
  final String modalShortDesc;

  const MapTheme({
    required this.id,
    required this.name,
    required this.icon,
    required this.densityRange,
    required this.obstacleName,
    required this.obstacleIcon,
    required this.desc,
    required this.modalShortTitle,
    required this.modalShortDesc,
  });
}

class MapThemes {
  static const MapTheme ocean = MapTheme(
    id: 'ocean',
    name: 'Açık Okyanus',
    icon: '🌊',
    densityRange: [0.0, 0.0],
    obstacleName: 'Sığlık',
    obstacleIcon: '🌊',
    desc: 'Geniş açık sular, engelsiz klasik deniz savaşı.',
    modalShortTitle: 'Açık Okyanus',
    modalShortDesc: '%0-%2 engel, ferah deniz',
  );

  static const MapTheme arctic = MapTheme(
    id: 'arctic',
    name: 'Kutup & Buzullar',
    icon: '🧊',
    densityRange: [0.06, 0.08],
    obstacleName: 'Buz Dağı',
    obstacleIcon: '🧊',
    desc: 'Dondurucu sular ve geçit vermeyen devasa buz kütleleri.',
    modalShortTitle: 'Kutup & Buzul',
    modalShortDesc: '%6-%8 devasa buz kütleleri',
  );

  static const MapTheme archipelago = MapTheme(
    id: 'archipelago',
    name: 'Takımada',
    icon: '🏝️',
    densityRange: [0.10, 0.12],
    obstacleName: 'Ada Parçası',
    obstacleIcon: '🏝️',
    desc: 'Tropik adacıklar, korunaklı koylar ve gizli sığınaklar.',
    modalShortTitle: 'Takımada',
    modalShortDesc: '%10-%12 tropik adacıklar',
  );

  static const MapTheme reef = MapTheme(
    id: 'reef',
    name: 'Fırtınalı Kayalıklar',
    icon: '🪨',
    densityRange: [0.14, 0.16],
    obstacleName: 'Sarp Kaya',
    obstacleIcon: '🪨',
    desc: 'Volkanik resifler, batık kayalıklar ve dar geçitler.',
    modalShortTitle: 'Kayalıklar',
    modalShortDesc: '%14-%16 volkanik resifler',
  );

  static const List<MapTheme> values = [ocean, arctic, archipelago, reef];
}

class ThemeSelection {
  static const String random = 'random';
}

enum GamePhase {
  setup('setup'),
  battle('battle'),
  gameOver('game_over');

  final String value;
  const GamePhase(this.value);
}

enum GameMode {
  vsBot('vs_bot'),
  localPvp('local_pvp');

  final String value;
  const GameMode(this.value);
}

class AbilityConfig {
  final String id;
  final String name;
  final String hudLabel;
  final String areaLabel;
  final String icon;
  final String shortcut;
  final int manaCost;
  final int radius;
  final String targetFleet;
  final String description;

  const AbilityConfig({
    required this.id,
    required this.name,
    required this.hudLabel,
    required this.areaLabel,
    required this.icon,
    required this.shortcut,
    required this.manaCost,
    required this.radius,
    this.targetFleet = 'enemy',
    required this.description,
  });
}

class Abilities {
  static const AbilityConfig bomb = AbilityConfig(
    id: 'bomb',
    name: 'Bomba',
    hudLabel: 'Bomba',
    areaLabel: '3×3 Alan',
    icon: '💣',
    shortcut: '1',
    manaCost: 4,
    radius: 1,
    description: '3x3 alanda bulunan tüm gemi parçalarını patlatır.',
  );

  static const AbilityConfig radar = AbilityConfig(
    id: 'radar',
    name: 'Radar',
    hudLabel: 'Radar',
    areaLabel: '3×3 Tara',
    icon: '📡',
    shortcut: '2',
    manaCost: 2,
    radius: 1,
    description:
        '3x3 alanda herhangi bir gemi parçası olup olmadığını tespit eder.',
  );

  static const AbilityConfig nuke = AbilityConfig(
    id: 'nuke',
    name: 'Nükleer',
    hudLabel: 'Nükleer',
    areaLabel: 'Tekte Batır',
    icon: '☢️',
    shortcut: '3',
    manaCost: 6,
    radius: 0,
    description:
        'Bir gemi parçasına denk gelirse o geminin tüm parçalarını anında batırır.',
  );

  static const AbilityConfig recon = AbilityConfig(
    id: 'recon',
    name: 'Enkaz Keşfi',
    hudLabel: 'Enkaz Keşfi',
    areaLabel: '5×5 Tara',
    icon: '🧭',
    shortcut: '4',
    manaCost: 3,
    radius: 2,
    description:
        'Yalnızca batmış bir gemi enkazında kullanılabilir. 5×5 alandaki tüm düşman gemilerini tespit eder.',
  );

  static const AbilityConfig shield = AbilityConfig(
    id: 'shield',
    name: 'Manyetik Kalkan',
    hudLabel: 'EMP Kalkan',
    areaLabel: '2×2 Savunma',
    icon: '🛡️',
    shortcut: '5',
    manaCost: 3,
    radius: 1,
    targetFleet: 'own',
    description:
        'Kendi donanmanda 2×2 alanı korur. Rakip buraya vurursa hasar engellenir ve 2 Manası çalınır!',
  );

  static const AbilityConfig maneuver = AbilityConfig(
    id: 'maneuver',
    name: 'Taktiksel Manevra',
    hudLabel: 'Manevra',
    areaLabel: 'Rotada Kay',
    icon: '🔄',
    shortcut: '6',
    manaCost: 4,
    radius: 0,
    targetFleet: 'own',
    description:
        'Kendi filondaki hasarsız bir gemini rotasında 1 kare kaydırarak düşman istihbaratını boşa çıkarır.',
  );

  static const List<AbilityConfig> values = [
    bomb,
    radar,
    nuke,
    recon,
    shield,
    maneuver,
  ];

  static AbilityConfig? byId(String? id) {
    if (id == null) return null;
    for (final ability in values) {
      if (ability.id == id) return ability;
    }
    return null;
  }
}

class GameRules {
  static const int startingMana = 6;
  static const int maxMana = 10;
  static const int manaPerRound = 2;
}

enum ShipTrait {
  standard('standard'),
  patrol('patrol'),
  mirror('mirror'),
  submersible('submersible'),
  armored('armored'),
  explosive('explosive'),
  stealth('stealth');

  final String value;
  const ShipTrait(this.value);
}

class ShipTemplate {
  final String id;
  final String name;
  final int size;
  final String shape;
  final ShipTrait trait;
  final String traitName;
  final String traitDesc;

  const ShipTemplate({
    required this.id,
    required this.name,
    required this.size,
    this.shape = 'linear',
    this.trait = ShipTrait.standard,
    this.traitName = '',
    this.traitDesc = '',
  });
}

const List<ShipTemplate> defaultFleet = [
  ShipTemplate(
    id: 'carrier',
    name: 'Uçak Gemisi',
    size: 5,
    shape: 'linear',
    trait: ShipTrait.armored,
    traitName: 'Son Direniş Zırhı',
    traitDesc:
        'Filoda 3 veya daha az canlı gemi kaldığında ağır zırhı devreye girer; her bloğu 2 vuruşa dayanır.',
  ),
  ShipTemplate(
    id: 'battleship',
    name: 'Kruvazör',
    size: 4,
    shape: 'linear',
    trait: ShipTrait.mirror,
    traitName: 'Ayna Gövde',
    traitDesc:
        'Vurulan parçası, rakip koordinatına anında misilleme ateşi açar.',
  ),
  ShipTemplate(
    id: 'destroyer',
    name: 'Muhrip',
    size: 3,
    shape: 'linear',
    trait: ShipTrait.stealth,
    traitName: 'Hayalet Kamuflaj',
    traitDesc:
        'Radar emici kaplamasıyla battığında düşmana bildirim vermez, enkazı gizli kalır.',
  ),
  ShipTemplate(
    id: 'submarine',
    name: 'Denizaltı',
    size: 3,
    shape: 'linear',
    trait: ShipTrait.submersible,
    traitName: 'Derin Dalış',
    traitDesc:
        'Suyun altında olduğu için 3×3 Bomba alan hasarından etkilenmez.',
  ),
  ShipTemplate(
    id: 'patrol',
    name: 'Devriye Botu',
    size: 2,
    shape: 'linear',
    trait: ShipTrait.patrol,
    traitName: 'Dinamik Devriye',
    traitDesc:
        'Her tur rotası boyunca 1 kare kayar. İlk darbede motoru kilitlenir.',
  ),
  ShipTemplate(
    id: 'gunship',
    name: 'L-Hücumbot',
    size: 4,
    shape: 'L',
    trait: ShipTrait.explosive,
    traitName: 'Zincirleme İnfilak',
    traitDesc:
        'Mühimmat deposu doludur. Batırıldığında infilak ederek etrafındaki komşu karelere şarapnel saçar.',
  ),
];
