import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../core/board.dart';
import '../core/constants.dart';
import '../core/game_engine.dart';
import '../core/ship.dart';
import '../data/match_history_repository.dart';
import '../data/match_record.dart';
import '../services/sound_manager.dart';

class ConfirmModalConfig {
  final String title;
  final String desc;
  final String cancelText;
  final String actionText;
  final VoidCallback onConfirm;

  const ConfirmModalConfig({
    required this.title,
    required this.desc,
    this.cancelText = 'Vazgeç',
    this.actionText = 'Onayla',
    required this.onConfirm,
  });
}

class HotseatCurtainConfig {
  final String title;
  final String desc;
  final String btnText;
  final VoidCallback onReady;

  const HotseatCurtainConfig({
    required this.title,
    required this.desc,
    this.btnText = '👁️ Sırayı Al & Devam Et',
    required this.onReady,
  });
}

class GameViewModel extends ChangeNotifier {
  final Random _random = Random();
  final bool enableBotDelay;
  final MatchHistoryRepository? matchHistoryRepository;
  DateTime? _battleStartedAt;
  bool _matchRecordedForCurrentGame = false;

  GameMode mode = GameMode.vsBot;
  int boardSize = defaultBoardSize;
  String selectedTheme = ThemeSelection.random;
  late GameEngine engine;

  String? selectedAbility;
  String setupPlayer = 'player';
  ShipTemplate? selectedShipTemplate;
  bool isVertical = false;
  final ValueNotifier<GridCoord?> defenseHoverNotifier = ValueNotifier(null);
  final ValueNotifier<GridCoord?> targetHoverNotifier = ValueNotifier(null);
  bool isTransitioning = false;
  String? perspectiveRoleOverride;

  GridCoord? get lastHoveredDefenseCell => defenseHoverNotifier.value;
  set lastHoveredDefenseCell(GridCoord? value) {
    if (!_disposed && defenseHoverNotifier.value != value) {
      defenseHoverNotifier.value = value;
    }
  }

  GridCoord? get lastHoveredTargetCell => targetHoverNotifier.value;
  set lastHoveredTargetCell(GridCoord? value) {
    if (!_disposed && targetHoverNotifier.value != value) {
      targetHoverNotifier.value = value;
    }
  }

  String bannerMessage = '';
  String activeMobileTab = 'fleet';
  String? shakingAbilityId;

  bool isMainMenu;
  ConfirmModalConfig? confirmModal;
  HotseatCurtainConfig? hotseatCurtain;
  bool isGameOverModalOpen = false;

  Object? inspectorModalTarget;
  final ValueNotifier<({Object target, Offset position})?>
      hoverInspectorNotifier = ValueNotifier(null);

  Object? get hoverInspectorTarget => hoverInspectorNotifier.value?.target;
  Offset get hoverInspectorPosition =>
      hoverInspectorNotifier.value?.position ?? Offset.zero;

  Timer? _aiTimer;
  Timer? _transitionTimer;
  Timer? _shakeTimer;
  bool _disposed = false;

