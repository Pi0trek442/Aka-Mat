// ignore_for_file: prefer_const_constructors
import 'package:chess/chess.dart' as chess_lib;
import 'package:flutter/material.dart';
import 'chess_board_view.dart';
import 'common_widgets.dart';
import 'theme.dart';

class ChessStep {
  const ChessStep({
    required this.fen,
    required this.text,
    required this.targets,
    this.mate = false,
  });
  final String fen;
  final String text;
  final Set<String> targets; // cases d'arrivée acceptées (et affichées en indice)
  final bool mate; // réussi aussi si le coup donne échec et mat
}

class ChessLesson {
  const ChessLesson(this.title, this.description, this.icon, this.steps);
  final String title;
  final String description;
  final IconData icon;
  final List<ChessStep> steps;
}

final List<ChessLesson> chessLessons = [
  ChessLesson('Le pion', 'Avance, capture en diagonale', Icons.arrow_upward, [
    const ChessStep(
      fen: '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1',
      text: "Le pion avance tout droit d'une case. Depuis sa case de départ, il peut avancer de deux cases. Avance le pion de e2 à e4.",
      targets: {'e4'},
    ),
    const ChessStep(
      fen: '4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1',
      text: 'Le pion capture en diagonale, jamais tout droit. Capture le pion noir en d5.',
      targets: {'d5'},
    ),
  ]),
  ChessLesson('La tour', 'Lignes droites', Icons.view_week, [
    const ChessStep(
      fen: '4k3/8/8/8/3R4/8/8/4K3 w - - 0 1',
      text: 'La tour se déplace en ligne droite, horizontalement ou verticalement. Déplace-la de d4 à a4.',
      targets: {'a4'},
    ),
    const ChessStep(
      fen: '4k3/8/8/8/3R2p1/8/8/4K3 w - - 0 1',
      text: 'La tour capture comme elle se déplace. Capture le pion noir en g4.',
      targets: {'g4'},
    ),
  ]),
  ChessLesson('Le fou', 'Diagonales', Icons.close, [
    const ChessStep(
      fen: '4k3/8/8/8/3B4/8/8/4K3 w - - 0 1',
      text: 'Le fou se déplace en diagonale, et reste toujours sur la même couleur de case. Déplace-le de d4 à g7.',
      targets: {'g7'},
    ),
    const ChessStep(
      fen: '4k3/8/1p6/8/3B4/8/8/4K3 w - - 0 1',
      text: 'Capture le pion noir en b6 avec ton fou.',
      targets: {'b6'},
    ),
  ]),
  ChessLesson('La dame', 'Tour + fou', Icons.star, [
    const ChessStep(
      fen: '4k3/8/8/8/3Q4/8/8/4K3 w - - 0 1',
      text: 'La dame est la pièce la plus puissante : elle combine la tour et le fou. Déplace-la de d4 à a7.',
      targets: {'a7'},
    ),
    const ChessStep(
      fen: '4k3/8/8/8/p2Q4/8/8/4K3 w - - 0 1',
      text: 'Capture le pion noir en a4 avec ta dame.',
      targets: {'a4'},
    ),
  ]),
  ChessLesson('Le roi', "Une case dans toutes les directions", Icons.workspace_premium, [
    const ChessStep(
      fen: '4k3/8/8/8/8/8/8/4K3 w - - 0 1',
      text: "Le roi se déplace d'une seule case, dans toutes les directions. Avance-le vers l'avant (d2, e2 ou f2).",
      targets: {'d2', 'e2', 'f2'},
    ),
  ]),
  ChessLesson('Le cavalier', 'Saute en L', Icons.turn_right, [
    const ChessStep(
      fen: '4k3/8/8/8/3N4/8/8/4K3 w - - 0 1',
      text: 'Le cavalier se déplace en « L » : deux cases dans une direction, puis une sur le côté. Il peut sauter par-dessus les pièces. Va de d4 à e6.',
      targets: {'e6'},
    ),
    const ChessStep(
      fen: '4k3/8/8/5p2/3N4/8/8/4K3 w - - 0 1',
      text: 'Capture le pion noir en f5 avec ton cavalier.',
      targets: {'f5'},
    ),
  ]),
  ChessLesson('Le roque', 'Roi et tour ensemble', Icons.swap_horiz, [
    const ChessStep(
      fen: '4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1',
      text: 'Le roque : le roi se déplace de deux cases vers une tour, et la tour passe de l\'autre côté. Joue le petit roque en déplaçant le roi en g1.',
      targets: {'g1'},
    ),
    const ChessStep(
      fen: '4k3/8/8/8/8/8/8/R3K2R w KQ - 0 1',
      text: 'Maintenant le grand roque (côté dame) : déplace le roi en c1.',
      targets: {'c1'},
    ),
  ]),
  ChessLesson('Échec et mat en 1 coup', 'Trouve le coup gagnant', Icons.emoji_events, [
    const ChessStep(
      fen: '6k1/5ppp/8/8/8/8/8/R3K3 w - - 0 1',
      text: "Le roi noir est coincé derrière ses pions. Trouve le coup qui met le roi en échec et mat !",
      targets: {'a8'},
      mate: true,
    ),
    const ChessStep(
      fen: 'k7/8/1K6/8/8/8/8/7Q w - - 0 1',
      text: 'Ton roi et ta dame travaillent ensemble. Trouve le mat en 1 coup !',
      targets: {'h8'},
      mate: true,
    ),
  ]),
];

