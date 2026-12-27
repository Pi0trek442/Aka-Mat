import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'checkers_board_view.dart';
import 'checkers_engine.dart';
import 'common_widgets.dart';
import 'difficulty.dart';
import 'history_screen.dart';
import 'save_store.dart';
import 'theme.dart';

class _CkSnap {
  _CkSnap(this.board, this.quiet);
  final List<int> board;
  final int quiet;
}

class CheckersGameScreen extends StatefulWidget {
  const CheckersGameScreen({
    super.key,
    this.playerWhite = true,
    this.difficulty = Difficulty.medium,
    this.saved,
  });

  final bool playerWhite;
  final Difficulty difficulty;
  final Map<String, dynamic>? saved; // partie sauvegardée à reprendre

  @override
  State<CheckersGameScreen> createState() => _CheckersGameScreenState();
}

class _CheckersGameScreenState extends State<CheckersGameScreen> {
  List<int> _board = Checkers.initialBoard();
  List<CMove> _legal = [];
  late Difficulty _difficulty;
  late bool _playerWhite;
  final List<_CkSnap> _undoStack = [];
  int? _selected;
  Set<int> _targets = {};
  Set<int> _hint = {};
  int? _lastFrom;
  int? _lastTo;
  List<int>? _lastPath;
  int _moveId = 0;
  bool _aiThinking = false;
  bool _gameOver = false;
  int _quietPlies = 0; // demi-coups sans prise ni mouvement de pion
  String _status = '';

  int get _me => _playerWhite ? 1 : -1; // 1 = blancs, -1 = noirs
  String get _myName => _playerWhite ? 'Blancs' : 'Noirs';