  GameViewModel({
    this.enableBotDelay = true,
    bool startInMenu = true,
    this.matchHistoryRepository,
  }) : isMainMenu = startInMenu {
    init();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _cancelTimers() {
    _aiTimer?.cancel();
    _aiTimer = null;
    _transitionTimer?.cancel();
    _transitionTimer = null;
    _shakeTimer?.cancel();
    _shakeTimer = null;
  }

  void init() {
    _cancelTimers();
    final effectiveTheme =
        mode == GameMode.vsBot ? ThemeSelection.random : selectedTheme;
    engine = GameEngine(
      mode: mode,
      boardSize: boardSize,
      themeId: effectiveTheme,
    );
    engine.setupBoards(
      autoPlacePlayer: false,
      autoPlaceOpponent: mode != GameMode.localPvp,
    );
    setupPlayer = 'player';
    selectedAbility = null;
    selectedShipTemplate = null;
    isVertical = false;
    lastHoveredDefenseCell = null;
    lastHoveredTargetCell = null;
    isTransitioning = false;
    perspectiveRoleOverride = null;
    activeMobileTab = 'fleet';

    confirmModal = null;
    hotseatCurtain = null;
    isGameOverModalOpen = false;
    _battleStartedAt = null;
    _matchRecordedForCurrentGame = false;
    inspectorModalTarget = null;
    if (!_disposed) {
      hoverInspectorNotifier.value = null;
    }

    selectNextUnplacedShip();
    updateHeaderBannerForSetup();
    _safeNotify();
  }

  void restartGame() {
    init();
  }

  void toggleMute() {
    sounds.muted = !sounds.muted;
    _safeNotify();
  }

  bool get isMuted => sounds.muted;

  void switchMobileTab(String tabName) {
    if (activeMobileTab == tabName) return;
    sounds.playClick();
    activeMobileTab = tabName;
    _safeNotify();
  }

  void setBanner(String msg) {
    bannerMessage = msg;
    _safeNotify();
  }

  void updateHeaderBannerForSetup() {
    if (mode == GameMode.localPvp) {
      if (setupPlayer == 'player') {
        bannerMessage =
            '1. Oyuncu: Donanmanı konuşlandır! Gemi seç, çevirmek için "R" tuşuna bas.';
      } else {
        bannerMessage =
            '2. Oyuncu: Donanmanı konuşlandır! Gemi seç, çevirmek için "R" tuşuna bas.';
      }
    } else {
      bannerMessage =
          'Donanmanı konuşlandır! Gemi seç, çevirmek için "R" tuşuna bas.';
    }
  }

  String get currentPerspectiveRole {
    if (perspectiveRoleOverride != null) return perspectiveRoleOverride!;
    if (mode == GameMode.localPvp) {
      return engine.phase == GamePhase.setup ? setupPlayer : engine.currentTurn;
    }
    return 'player';
  }

  Board getActiveSetupBoard() {
    if (mode == GameMode.localPvp && setupPlayer == 'opponent') {
      return engine.opponentBoard;
    }
    return engine.playerBoard;
  }

  Board getActiveAttackingBoard([String? role]) {
    final effectiveRole = role ?? currentPerspectiveRole;
    if (mode == GameMode.localPvp) {
      return effectiveRole == 'player'
          ? engine.opponentBoard
          : engine.playerBoard;
    }
    return engine.opponentBoard;
  }

  Board getActiveDefendingBoard([String? role]) {
    final effectiveRole = role ?? currentPerspectiveRole;
    if (mode == GameMode.localPvp) {
      return effectiveRole == 'player'
          ? engine.playerBoard
          : engine.opponentBoard;
    }
    return engine.playerBoard;
  }

  String get radarBoardTitle {
    if (engine.phase != GamePhase.setup && mode == GameMode.localPvp) {
      return currentPerspectiveRole == 'player'
          ? '🎯 2. Oyuncu Suları (Hedef)'
          : '🎯 1. Oyuncu Suları (Hedef)';
    }
    return '🎯 Düşman Suları (Radar)';
  }

  String get fleetBoardTitle {
    if (mode == GameMode.localPvp) {
      final role =
          engine.phase == GamePhase.setup ? setupPlayer : currentPerspectiveRole;
      return role == 'player'
          ? '🛡️ 1. Oyuncu Donanması'
          : '🛡️ 2. Oyuncu Donanması';
    }
    return '🛡️ Filomuz (Savunma)';
  }

  String get turnPillText {
    if (engine.phase == GamePhase.setup) {
      if (mode == GameMode.localPvp) {
        return setupPlayer == 'player'
            ? '🛠️ 1. OYUNCU TERSANESİ'
            : '🛠️ 2. OYUNCU TERSANESİ';
      }
      return '🛠️ KONUŞLANDIRMA';
    }

    final role = currentPerspectiveRole;
    if (mode == GameMode.localPvp) {
      return role == 'player' ? '🎯 SIRA: 1. OYUNCU' : '🎯 SIRA: 2. OYUNCU';
    } else {
      return engine.currentTurn == 'opponent'
          ? 'DÜŞMAN ATIYOR...'
          : 'SIRA SENDE';
    }
  }

  String get turnPillStyle {
    if (engine.phase == GamePhase.setup) {
      if (mode == GameMode.localPvp) {
        return setupPlayer == 'player' ? 'player-1' : 'player-2';
      }
      return 'normal';
    }
    if (mode == GameMode.localPvp) {
      return currentPerspectiveRole == 'player' ? 'player-1' : 'player-2';
    }
    return engine.currentTurn == 'opponent' ? 'opponent' : 'normal';
  }

  int get currentActiveMana {
    final role = currentPerspectiveRole;
    return engine.mana[role] ?? engine.mana['player'] ?? 0;
  }

  bool get isOverchargeArmed {
    final role = currentPerspectiveRole;
    return engine.overchargeReady[role] == true;
  }

  bool isAbilityEnabled(AbilityConfig ability) {
    final isBattle = engine.phase == GamePhase.battle;
    final hasEnoughMana = currentActiveMana >= ability.manaCost;
    final canMove =
        mode == GameMode.localPvp || engine.currentTurn == 'player';
    return isBattle && hasEnoughMana && canMove && !engine.isOver && !isTransitioning;
  }

  void chargeMana() {
    if (engine.phase != GamePhase.battle || engine.isOver) {
      sounds.playMiss();
      setBanner(
        '⚠️ Mana savaşa başlandığında kullanılır. Önce donanmanı yerleştirip savaşı başlat!',
      );
      return;
    }
    final currentActive =
        mode == GameMode.localPvp ? engine.currentTurn : 'player';
    engine.mana[currentActive] =
        min(engine.maxMana, (engine.mana[currentActive] ?? 0) + 2);
    sounds.playClick();
    final playerLabel = mode == GameMode.localPvp
        ? (currentActive == 'player' ? '1. Oyuncu' : '2. Oyuncu')
        : 'Oyuncu';
    setBanner(
      '⚡ $playerLabel için +2 Mana şarj edildi! Mevcut mana: ${engine.mana[currentActive]} / ${engine.maxMana}',
    );
  }

  // ==========================================================
  // MODE, SIZE, THEME & QUIT FLOWS
  // ==========================================================

  void chooseMode(GameMode newMode) {
    sounds.playClick();
    if (mode != newMode) {
      mode = newMode;
      restartGame();
    }
  }

  void selectMenuMode(GameMode newMode) {
    sounds.playClick();
    if (mode != newMode) {
      mode = newMode;
      _safeNotify();
    }
  }

  void selectMenuBoardSize(int newSize) {
    sounds.playClick();
    if (boardSize != newSize) {
      boardSize = newSize;
      _safeNotify();
    }
  }

  void selectMenuTheme(String themeId) {
    if (mode == GameMode.vsBot) return;
    sounds.playClick();
    if (selectedTheme != themeId) {
      selectedTheme = themeId;
      _safeNotify();
    }
  }

  void rerollBotMap() {
    if (mode != GameMode.vsBot || engine.phase != GamePhase.setup) return;
    sounds.playClick();
    final placedCount = getActiveSetupBoard().ships.length;
    if (placedCount > 0) {
      showConfirmModal(
        ConfirmModalConfig(
          title: '🎲 YENİ RASTGELE HARİTA?',
          desc:
              'Harita ve engel dağılımı yenilenecek, yerleştirilen gemiler sıfırlanacaktır. Devam etmek istiyor musunuz?',
          cancelText: 'Vazgeç',
          actionText: '🎲 Yeni Harita',
          onConfirm: () {
            init();
            setBanner(
              '🎲 Yeni rastgele harita oluşturuldu: ${engine.theme.icon} ${engine.theme.name}',
            );
          },
        ),
      );
      return;
    }

    init();
    setBanner(
      '🎲 Yeni rastgele harita oluşturuldu: ${engine.theme.icon} ${engine.theme.name}',
    );
  }

  void startGameFromMenu() {
    sounds.playClick();
    isMainMenu = false;
    init();
  }

  void returnToMainMenu() {
    sounds.playClick();
    isMainMenu = true;
    init();
  }

  void requestQuitGame() {
    sounds.playClick();
    if (engine.phase == GamePhase.battle && !engine.isOver) {
      showConfirmModal(
        ConfirmModalConfig(
          title: '🏳️ SAVAŞTAN ÇIKILSIN MI?',
          desc:
              'Mevcut savaş sonlandırılacak ve ana menüye dönülecektir. Çıkmak istediğinize emin misiniz?',
          cancelText: '⚔️ Savaşa Devam Et',
          actionText: '🏠 Ana Menüye Dön',
          onConfirm: returnToMainMenu,
        ),
      );
    } else if (engine.phase == GamePhase.setup) {
      final placedCount = getActiveSetupBoard().ships.length;
      if (placedCount > 0) {
        showConfirmModal(
          ConfirmModalConfig(
            title: 'ANA MENÜYE DÖNÜLSÜN Mİ?',
            desc:
                'Tersanedeki gemi konuşlandırmanız sıfırlanacak ve ana menüye dönülecektir. Devam etmek istiyor musunuz?',
            cancelText: 'Vazgeç',
            actionText: '🏠 Ana Menüye Dön',
            onConfirm: returnToMainMenu,
          ),
        );
      } else {
        returnToMainMenu();
      }
    } else {
      returnToMainMenu();
    }
  }

  void showConfirmModal(ConfirmModalConfig config) {
    confirmModal = config;
    _safeNotify();
  }

  void closeConfirmModal() {
    sounds.playClick();
    confirmModal = null;
    _safeNotify();
  }

  void executeConfirmModal() {
    sounds.playClick();
    final cb = confirmModal?.onConfirm;
    confirmModal = null;
    _safeNotify();
    cb?.call();
  }

  void acceptHotseatCurtain() {
    sounds.playClick();
    final cb = hotseatCurtain?.onReady;
    hotseatCurtain = null;
    _safeNotify();
    cb?.call();
  }

  // ==========================================================
  // SHIP INSPECTOR
  // ==========================================================

  void showShipInspectorHover(Object templateOrShip, Offset globalPosition) {
    if (_disposed) return;
    final current = hoverInspectorNotifier.value;
    if (current != null &&
        identical(current.target, templateOrShip) &&
        (current.position - globalPosition).distanceSquared < 4.0) {
      return;
    }
    hoverInspectorNotifier.value = (
      target: templateOrShip,
      position: globalPosition,
    );
  }

  void hideShipInspectorHover() {
    if (!_disposed && hoverInspectorNotifier.value != null) {
      hoverInspectorNotifier.value = null;
    }
  }

  void showShipInspectorModal(Object templateOrShip) {
    sounds.playClick();
    if (!_disposed) {
      hoverInspectorNotifier.value = null;
    }
    inspectorModalTarget = templateOrShip;
    _safeNotify();
  }

  void hideShipInspectorModal() {
    sounds.playClick();
    inspectorModalTarget = null;
    _safeNotify();
  }

  // ==========================================================
  // FLEET PLACEMENT (SETUP PHASE)
  // ==========================================================

  void selectNextUnplacedShip() {
    final board = getActiveSetupBoard();
    final placedIds = board.ships.map((s) => s.id).toSet();
    ShipTemplate? next;
    for (final t in engine.fleetTemplates) {
      if (!placedIds.contains(t.id)) {
        next = t;
        break;
      }
    }
    selectedShipTemplate = next;
  }

  void toggleOrientation() {
    if (engine.phase != GamePhase.setup) return;
    isVertical = !isVertical;
    sounds.playRotate();
    _safeNotify();
  }

  void randomizePlayerFleet() {
    if (engine.phase != GamePhase.setup) return;
    final board = getActiveSetupBoard();
    board.randomizeFleet(engine.fleetTemplates);
    sounds.playShipPlace();
    selectedShipTemplate = null;
    lastHoveredDefenseCell = null;

    final playerLabel = mode == GameMode.localPvp
        ? (setupPlayer == 'player' ? '1. Oyuncu' : '2. Oyuncu')
        : 'Filo';
    setBanner('$playerLabel rastgele konuşlandırıldı. Hazırsan devam et!');
  }

  void clearPlayerFleet() {
    if (engine.phase != GamePhase.setup) return;
    final board = getActiveSetupBoard();
    board.clearShips();
    sounds.playClick();
    lastHoveredDefenseCell = null;
    selectNextUnplacedShip();
    setBanner('Tahta temizlendi. Gemilerini yeniden konuşlandır.');
  }

  void selectDockShip(ShipTemplate template) {
    if (engine.phase != GamePhase.setup) return;
    sounds.playClick();
    final board = getActiveSetupBoard();
    final isPlaced = board.ships.any((s) => s.id == template.id);
    if (isPlaced) {
      board.removeShip(template.id);
      selectedShipTemplate = template;
      lastHoveredDefenseCell = null;
      setBanner(
        '${template.name} kaldırıldı ve seçildi. Yeni konumunu haritada belirle.',
      );
    } else {
      selectedShipTemplate = template;
      setBanner(
        '${template.name} seçildi. Haritada yerleştireceğin konumu seç.',
      );
    }
  }

  void handleDefenseHover(int r, int c) {
    final next = GridCoord(r, c);
    if (defenseHoverNotifier.value == next) return;
    lastHoveredDefenseCell = next;
  }

  void clearDefenseHover() {
    if (defenseHoverNotifier.value != null) {
      lastHoveredDefenseCell = null;
    }
  }

  void handleTargetHover(int r, int c) {
    final next = GridCoord(r, c);
    if (targetHoverNotifier.value == next) return;
    lastHoveredTargetCell = next;
  }

  void clearTargetHover() {
    if (targetHoverNotifier.value != null) {
      lastHoveredTargetCell = null;
    }
  }

  /// Calculates placement preview highlights during SETUP phase.
  ({
    Set<String> validPreview,
    Set<String> invalidPreview,
    Set<String> lanePreview,
  }) getPlacementPreview() {
    final validPreview = <String>{};
    final invalidPreview = <String>{};
    final lanePreview = <String>{};

    if (engine.phase != GamePhase.setup ||
        lastHoveredDefenseCell == null ||
        selectedShipTemplate == null) {
      return (
        validPreview: validPreview,
        invalidPreview: invalidPreview,
        lanePreview: lanePreview,
      );
    }

    final r = lastHoveredDefenseCell!.r;
    final c = lastHoveredDefenseCell!.c;
    final board = getActiveSetupBoard();
    final template = selectedShipTemplate!;
    final isPatrol =
        template.trait == ShipTrait.patrol || template.id == 'patrol';

    if (isPatrol) {
      if (isVertical) {
        for (var row = 0; row < board.size; row++) {
          lanePreview.add('$row,$c');
        }
      } else {
        for (var col = 0; col < board.size; col++) {
          lanePreview.add('$r,$col');
        }
      }
    }

    final coords = Ship.generateCoordinates(
      r,
      c,
      template.size,
      shape: template.shape,
      isVertical: isVertical,
    );

    final isValid = board.isValidPlacement(coords, shipContext: template);

    for (final coord in coords) {
      if (board.isWithinBounds(coord.r, coord.c)) {
        if (isValid) {
          validPreview.add(coord.key);
        } else {
          invalidPreview.add(coord.key);
        }
      }
    }

    return (
      validPreview: validPreview,
      invalidPreview: invalidPreview,
      lanePreview: lanePreview,
    );
  }

  void handlePlacementClick(int r, int c) {
    if (engine.phase != GamePhase.setup) return;

    final board = getActiveSetupBoard();
    if (board.isObstacle(r, c)) {
      sounds.playMiss();
      final obstacleName = engine.theme.obstacleName;
      setBanner('⚠️ $obstacleName doğal bir engeldir. Gemi yerleştirilemez!');
      return;
    }

    final existingShip = board.getShipAt(r, c);
    if (existingShip != null) {
      board.removeShip(existingShip.id);
      sounds.playClick();
      for (final t in engine.fleetTemplates) {
        if (t.id == existingShip.id) {
          selectedShipTemplate = t;
          break;
        }
      }
      lastHoveredDefenseCell = GridCoord(r, c);
      setBanner(
        '${existingShip.name} kaldırıldı. Yeni bir konuma yerleştirebilirsin.',
      );
      return;
    }

    final template = selectedShipTemplate;
    if (template == null) {
      setBanner('Lütfen önce yerleştirmek istediğin gemiyi tersaneden seç.');
      return;
    }

    final coords = Ship.generateCoordinates(
      r,
      c,
      template.size,
      shape: template.shape,
      isVertical: isVertical,
    );

    if (!board.isValidPlacement(coords, shipContext: template)) {
      sounds.playMiss();
      if (template.trait == ShipTrait.patrol || template.id == 'patrol') {
        setBanner(
          '⚠️ Geçersiz konum! Devriye botunun hareket koridorunda başka gemi bulunamaz.',
        );
      } else {
        setBanner(
          '⚠️ Geçersiz konum! Gemiler üst üste gelemez ve devriye koridoruyla çakışamaz.',
        );
      }
      return;
    }

    final ship = Ship(
      id: template.id,
      name: template.name,
      coordinates: coords,
      trait: template.trait,
      traitName: template.traitName,
      traitDesc: template.traitDesc,
      isVertical: isVertical,
    );

    board.placeShip(ship);
    sounds.playShipPlace();
    lastHoveredDefenseCell = null;
    selectNextUnplacedShip();

    final placedCount = board.ships.length;
    final totalCount = engine.fleetTemplates.length;
    if (placedCount == totalCount) {
      if (mode == GameMode.localPvp && setupPlayer == 'player') {
        setBanner(
          '⚓ 1. Oyuncu filosu hazır! "2. Oyuncuya Geç" butonuna tıklayın.',
        );
      } else if (mode == GameMode.localPvp && setupPlayer == 'opponent') {
        setBanner(
          '⚓ 2. Oyuncu filosu hazır! "Savaşa Başla" butonuna tıklayarak savaşı başlatın.',
        );
      } else {
        setBanner(
          '⚓ Tüm filon hazır komutanım! "Savaşa Başla" butonuna tıklayarak taarruzu başlatın.',
        );
      }
    } else {
      setBanner(
        '${ship.name} konuşlandırıldı ($placedCount/$totalCount). Sıradaki gemiyi yerleştir.',
      );
    }
  }

  void handleSetupContinue() {
    if (mode == GameMode.localPvp) {
      if (setupPlayer == 'player') {
        if (engine.playerBoard.ships.length != engine.fleetTemplates.length) {
          setBanner(
            '1. Oyuncu tüm gemileri yerleştirmelidir (${engine.playerBoard.ships.length}/${engine.fleetTemplates.length})',
          );
          return;
        }

        hotseatCurtain = HotseatCurtainConfig(
          title: '🔒 CİHAZI 2. OYUNCUYA DEVREDİN',
          desc:
              '1. Oyuncunun donanması başarıyla hazırlandı. Sıra 2. Oyuncuda! Ekrandaki gemi konumlarını görmemek için cihazı devredin.',
          btnText: '👁️ 2. Oyuncu Tersanesini Aç',
          onReady: () {
            setupPlayer = 'opponent';
            selectedShipTemplate = null;
            selectNextUnplacedShip();
            activeMobileTab = 'fleet';
            updateHeaderBannerForSetup();
            _safeNotify();
          },
        );
        _safeNotify();
      } else {
        if (engine.opponentBoard.ships.length != engine.fleetTemplates.length) {
          setBanner(
            '2. Oyuncu tüm gemileri yerleştirmelidir (${engine.opponentBoard.ships.length}/${engine.fleetTemplates.length})',
          );
          return;
        }

        final res = engine.startBattle();
        if (!res.valid) {
          setBanner(res.error ?? 'Savaş başlatılamadı');
          return;
        }
        _battleStartedAt = DateTime.now();

        hotseatCurtain = HotseatCurtainConfig(
          title: '⚔️ SAVAŞ BAŞLIYOR!',
          desc:
              'Her iki tarafın da donanması konuşlandırıldı. Cihazı ilk atışı yapacak olan 1. Oyuncuya verin.',
          btnText: '🎮 1. Oyuncu Olarak Başla',
          onReady: enterBattlePhase,
        );
        _safeNotify();
      }
    } else {
      final res = engine.startBattle();
      if (!res.valid) {
        setBanner(res.error ?? 'Savaş başlatılamadı');
        return;
      }
      _battleStartedAt = DateTime.now();
      enterBattlePhase();
    }
  }

  void enterBattlePhase() {
    sounds.playBattleStart();
    activeMobileTab = 'radar';
    final bannerMsg = mode == GameMode.localPvp
        ? '⚔️ Savaş Başladı! 1. Oyuncu: Hedef koordinatı seçerek ateş et.'
        : '⚔️ Savaş Başladı! Düşman sularına bir koordinat seçerek ateş et.';
    setBanner(bannerMsg);
  }

  // ==========================================================
  // TACTICAL ABILITIES & BATTLE ACTIONS
  // ==========================================================

  void _triggerAbilityShake(String id) {
    shakingAbilityId = id;
    _safeNotify();
    _shakeTimer?.cancel();
    _shakeTimer = Timer(const Duration(milliseconds: 400), () {
      shakingAbilityId = null;
      _safeNotify();
    });
  }

  void toggleAbility(String id) {
    final ability = Abilities.byId(id);
    if (ability == null) return;

    if (engine.phase == GamePhase.setup) {
      sounds.playMiss();
      _triggerAbilityShake(id);
      setBanner(
        '⚠️ Yetenekler savaş başladığında kullanılır. Önce donanmanı yerleştirip savaşı başlat!',
      );
      return;
    }

    if (engine.isOver || isTransitioning) return;

    if (mode == GameMode.vsBot && engine.currentTurn != 'player') {
      sounds.playMiss();
      _triggerAbilityShake(id);
      setBanner('⏳ Sıra düşmanda! Düşmanın atışını yapmasını bekleyin.');
      return;
    }

    final currentActive = engine.currentTurn;
    final activeMana = engine.mana[currentActive] ?? 0;
    if (activeMana < ability.manaCost) {
      sounds.playMiss();
      _triggerAbilityShake(id);
      setBanner(
        '💧 Yetersiz Mana! ${ability.name} için ${ability.manaCost} mana gerekli. (Mevcut: $activeMana Mana)',
      );
      return;
    }

    sounds.playClick();
    if (selectedAbility == id) {
      selectedAbility = null;
      lastHoveredTargetCell = null;
      lastHoveredDefenseCell = null;
      setBanner('Yetenek iptal edildi. Standart atış yapabilirsin.');
    } else {
      selectedAbility = id;
      lastHoveredTargetCell = null;
      lastHoveredDefenseCell = null;

      if (ability.targetFleet == 'own') {
        activeMobileTab = 'fleet';
      } else {
        activeMobileTab = 'radar';
      }

      if (id == Abilities.bomb.id) {
        setBanner(
          '💣 BOMBA seçildi! Hedef haritasında 3x3 patlama alanının merkezini seç.',
        );
      } else if (id == Abilities.radar.id) {
        setBanner(
          '📡 RADAR seçildi! Hedef haritasında 3x3 tarama alanının merkezini seç.',
        );
      } else if (id == Abilities.nuke.id) {
        setBanner(
          '☢️ NÜKLEER seçildi! Hedef haritasında koordinat seç (Gemiye denk gelirse tek atışta batırır).',
        );
      } else if (id == Abilities.recon.id) {
        setBanner(
          '🧭 ENKAZ KEŞFİ seçildi! Düşman haritasında daha önce batırdığın bir gemi enkazını seç (5×5 alan tarar).',
        );
      } else if (id == Abilities.shield.id) {
        setBanner(
          '🛡️ MANYETİK KALKAN seçildi! Kendi filonda (sağdaki savunma tahtasında) korumak istediğin 2×2 alanı seç.',
        );
      } else if (id == Abilities.maneuver.id) {
        setBanner(
          '🔄 TAKTİKSEL MANEVRA seçildi! Kendi filonda (sağdaki savunma tahtasında) hasarsız bir gemine tıkla (rotasında 1 kare kayar).',
        );
      }
    }
  }

  void cancelSelectedAbility() {
    if (selectedAbility != null) {
      selectedAbility = null;
      lastHoveredTargetCell = null;
      lastHoveredDefenseCell = null;
      sounds.playClick();
      setBanner('Yetenek iptal edildi. Standart atış yapabilirsin.');
    }
  }

  /// Target grid hover preview cells (`bomb`, `radar`, `nuke`, `recon`, or `overcharge`).
  ({String? previewType, Set<String> cells}) getTargetHoverPreview() {
    final cells = <String>{};
    if (engine.phase != GamePhase.battle || lastHoveredTargetCell == null) {
      return (previewType: null, cells: cells);
    }

    final centerR = lastHoveredTargetCell!.r;
    final centerC = lastHoveredTargetCell!.c;

    if (selectedAbility != null) {
      String? type;
      var radius = 1;

      if (selectedAbility == Abilities.bomb.id) {
        type = 'bomb';
        radius = 1;
      } else if (selectedAbility == Abilities.radar.id) {
        type = 'radar';
        radius = 1;
      } else if (selectedAbility == Abilities.nuke.id) {
        type = 'nuke';
        radius = 0;
      } else if (selectedAbility == Abilities.recon.id) {
        type = 'recon';
        radius = 2;
      } else {
        return (previewType: null, cells: cells);
      }

      for (var dr = -radius; dr <= radius; dr++) {
        for (var dc = -radius; dc <= radius; dc++) {
          final r = centerR + dr;
          final c = centerC + dc;
          if (r >= 0 && r < boardSize && c >= 0 && c < boardSize) {
            cells.add('$r,$c');
          }
        }
      }
      return (previewType: type, cells: cells);
    } else if (isOverchargeArmed) {
      const deltas = [
        [0, 0],
        [-1, 0],
        [1, 0],
        [0, -1],
        [0, 1],
      ];
      for (final d in deltas) {
        final r = centerR + d[0];
        final c = centerC + d[1];
        if (r >= 0 && r < boardSize && c >= 0 && c < boardSize) {
          cells.add('$r,$c');
        }
      }
      return (previewType: 'overcharge', cells: cells);
    }

    return (previewType: null, cells: cells);
  }

  /// Defense grid hover preview cells (`shield` 2x2 or `maneuver` ship).
  ({String? previewType, Set<String> cells}) getDefenseHoverPreview() {
    final cells = <String>{};
    if (engine.phase != GamePhase.battle || lastHoveredDefenseCell == null) {
      return (previewType: null, cells: cells);
    }

    final startR = lastHoveredDefenseCell!.r;
    final startC = lastHoveredDefenseCell!.c;

    if (selectedAbility == Abilities.shield.id) {
      for (var dr = 0; dr <= 1; dr++) {
        for (var dc = 0; dc <= 1; dc++) {
          final r = startR + dr;
          final c = startC + dc;
          if (r >= 0 && r < boardSize && c >= 0 && c < boardSize) {
            cells.add('$r,$c');
          }
        }
      }
      return (previewType: 'shield', cells: cells);
    } else if (selectedAbility == Abilities.maneuver.id) {
      final defenseBoard = getActiveDefendingBoard(engine.currentTurn);
      final ship = defenseBoard.getShipAt(startR, startC);
      if (ship != null &&
          !ship.isSunk() &&
          ship.hits.isEmpty &&
          ship.armorHits.isEmpty) {
        for (final coord in ship.coordinates) {
          cells.add(coord.key);
        }
      }
      return (previewType: 'maneuver', cells: cells);
    }

    return (previewType: null, cells: cells);
  }

  void handleDefenseCellClick(int r, int c) {
    if (engine.phase != GamePhase.battle || engine.isOver) return;
    if (isTransitioning) return;
    if (mode == GameMode.vsBot && engine.currentTurn != 'player') return;

    final defenseBoard = getActiveDefendingBoard(engine.currentTurn);
    if (defenseBoard.isObstacle(r, c)) {
      sounds.playMiss();
      final obstacleName = engine.theme.obstacleName;
      setBanner('⚠️ $obstacleName doğal bir engeldir. Atış yapılamaz!');
      return;
    }

    if (selectedAbility == Abilities.shield.id) {
      final actorRole = engine.currentTurn;
      final actorLabel = mode == GameMode.localPvp
          ? (actorRole == 'player' ? '1. Oyuncu' : '2. Oyuncu')
          : 'Oyuncu';

      final res = engine.useAbility(Abilities.shield.id, r, c);
      if (!res.valid) {
        sounds.playMiss();
        setBanner('⚠️ ${res.error}');
        return;
      }

      sounds.playShield();
      selectedAbility = null;
      lastHoveredDefenseCell = null;
      setBanner(
        '🛡️ MANYETİK KALKAN aktif edildi! 2×2 savunma alanı kuruldu, rakip vurursa 2 Manası emilecek.',
      );

      _afterTurn(
        gameOver: res.gameOver,
        winner: res.winner,
        keepsTurn: res.keepsTurn,
        usedAbility: true,
        actorLabel: actorLabel,
        actorRole: actorRole,
      );
    } else if (selectedAbility == Abilities.maneuver.id) {
      final actorRole = engine.currentTurn;
      final actorLabel = mode == GameMode.localPvp
          ? (actorRole == 'player' ? '1. Oyuncu' : '2. Oyuncu')
          : 'Oyuncu';

      final res = engine.useAbility(Abilities.maneuver.id, r, c);
      if (!res.valid) {
        sounds.playMiss();
        setBanner('⚠️ ${res.error}');
        return;
      }

      sounds.playClick();
      selectedAbility = null;
      lastHoveredDefenseCell = null;
      setBanner(
        '🔄 TAKTİKSEL MANEVRA: ${res.result?.ship?.name ?? "Gemi"} rotasında 1 kare kayarak pozisyon değiştirdi! Düşman istihbaratı boşa çıkarıldı.',
      );

      _afterTurn(
        gameOver: res.gameOver,
        winner: res.winner,
        keepsTurn: res.keepsTurn,
        usedAbility: true,
        actorLabel: actorLabel,
        actorRole: actorRole,
      );
    }
  }

  void handlePlayerAction(int r, int c) {
    if (engine.phase != GamePhase.battle || engine.isOver) return;
    if (isTransitioning) return;
    if (mode == GameMode.vsBot && engine.currentTurn != 'player') return;

    final targetBoard = getActiveAttackingBoard(engine.currentTurn);
    if (targetBoard.isObstacle(r, c) &&
        selectedAbility != Abilities.bomb.id &&
        selectedAbility != Abilities.radar.id) {
      sounds.playMiss();
      final obstacleName = engine.theme.obstacleName;
      setBanner('⚠️ $obstacleName doğal bir engeldir. Atış yapılamaz!');
      return;
    }

    final actorRole = engine.currentTurn;
    final actorLabel = mode == GameMode.localPvp
        ? (actorRole == 'player' ? '1. Oyuncu' : '2. Oyuncu')
        : 'Oyuncu';

    if (selectedAbility != null) {
      final abilityId = selectedAbility!;
      final res = engine.useAbility(abilityId, r, c);
      if (!res.valid) {
        sounds.playMiss();
        setBanner('⚠️ ${res.error}');
        return;
      }

      selectedAbility = null;
      lastHoveredTargetCell = null;
      final rData = res.result!;

      if (abilityId == Abilities.bomb.id) {
        sounds.playHit();
        final sunkInfo = rData.sunkShips.isNotEmpty
            ? ' (${rData.sunkShips.map((s) => s.name).join(', ')} BATIRILDI!)'
            : '';
        setBanner(
          '💣 BOMBA fırlatıldı! ${rData.hitsCount} isabet sağlandı.$sunkInfo',
        );
      } else if (abilityId == Abilities.radar.id) {
        sounds.playRadarPing();
        if (rData.detected) {
          setBanner(
            '📡 RADAR: ${rData.detectedCount} gemi parçası tespit edildi ve yeşil sinyalle işaretlendi!',
          );
        } else {
          setBanner(
            '📡 RADAR: Taranan bölge temiz, hiçbir gemi parçası bulunamadı.',
          );
        }
      } else if (abilityId == Abilities.nuke.id) {
        if (rData.hit) {
          sounds.playNuke();
          setBanner(
            '☢️ NÜKLEER İSABET! ${rData.ship?.name ?? "Gemi"} tek vuruşta tamamen batırıldı!',
          );
        } else {
          sounds.playMiss();
          setBanner('☢️ Nükleer boş suya düştü.');
        }
      } else if (abilityId == Abilities.recon.id) {
        sounds.playRadarPing();
        if (rData.detected) {
          setBanner(
            '🧭 ENKAZ KEŞFİ: Batığın etrafındaki 5×5 alanda ${rData.detectedCount} düşman gemi parçası tespit edildi!',
          );
        } else {
          setBanner(
            '🧭 ENKAZ KEŞFİ: Batığın çevresindeki 5×5 alanda başka düşman gemisi bulunamadı.',
          );
        }
      }

      _afterTurn(
        gameOver: res.gameOver,
        winner: res.winner,
        keepsTurn: res.keepsTurn,
        usedAbility: true,
        actorLabel: actorLabel,
        actorRole: actorRole,
      );
    } else {
      final res = engine.attack(r, c);
      if (!res.valid) {
        sounds.playMiss();
        setBanner('⚠️ ${res.error}');
        return;
      }

      if (res.shielded) {
        sounds.playShieldAbsorb();
        setBanner(
          '🛡️ MANYETİK KALKAN! Atış savunma kalkanı tarafından emildi ve ${res.stolenMana > 0 ? res.stolenMana : 2} Mana çalındı! Sıra diğer tarafa geçti.',
        );
      } else if (res.overcharge) {
        sounds.playOvercharge();
        if (res.hit) {
          sounds.playHit();
          final sunkInfo = res.sunkShips.isNotEmpty
              ? ' (${res.sunkShips.map((s) => s.name).join(', ')} BATTI!)'
              : '';
          setBanner(
            '⚡💥 AŞIRI YÜKLEME DELİCİ VURUŞ! 5 karelik alana darbe vuruldu (${res.hitsCount} isabet)!$sunkInfo $actorLabel tekrar ateş et!',
          );
        } else {
          sounds.playMiss();
          setBanner(
            '⚡ AŞIRI YÜKLEME karavanaya gitti! Sıra diğer tarafa geçti.',
          );
        }
      } else if (res.hit) {
        sounds.playHit();
        var mirrorMsg = '';
        if (res.mirrorCounter != null && res.mirrorCounter!.triggered) {
          mirrorMsg = res.mirrorCounter!.hit
              ? ' 🪞 [Ayna Gövde]: Düşman donanması da aynı koordinattan misilleme hasarı aldı!'
              : ' 🪞 [Ayna Gövde]: Misilleme atışı boş suya isabet etti.';
        }
        var overchargeMsg = '';
        if (res.overchargeArmed) {
          sounds.playOvercharge();
          overchargeMsg = " ⚡ [3'LÜ SERİ! AŞIRI YÜKLEME HAZIR!]";
        }
        var armorMsg = '';
        if (res.armorHit) {
          armorMsg =
              ' 🛡️ [Son Direniş]: Ağır zırh darbeyi emdi! Zırh plakası çatladı, gövde hasar almadı!';
        }
        var chainMsg = '';
        if (res.chainDetonation.triggered) {
          chainMsg =
              ' 💥 [Zincirleme İnfilak]: Mühimmat deposu patladı! Komşu ${res.chainDetonation.collateralHits.length} parçaya şarapnel hasarı saçıldı!';
        }
        if (res.sunk) {
          setBanner(
            '💥 BATTIN! ${res.ship?.name ?? "Gemi"} battı! $actorLabel tekrar atış hakkı kazandı.$armorMsg$chainMsg$mirrorMsg$overchargeMsg',
          );
        } else if (res.armorHit) {
          setBanner(
            '🛡️ ZIRH VURULDU! ${res.ship?.name ?? "Gemi"} ağır zırhı darbeyi emdi! $actorLabel tekrar ateş et!$armorMsg$chainMsg$mirrorMsg$overchargeMsg',
          );
        } else {
          final repeatPrompt = mode == GameMode.localPvp
              ? '$actorLabel tekrar ateş et!'
              : 'tekrar ateş et!';
          setBanner(
            '💥 İSABET! Gemi vuruldu, $repeatPrompt$armorMsg$chainMsg$mirrorMsg$overchargeMsg',
          );
        }
      } else {
        sounds.playMiss();
        var patrolMsg = '';
        if (res.patrolMoves.isNotEmpty) {
          patrolMsg = ' (⚡ Devriye botu rotasında ilerledi)';
        }
        setBanner('🌊 Karavana! Sıra diğer tarafa geçti.$patrolMsg');
      }

      _afterTurn(
        gameOver: res.gameOver,
        winner: res.winner,
        keepsTurn: res.keepsTurn,
        usedAbility: false,
        actorLabel: actorLabel,
        actorRole: actorRole,
      );
    }
  }

  void _afterTurn({
    required bool gameOver,
    required String? winner,
    required bool keepsTurn,
    required bool usedAbility,
    required String actorLabel,
    required String actorRole,
  }) {
    if (gameOver) {
      perspectiveRoleOverride = actorRole;
      isGameOverModalOpen = true;
      _recordCompletedMatch(winner);
      _safeNotify();
      return;
    }

    if (mode == GameMode.localPvp) {
      if (keepsTurn) {
        perspectiveRoleOverride = null;
        _safeNotify();
        return;
      }

      // CRITICAL PRIVACY FIX:
      // Keep rendering from actor's perspective until privacy curtain covers screen!
      perspectiveRoleOverride = actorRole;
      isTransitioning = true;
      _safeNotify();

      final nextPlayerName =
          engine.currentTurn == 'player' ? '1. Oyuncu' : '2. Oyuncu';
      final delayMs = enableBotDelay ? (usedAbility ? 1100 : 700) : 0;

      void showCurtain() {
        hotseatCurtain = HotseatCurtainConfig(
          title: "🔒 CİHAZI ${nextPlayerName.toUpperCase()}'YA VERİN",
          desc:
              '$actorLabel hamlesini tamamladı. Rakibin gemi konumlarını ve taktiklerini gizlemek için ekran karartıldı. Cihazı devredin.',
          btnText: '👁️ $nextPlayerName Sırayı Al',
          onReady: () {
            isTransitioning = false;
            perspectiveRoleOverride = null;
            lastHoveredTargetCell = null;
            lastHoveredDefenseCell = null;
            activeMobileTab = 'radar';
            setBanner(
              '🎯 Sıra sende $nextPlayerName! Koordinat seç veya yetenek kullan.',
            );
          },
        );
        _safeNotify();
      }

      if (delayMs == 0) {
        showCurtain();
      } else {
        _transitionTimer?.cancel();
        _transitionTimer = Timer(Duration(milliseconds: delayMs), showCurtain);
      }
    } else {
      perspectiveRoleOverride = null;
      _safeNotify();

      if (engine.currentTurn == 'opponent') {
        if (enableBotDelay) {
          _aiTimer?.cancel();
          _aiTimer = Timer(const Duration(milliseconds: 800), runAITurn);
        } else {
          runAITurn();
        }
      }
    }
  }

  void runAITurn() {
    if (_disposed || engine.isOver || engine.currentTurn != 'opponent') return;

    final aiMana = engine.mana['opponent'] ?? 0;

    // 25% chance AI uses Bomb if available
    if (aiMana >= Abilities.bomb.manaCost && _random.nextDouble() < 0.25) {
      var r = 0;
      var c = 0;
      var attempts = 0;
      do {
        r = _random.nextInt(boardSize);
        c = _random.nextInt(boardSize);
        attempts++;
      } while (engine.playerBoard.isObstacle(r, c) && attempts < 20);

      final res = engine.useAbility(Abilities.bomb.id, r, c);
      if (res.valid) {
        sounds.playHit();
        setBanner(
          '⚠️ Düşman BOMBA attı (${String.fromCharCode(65 + r)}${c + 1})!',
        );
        _afterAITurn(res.gameOver, res.winner);
        return;
      }
    }

    // Standard AI attack: hunt for unattacked cells that are not obstacles
    final unattacked = <GridCoord>[];
    for (var r = 0; r < boardSize; r++) {
      for (var c = 0; c < boardSize; c++) {
        if (!engine.playerBoard.isObstacle(r, c) &&
            !engine.playerBoard.shots.containsKey('$r,$c')) {
          unattacked.add(GridCoord(r, c));
        }
      }
    }

    if (unattacked.isEmpty) return;
    final target = unattacked[_random.nextInt(unattacked.length)];
    final res = engine.attack(target.r, target.c);

    final coordLabel = '${String.fromCharCode(65 + target.r)}${target.c + 1}';

    if (res.shielded) {
      sounds.playShieldAbsorb();
      setBanner(
        '🛡️ MANYETİK KALKAN! Düşmanın atışı ($coordLabel) kalkanımız tarafından yutuldu ve 2 Manası emildi! Sıra sende.',
      );
    } else if (res.overcharge) {
      sounds.playOvercharge();
      if (res.hit) {
        sounds.playHit();
        setBanner(
          '⚡🚨 DÜŞMAN AŞIRI YÜKLEME DELİCİ VURUŞ ATTI! 5 karelik alana darbe vurdu! Düşman tekrar atıyor...',
        );
      } else {
        sounds.playMiss();
        setBanner(
          '⚡ Düşmanın aşırı yükleme atışı karavanaya gitti. Sıra sende!',
        );
      }
    } else if (res.hit) {
      sounds.playHit();
      var mirrorMsg = '';
      if (res.mirrorCounter != null && res.mirrorCounter!.triggered) {
        mirrorMsg = res.mirrorCounter!.hit
            ? ' 🪞 [Ayna Gövdemiz]: Düşman kruvazörümüze isabet etti ve misilleme hasarı aldı!'
            : ' 🪞 [Ayna Gövdemiz]: Karşı atış suya düştü.';
      }
      if (res.sunk) {
        setBanner('🚨 Düşman ${res.ship?.name ?? "Gemi"} gemimizi batırdı!$mirrorMsg');
      } else {
        setBanner(
          '⚠️ Düşman gemimize isabet ettirdi ($coordLabel)!$mirrorMsg Tekrar atıyor...',
        );
      }
    } else {
      sounds.playMiss();
      var patrolMsg = '';
      if (res.patrolMoves.isNotEmpty) {
        patrolMsg = ' (⚡ Devriye botumuz rotasında ilerledi)';
      }
      setBanner(
        '🛡️ Düşman ıska geçti ($coordLabel). Sıra sende!$patrolMsg',
      );
    }

    _afterAITurn(res.gameOver, res.winner);
  }

  void _afterAITurn(bool gameOver, String? winner) {
    if (gameOver) {
      isGameOverModalOpen = true;
      _recordCompletedMatch(winner);
      _safeNotify();
      return;
    }

    _safeNotify();
    if (engine.currentTurn == 'opponent') {
      if (enableBotDelay) {
        _aiTimer?.cancel();
        _aiTimer = Timer(const Duration(milliseconds: 800), runAITurn);
      } else {
        runAITurn();
      }
    }
  }

  void _recordCompletedMatch(String? winner) {
    if (_matchRecordedForCurrentGame) return;
    final repo = matchHistoryRepository;
    if (repo == null) return;
    _matchRecordedForCurrentGame = true;

    final shots = engine.opponentBoard.shots.values;
    int totalShots = 0;
    int totalHits = 0;
    for (final s in shots) {
      if (s == CellStatus.hit || s == CellStatus.sunk) {
        totalShots++;
        totalHits++;
      } else if (s == CellStatus.miss || s == CellStatus.armorCracked) {
        totalShots++;
      }
    }

    final now = DateTime.now();
    final durationSeconds = _battleStartedAt == null
        ? 0
        : now.difference(_battleStartedAt!).inSeconds.clamp(0, 86400);

    final record = MatchRecord(
      playedAt: now,
      mode: mode,
      boardSize: engine.boardSize,
      mapThemeId: engine.theme.id,
      mapThemeName: engine.theme.name,
      winner: winner ?? engine.winner ?? 'player',
      playerShots: totalShots,
      playerHits: totalHits,
      durationSeconds: durationSeconds,
    );

    unawaited(
      repo.insertMatch(record).catchError((_) => 0),
    );
  }

  void handleKeyPress(String keyLabel) {
    if (keyLabel == 'Escape') {
      if (confirmModal != null) {
        closeConfirmModal();
        return;
      }
      if (inspectorModalTarget != null) {
        hideShipInspectorModal();
        return;
      }
      if (selectedAbility != null) {
        cancelSelectedAbility();
        return;
      }
    }

    if (engine.phase == GamePhase.setup &&
        (keyLabel == 'r' || keyLabel == 'R')) {
      toggleOrientation();
      return;
    }

    if (engine.phase != GamePhase.battle || engine.isOver) return;
    if (mode == GameMode.vsBot && engine.currentTurn != 'player') return;

    if (keyLabel == '1') {
      toggleAbility(Abilities.bomb.id);
    } else if (keyLabel == '2') {
      toggleAbility(Abilities.radar.id);
    } else if (keyLabel == '3') {
      toggleAbility(Abilities.nuke.id);
    } else if (keyLabel == '4') {
      toggleAbility(Abilities.recon.id);
    } else if (keyLabel == '5') {
      toggleAbility(Abilities.shield.id);
    } else if (keyLabel == '6') {
      toggleAbility(Abilities.maneuver.id);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    defenseHoverNotifier.dispose();
    targetHoverNotifier.dispose();
    hoverInspectorNotifier.dispose();
    super.dispose();
  }
}
