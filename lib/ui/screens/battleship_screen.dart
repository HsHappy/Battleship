import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../data/match_history_repository.dart';
import '../../view_models/game_view_model.dart';
import '../theme/notebook_theme.dart';
import '../widgets/header_bar.dart';
import '../widgets/hud_bar.dart';
import '../widgets/main_menu_view.dart';
import '../widgets/modals.dart';
import '../widgets/quick_setup_bar.dart';
import '../widgets/ship_panel.dart';
import '../widgets/tactical_grid.dart';

class BattleshipScreen extends StatefulWidget {
  final GameViewModel? viewModel;
  final MatchHistoryRepository? matchHistoryRepository;

  const BattleshipScreen({
    super.key,
    this.viewModel,
    this.matchHistoryRepository,
  });

  @override
  State<BattleshipScreen> createState() => _BattleshipScreenState();
}

class _BattleshipScreenState extends State<BattleshipScreen> {
  late final GameViewModel _viewModel;
  late final bool _ownsViewModel;
  late final MatchHistoryRepository _matchHistoryRepository;
  late final bool _ownsRepository;
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.matchHistoryRepository != null) {
      _matchHistoryRepository = widget.matchHistoryRepository!;
      _ownsRepository = false;
    } else if (widget.viewModel?.matchHistoryRepository != null) {
      _matchHistoryRepository = widget.viewModel!.matchHistoryRepository!;
      _ownsRepository = false;
    } else {
      _matchHistoryRepository = createDefaultMatchHistoryRepository();
      _ownsRepository = true;
    }

    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      _viewModel = GameViewModel(
        matchHistoryRepository: _matchHistoryRepository,
      );
      _ownsViewModel = true;
    }
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    if (_ownsRepository) {
      _matchHistoryRepository.close();
    }
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _viewModel.isMainMenu) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyR) {
      _viewModel.handleKeyPress('R');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.digit1 ||
        key == LogicalKeyboardKey.numpad1) {
      _viewModel.handleKeyPress('1');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.digit2 ||
        key == LogicalKeyboardKey.numpad2) {
      _viewModel.handleKeyPress('2');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.digit3 ||
        key == LogicalKeyboardKey.numpad3) {
      _viewModel.handleKeyPress('3');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.digit4 ||
        key == LogicalKeyboardKey.numpad4) {
      _viewModel.handleKeyPress('4');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.digit5 ||
        key == LogicalKeyboardKey.numpad5) {
      _viewModel.handleKeyPress('5');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.digit6 ||
        key == LogicalKeyboardKey.numpad6) {
      _viewModel.handleKeyPress('6');
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.escape) {
      _viewModel.handleKeyPress('Escape');
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (!_keyboardFocusNode.hasFocus) {
            _keyboardFocusNode.requestFocus();
          }
        },
        child: Scaffold(
          backgroundColor: NotebookColors.paperBase,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const RepaintBoundary(
                child: NotebookPaperBackground(child: SizedBox.expand()),
              ),
              SafeArea(
                child: ListenableBuilder(
                  listenable: _viewModel,
                  builder: (context, _) {
                    final screenSize = MediaQuery.sizeOf(context);
                    final isMobileLayout = screenSize.width < 900;

                    return PopScope(
                      canPop: _viewModel.isMainMenu,
                      onPopInvokedWithResult: (didPop, _) {
                        if (!didPop && !_viewModel.isMainMenu) {
                          _viewModel.requestQuitGame();
                        }
                      },
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        reverseDuration: const Duration(milliseconds: 260),
                        transitionBuilder:
                            NotebookPageTurnTransition.switcherBuilder,
                        child: _viewModel.isMainMenu
                            ? MainMenuView(
                                key: const ValueKey('main-menu'),
                                viewModel: _viewModel,
                                matchHistoryRepository: _matchHistoryRepository,
                              )
                            : Stack(
                                key: const ValueKey('game-arena'),
                                fit: StackFit.expand,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      AppHeaderBar(viewModel: _viewModel),
                                      if (isMobileLayout)
                                        MobileTabsBar(viewModel: _viewModel),
                                      _GameBannerBar(viewModel: _viewModel),
                                      Expanded(
                                        child: isMobileLayout
                                            ? _buildMobileArena()
                                            : _buildDesktopArena(
                                                screenSize.width),
                                      ),
                                      TacticalHudBar(
                                        viewModel: _viewModel,
                                        isDesktop: !isMobileLayout,
                                      ),
                                    ],
                                  ),

                                  // Overlays & Modals
                                  ShipInspectorHoverOverlay(
                                      viewModel: _viewModel),
                                  ShipInspectorModalOverlay(
                                      viewModel: _viewModel),
                                  ConfirmActionModalOverlay(
                                      viewModel: _viewModel),
                                  HotseatPrivacyCurtainOverlay(
                                      viewModel: _viewModel),
                                  GameOverModalOverlay(viewModel: _viewModel),
                                ],
                              ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopArena(double screenWidth) {
    final centerWidth = (screenWidth * 0.24).clamp(240.0, 320.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            key: const Key('panel-radar'),
            child: TacticalBoardPanel(
              viewModel: _viewModel,
              isDefenseFleet: false,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            key: const Key('panel-ships'),
            width: centerWidth,
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                child: ShipListAndSetupPanel(viewModel: _viewModel),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            key: const Key('panel-fleet'),
            child: TacticalBoardPanel(
              viewModel: _viewModel,
              isDefenseFleet: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileArena() {
    final tab = _viewModel.activeMobileTab;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: switch (tab) {
        'radar' => TacticalBoardPanel(
            key: const Key('panel-radar'),
            viewModel: _viewModel,
            isDefenseFleet: false,
          ),
        'ships' => ShipListAndSetupPanel(
            key: const Key('panel-ships'),
            viewModel: _viewModel,
          ),
        _ => TacticalBoardPanel(
            key: const Key('panel-fleet'),
            viewModel: _viewModel,
            isDefenseFleet: true,
            bottomFooter: _viewModel.engine.phase == GamePhase.setup
                ? FleetSetupQuickBar(viewModel: _viewModel)
                : null,
          ),
      },
    );
  }
}

class _GameBannerBar extends StatelessWidget {
  final GameViewModel viewModel;

  const _GameBannerBar({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 900;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 10 : 16,
        vertical: 4,
      ),
      child: Container(
        key: const Key('game-banner'),
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 10 : 12,
          vertical: isMobile ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: NotebookColors.postItYellow.withValues(alpha: 0.62),
          border: Border(
            bottom: BorderSide(
              color: NotebookColors.inkAmber.withValues(alpha: 0.4),
              width: 1.2,
            ),
          ),
        ),
        child: Text(
          viewModel.bannerMessage,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: NotebookTypography.body(
            size: isMobile ? 12.5 : 14,
            color: NotebookColors.inkGraphite,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
