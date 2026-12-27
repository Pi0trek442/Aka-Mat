import 'package:flutter/material.dart';
import 'checkers_board_view.dart';
import 'checkers_engine.dart';
import 'common_widgets.dart';
import 'theme.dart';

int _sq(int r, int c) => r * 8 + c;

class CheckersStep {
  const CheckersStep({
    required this.text,
    required this.pieces,
    required this.targets,
  });
  final String text;
  final List<List<int>> pieces; // [ligne, colonne, valeur]
  final Set<int> targets; // cases d'arrivée attendues (toujours affichées en bleu)

  List<int> buildBoard() {
    final b = Checkers.emptyBoard();
    for (final p in pieces) {
      b[p[0] * 8 + p[1]] = p[2];
    }
    return b;
  }
}

class CheckersLesson {
  const CheckersLesson(this.title, this.description, this.icon, this.steps);
  final String title;
  final String description;
  final IconData icon;
  final List<CheckersStep> steps;
}

final List<CheckersLesson> checkersLessons = [
  CheckersLesson('Le déplacement du pion', 'Une case en diagonale vers l\'avant', Icons.arrow_upward, [
    CheckersStep(
      text: "Les pions se déplacent d'une case en diagonale vers l'avant, uniquement sur les cases foncées. Avance ton pion blanc vers une case bleue.",
      pieces: [[6, 3, 1]],
      targets: {_sq(5, 2), _sq(5, 4)},
    ),
  ]),
  CheckersLesson('La prise obligatoire', 'Sauter par-dessus un pion adverse', Icons.flash_on, [
    CheckersStep(
      text: "Pour prendre, saute par-dessus un pion adverse voisin vers la case vide juste derrière. La prise est OBLIGATOIRE : tu ne peux pas jouer un autre pion. Prends le pion noir.",
      pieces: [[5, 2, 1], [6, 5, 1], [4, 3, -1]],
      targets: {_sq(3, 4)},
    ),
  ]),
  CheckersLesson('La prise multiple', 'Enchaîner plusieurs prises', Icons.repeat, [
    CheckersStep(
      text: "Si, après une prise, tu peux encore prendre, tu dois continuer dans le même tour. Joue la prise : le pion enchaîne automatiquement jusqu'à la case bleue.",
      pieces: [[6, 1, 1], [5, 2, -1], [3, 4, -1]],
      targets: {_sq(2, 5)},
    ),
  ]),
  CheckersLesson('La prise en arrière', 'Les pions peuvent prendre en reculant', Icons.undo, [
    CheckersStep(
      text: "Règle française : un pion peut prendre vers l'arrière, même s'il ne peut pas se déplacer en arrière. Prends le pion noir situé derrière ton pion.",
      pieces: [[3, 4, 1], [4, 3, -1]],
      targets: {_sq(5, 2)},
    ),
  ]),
  CheckersLesson('La promotion en dame', 'Atteindre la dernière ligne', Icons.emoji_events, [
    CheckersStep(
      text: "Quand un pion atteint la dernière ligne adverse, il devient une dame (pion marqué d'une étoile). Amène ton pion sur la ligne du haut.",
      pieces: [[1, 2, 1]],
      targets: {_sq(0, 1), _sq(0, 3)},
    ),
  ]),
  CheckersLesson('Le déplacement de la dame', 'Diagonales, sur n\'importe quelle distance', Icons.star, [
    CheckersStep(
      text: "La dame se déplace en diagonale, d'autant de cases libres qu'elle veut, dans tous les sens. Déplace-la jusqu'à la case bleue.",
      pieces: [[5, 2, 2]],
      targets: {_sq(1, 6)},
    ),
  ]),
  CheckersLesson('La prise par la dame', 'Prendre à distance', Icons.gps_fixed, [
    CheckersStep(
      text: "La dame peut prendre un pion à distance, puis se poser sur n'importe quelle case libre derrière lui. Prends le pion noir avec ta dame.",
      pieces: [[7, 0, 2], [4, 3, -1]],
      targets: {_sq(3, 4), _sq(2, 5), _sq(1, 6), _sq(0, 7)},
    ),
  ]),
];

class CheckersTrainingScreen extends StatelessWidget {
  const CheckersTrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LessonListScreen(
      title: 'Entraînement — Dames',
      lessons: [
        for (final l in checkersLessons) LessonSummary(l.title, l.description, l.icon),
      ],
      onOpen: (i) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CheckersLessonScreen(lesson: checkersLessons[i])),
      ),
    );
  }
}

class CheckersLessonScreen extends StatefulWidget {
  const CheckersLessonScreen({super.key, required this.lesson});
  final CheckersLesson lesson;

  @override
  State<CheckersLessonScreen> createState() => _CheckersLessonScreenState();
}

class _CheckersLessonScreenState extends State<CheckersLessonScreen> {
  int _stepIndex = 0;
  List<int> _board = [];
  List<CMove> _legal = [];
  int? _selected;
  Set<int> _targets = {};
  bool _stepDone = false;
  bool _busy = false;
  String? _feedback;
  int? _lastFrom;
  int? _lastTo;
  List<int>? _lastPath;
  int _moveId = 0;
  int _token = 0;

  CheckersStep get _step => widget.lesson.steps[_stepIndex];
  bool get _isLast => _stepIndex == widget.lesson.steps.length - 1;

  @override
  void initState() {
    super.initState();
    _loadStep();
  }

  void _loadStep({String? feedback}) {
    _token++;
    _board = _step.buildBoard();
    _legal = Checkers.legalMoves(_board, 1);
    _selected = null;
    _targets = {};
    _stepDone = false;
    _busy = false;
    _feedback = feedback;
    _lastFrom = null;
    _lastTo = null;
    _lastPath = null;
  }

  void _onTap(int i) {
    if (_stepDone || _busy) return;
    if (_selected != null && _targets.contains(i)) {
      _play(_selected!, i);
      return;
    }
    final starts = _legal.map((m) => m.from).toSet();
    setState(() {
      if (starts.contains(i)) {
        _selected = i;
        _targets = _legal.where((m) => m.from == i).map((m) => m.to).toSet();
      } else {
        _selected = null;
        _targets = {};
      }
      _feedback = null;
    });
  }

  Future<void> _play(int from, int to) async {
    final move = _legal.firstWhere((m) => m.from == from && m.to == to);
    final ok = _step.targets.contains(to);
    final token = _token;
    setState(() {
      Checkers.applyMove(_board, move);
      _selected = null;
      _targets = {};
      _lastFrom = from;
      _lastTo = to;
      _lastPath = move.path;
      _moveId++;
      _stepDone = ok;
      _busy = !ok;
      _feedback = ok
          ? "Bravo, c'est exact !"
          : "Ce n'est pas la case demandée...";
    });
    if (!ok) {
      // On laisse voir le coup, puis on remet la position de départ.
      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted || token != _token) return;
      setState(() => _loadStep(feedback: 'Position remise : réessaie !'));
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
                  child: CheckersBoardView(
                    board: _board,
                    selected: _selected,
                    targets: _targets,
                    highlights: _stepDone ? const <int>{} : _step.targets,
                    lastFrom: _lastFrom,
                    lastTo: _lastTo,
                    lastPath: _lastPath,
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
