import 'package:flutter/material.dart';

import 'data/match_history_repository.dart';
import 'ui/screens/battleship_screen.dart';
import 'ui/theme/notebook_theme.dart';
import 'view_models/game_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AmiralBattiApp());
}

class AmiralBattiApp extends StatelessWidget {
  final GameViewModel? viewModel;
  final MatchHistoryRepository? matchHistoryRepository;

  const AmiralBattiApp({
    super.key,
    this.viewModel,
    this.matchHistoryRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amiral Battı | Kareli Defter',
      debugShowCheckedModeBanner: false,
      theme: buildNotebookTheme(),
      home: BattleshipScreen(
        viewModel: viewModel,
        matchHistoryRepository: matchHistoryRepository,
      ),
    );
  }
}