  @override
  void initState() {
    super.initState();
    final s = widget.saved;
    int turn = 1; // les blancs commencent
    if (s != null) {
      _playerWhite = s['playerWhite'] as bool;
      _difficulty = Difficulty.values[s['difficulty'] as int];
      _board = SaveStore.ints(s['board']);
      _quietPlies = s['quiet'] as int;
      turn = s['turn'] as int;
    } else {
      _playerWhite = widget.playerWhite;
      _difficulty = widget.difficulty;
    }
    _legal = Checkers.legalMoves(_board, _me);
    _status = _turnStatus();
    if (turn == -_me) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _aiMove());
    }
  }

  String _turnStatus() => (_legal.isNotEmpty && _legal.first.isCapture)
      ? 'Prise obligatoire !'
      : 'À vous de jouer ($_myName)';

  void _save(int turn) {
    if (_gameOver) return;
    SaveStore.save(SaveStore.checkersKey, {
      'info': 'Dames — ${_difficulty.label}, $_myName',
      'board': _board,
      'turn': turn,
      'playerWhite': _playerWhite,
      'difficulty': _difficulty.index,
      'quiet': _quietPlies,
    });
  }

  void _apply(CMove m) {
    final wasKing = _board[m.from].abs() == 2;
    Checkers.applyMove(_board, m);
    _lastFrom = m.from;
    _lastTo = m.to;
    _lastPath = m.path;
    _moveId++;
    if (m.isCapture || !wasKing) {
      _quietPlies = 0;
    } else {
      _quietPlies++;
    }
  }

  void _onTap(int i) {
    if (_aiThinking || _gameOver) return;
    if (_selected != null && _targets.contains(i)) {
      _playHuman(_selected!, i);
      return;
    }
    final starts = _legal.map((m) => m.from).toSet();
    setState(() {
      if (starts.contains(i)) {
        HapticFeedback.selectionClick();
        _selected = i;
        _targets = _legal.where((m) => m.from == i).map((m) => m.to).toSet();
      } else {
        _selected = null;
        _targets = {};
      }
    });
  }

  Future<void> _playHuman(int from, int to) async {
    final move = _legal.firstWhere((m) => m.from == from && m.to == to);
    _undoStack.add(_CkSnap(List<int>.of(_board), _quietPlies));
    HapticFeedback.lightImpact();
    setState(() {
      _apply(move);
      _selected = null;
      _targets = {};
      _hint = {};
    });
    if (_endIfOver(-_me)) return;
    _save(-_me);
    await _aiMove();
  }

  Future<void> _aiMove() async {
    setState(() {
      _aiThinking = true;
      _status = "L'ordinateur réfléchit...";
    });

    // Laisse le temps de voir le coup du joueur avant la réponse.
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final int idx = await compute(computeCheckersMove, {
      'board': List<int>.of(_board),
      'side': -_me,
      'difficulty': _difficulty.index,
    });
    if (!mounted) return;

    final moves = Checkers.legalMoves(_board, -_me);
    setState(() {
      if (idx >= 0 && idx < moves.length) _apply(moves[idx]);
      _legal = Checkers.legalMoves(_board, _me);
      _aiThinking = false;
      _status = _turnStatus();
    });
    HapticFeedback.lightImpact();
    if (!_endIfOver(_me)) _save(_me);
  }

  Future<void> _getHint() async {
    if (_aiThinking || _gameOver || _legal.isEmpty) return;
    setState(() => _status = "Recherche d'une suggestion...");
    final int idx = await compute(computeCheckersMove, {
      'board': List<int>.of(_board),
      'side': _me,
      'difficulty': Difficulty.medium.index,
    });
    if (!mounted) return;
    setState(() {
      if (idx >= 0 && idx < _legal.length) {
        _hint = {_legal[idx].from, _legal[idx].to};
        _status = 'Suggestion : voir les cases en bleu';
      } else {
        _status = 'Aucun coup suggéré';
      }
    });
  }

  void _undo() {
    if (_aiThinking || _gameOver || _undoStack.isEmpty) return;
    final snap = _undoStack.removeLast();
    setState(() {
      _board = List<int>.of(snap.board);
      _quietPlies = snap.quiet;
      _legal = Checkers.legalMoves(_board, _me);
      _selected = null;
      _targets = {};
      _hint = {};
      _lastFrom = null;
      _lastTo = null;
      _lastPath = null;
      _status = _turnStatus();
    });
    _save(_me);
  }

  bool _endIfOver(int sideToMove) {
    final moves = Checkers.legalMoves(_board, sideToMove);
    String? result;
    if (moves.isEmpty) {
      result = sideToMove == _me ? 'Défaite' : 'Victoire';
    } else if (_quietPlies >= 50) {
      result = 'Égalité';
    }
    if (result == null) return false;
    _gameOver = true;
    final String res = result;
    setState(() => _status = 'Partie terminée : $res');
    SaveStore.clear(SaveStore.checkersKey);
    HistoryStore.add(HistoryStore.checkersKey, 'Dames (${_difficulty.label}, $_myName) — $res');
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) showEndDialog(context, res, _resetNow);
    });
    return true;
  }

  Future<void> _restart() async {
    if (!_gameOver) {
      final ok = await confirmDialog(context, 'Recommencer la partie ?',
          message: 'La partie en cours sera perdue.');
      if (!ok || !mounted) return;
    }
    _resetNow();
  }

  void _resetNow() {
    SaveStore.clear(SaveStore.checkersKey);
    setState(() {
      _board = Checkers.initialBoard();
      _legal = Checkers.legalMoves(_board, _me);
      _undoStack.clear();
      _selected = null;
      _targets = {};
      _hint = {};
      _lastFrom = null;
      _lastTo = null;
      _lastPath = null;
      _gameOver = false;
      _aiThinking = false;
      _quietPlies = 0;
      _status = 'À vous de jouer ($_myName)';
    });
    if (!_playerWhite) _aiMove();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dames — $_myName'),
        actions: [
          DropdownButton<Difficulty>(
            value: _difficulty,
            dropdownColor: AppTheme.primaryDark,
            underline: const SizedBox(),
            items: Difficulty.values
                .map((d) => DropdownMenuItem(
                      value: d,
                      child: Text(d.label.toUpperCase(), style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
            onChanged: _aiThinking
                ? null
                : (v) {
                    setState(() => _difficulty = v!);
                    _save(_me);
                  },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CheckersBoardView(
                    board: _board,
                    flipped: !_playerWhite,
                    selected: _selected,
                    targets: _targets,
                    highlights: _hint,
                    lastFrom: _lastFrom,
                    lastTo: _lastTo,
                    lastPath: _lastPath,
                    moveId: _moveId,
                    onTap: _onTap,
                  ),
                ),
              ),
            ),
            InfoBanner(_status),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: ToolButton(
                      icon: Icons.lightbulb_outline,
                      label: 'Indice',
                      onPressed: _aiThinking || _gameOver ? null : _getHint,
                    ),
                  ),
                  Expanded(
                    child: ToolButton(
                      icon: Icons.undo,
                      label: 'Annuler',
                      onPressed: _aiThinking || _gameOver || _undoStack.isEmpty ? null : _undo,
                    ),
                  ),
                  Expanded(
                    child: ToolButton(
                      icon: Icons.refresh,
                      label: 'Rejouer',
                      onPressed: _aiThinking ? null : _restart,
                    ),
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
