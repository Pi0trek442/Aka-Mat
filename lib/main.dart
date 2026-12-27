import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'checkers_game_screen.dart';
import 'checkers_training_screen.dart';
import 'chess_game_screen.dart';
import 'chess_training_screen.dart';
import 'common_widgets.dart';
import 'game_menu_screen.dart';
import 'history_screen.dart';
import 'save_store.dart';
import 'sudoku_game_screen.dart';
import 'sudoku_help_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Mode portrait uniquement : plateaux et grille de sudoku conçus pour cela.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const AkaMatApp());
}

class AkaMatApp extends StatelessWidget {
  const AkaMatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aka & Mat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, bool> _inProgress = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final m = <String, bool>{};
    for (final k in [SaveStore.chessKey, SaveStore.checkersKey, SaveStore.sudokuKey]) {
      m[k] = (await SaveStore.load(k)) != null;
    }
    if (!mounted) return;
    setState(() => _inProgress = m);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _refresh();
  }

  Widget _gameCard(IconData icon, String title, String subtitle, String saveKey, Widget menu) {
    final inProgress = _inProgress[saveKey] ?? false;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: inProgress
            ? const BorderSide(color: AppTheme.accentGold, width: 2)
            : BorderSide.none,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Icon(icon, size: 36, color: AppTheme.accentGold),
        title: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        subtitle: Text(inProgress ? 'Partie en cours — touchez pour reprendre' : subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(menu),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/chess.jpg',
                      height: 110,
                      width: 110,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => const Icon(
                        Icons.extension,
                        size: 80,
                        color: AppTheme.accentGold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Aka & Mat',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accentGold,
                  ),
                ),
                const SizedBox(height: 28),
                _gameCard(
                  Icons.sports_esports,
                  'Échecs',
                  'Contre l\'ordinateur, trois niveaux, leçons',
                  SaveStore.chessKey,
                  GameMenuScreen(
                    title: 'Échecs',
                    icon: Icons.sports_esports,
                    saveKey: SaveStore.chessKey,
                    onNew: (ctx) async {
                      final o = await askNewGame(ctx, chooseSide: true);
                      if (o == null) return null;
                      return ChessGameScreen(
                          playerWhite: o.playerWhite, difficulty: o.difficulty);
                    },
                    onContinue: (save) => ChessGameScreen(saved: save),
                    trainBuilder: () => const ChessTrainingScreen(),
                  ),
                ),
                _gameCard(
                  Icons.circle,
                  'Dames',
                  'Règles françaises, trois niveaux, leçons',
                  SaveStore.checkersKey,
                  GameMenuScreen(
                    title: 'Dames',
                    icon: Icons.circle,
                    saveKey: SaveStore.checkersKey,
                    onNew: (ctx) async {
                      final o = await askNewGame(ctx, chooseSide: true);
                      if (o == null) return null;
                      return CheckersGameScreen(
                          playerWhite: o.playerWhite, difficulty: o.difficulty);
                    },
                    onContinue: (save) => CheckersGameScreen(saved: save),
                    trainBuilder: () => const CheckersTrainingScreen(),
                  ),
                ),
                _gameCard(
                  Icons.grid_on,
                  'Sudoku',
                  'Grilles uniques, trois niveaux, notes et indices',
                  SaveStore.sudokuKey,
                  GameMenuScreen(
                    title: 'Sudoku',
                    icon: Icons.grid_on,
                    saveKey: SaveStore.sudokuKey,
                    onNew: (ctx) async {
                      final o = await askNewGame(ctx,
                          chooseSide: false, title: 'Nouvelle grille');
                      if (o == null) return null;
                      return SudokuGameScreen(difficulty: o.difficulty);
                    },
                    onContinue: (save) => SudokuGameScreen(saved: save),
                    trainBuilder: () => const SudokuHelpScreen(),
                    trainTitle: 'Règles et astuces',
                    trainSubtitle: 'Comprendre le sudoku et progresser',
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => _open(const HistoryScreen()),
                  icon: const Icon(Icons.history),
                  label: const Text('Historique'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