class ChessTrainingScreen extends StatelessWidget {
  const ChessTrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LessonListScreen(
      title: 'Entraînement — Échecs',
      lessons: [
        for (final l in chessLessons) LessonSummary(l.title, l.description, l.icon),
      ],
      onOpen: (i) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChessLessonScreen(lesson: chessLessons[i])),
      ),
    );
  }
}

class ChessLessonScreen extends StatefulWidget {
  const ChessLessonScreen({super.key, required this.lesson});
  final ChessLesson lesson;

  @override
  State<ChessLessonScreen> createState() => _ChessLessonScreenState();
}

class _ChessLessonScreenState extends State<ChessLessonScreen> {
  final chess_lib.Chess _game = chess_lib.Chess();
  int _stepIndex = 0;
  String? _selected;
  Set<String> _targets = {};
  bool _showHint = false;
  bool _stepDone = false;
  bool _busy = false; // un coup erroné est affiché avant d'être annulé
  String? _feedback;
  String? _lastFrom;
  String? _lastTo;
  int _moveId = 0;
  int _token = 0;

  ChessStep get _step => widget.lesson.steps[_stepIndex];
  bool get _isLast => _stepIndex == widget.lesson.steps.length - 1;

  @override
  void initState() {
    super.initState();
    _loadStep();
  }

  void _loadStep() {
    _token++;
    _game.load(_step.fen);
    _selected = null;
    _targets = {};
    _showHint = false;
    _stepDone = false;
    _busy = false;
    _feedback = null;
    _lastFrom = null;
    _lastTo = null;
  }

  void _onTap(String sq) {
    if (_stepDone || _busy) return;
    if (_selected != null && _targets.contains(sq)) {
      _play(_selected!, sq);
      return;
    }
    final piece = pieceAt(_game, sq);
    setState(() {
      if (piece != null && piece.color == chess_lib.Color.WHITE) {
        _selected = sq;
        _targets = legalTargets(_game, sq).toSet();
      } else {
        _selected = null;
        _targets = {};
      }
      _feedback = null;
    });
  }

  Future<void> _play(String from, String to) async {
    tryMove(_game, from, to);
    final ok = _step.targets.contains(to) || (_step.mate && _game.in_checkmate);
    final token = _token;
    setState(() {
      _selected = null;
      _targets = {};
      _lastFrom = from;
      _lastTo = to;
      _moveId++;
      _stepDone = ok;
      _busy = !ok;
      _feedback = ok
          ? "Bravo, c'est exact !"
          : "Ce coup est légal, mais ce n'est pas celui demandé...";
    });
    if (!ok) {
      // On laisse voir le coup, puis on l'annule.
      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted || token != _token) return;
      _game.undo_move();
      setState(() {
        _busy = false;
        _lastFrom = null;
        _lastTo = null;
        _feedback = 'Coup annulé : réessaie !';
      });
    }
  }

  void _next() {
    if (_isLast) {
      Navigator.pop(context);
    } else {
      setState(() {
        _stepIndex++;
        _loadStep();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('Étape ${_stepIndex + 1}/${widget.lesson.steps.length}'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(_step.text, style: const TextStyle(fontSize: 15)),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ChessBoardView(
                    game: _game,
                    selected: _selected,
                    targets: _targets,
                    highlights: _showHint ? _step.targets : const <String>{},
                    lastFrom: _lastFrom,
                    lastTo: _lastTo,
                    moveId: _moveId,
                    onTap: _onTap,
                  ),
                ),
              ),
            ),
            if (_feedback != null)
              InfoBanner(_feedback!,
                  color: _stepDone ? Colors.greenAccent : Colors.orangeAccent),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton.icon(
                    onPressed: _stepDone ? null : () => setState(() => _showHint = true),
                    icon: const Icon(Icons.lightbulb_outline),
                    label: const Text('Indice'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => setState(_loadStep),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recommencer'),
                  ),
                  ElevatedButton(
                    onPressed: _stepDone ? _next : null,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGold,
                        foregroundColor: Colors.black),
                    child: Text(_isLast ? 'Terminer' : 'Suivant'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
