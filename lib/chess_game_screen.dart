import 'package:chess/chess.dart' as chess_lib;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'advanced_chess_engine.dart';
import 'chess_board_view.dart';
import 'common_widgets.dart';
import 'difficulty.dart';
import 'history_screen.dart';
import 'save_store.dart';
import 'theme.dart';

class ChessGameScreen extends StatefulWidget {
  const ChessGameScreen({
    super.key,
    this.playerWhite = true,
    this.difficulty = Difficulty.medium,
    this.saved,
  });

  final bool playerWhite;
  final Difficulty difficulty;
  final Map<String, dynamic>? saved; // partie sauvegardée à reprendre

  @override
  State<ChessGameScreen> createState() => _ChessGameScreenState();
}

class _ChessGameScreenState extends State<ChessGameScreen> {
  final chess_lib.Chess _game = chess_lib.Chess();
  late Difficulty _difficulty;
  late bool _playerWhite;

  final List<String> _undoStack = []; // positions (FEN) avant chaque coup du joueur
  String? _selected;
  Set<String> _targets = {};
  Set<String> _hint = {};
  String? _lastFrom;
  String? _lastTo;
  int _moveId = 0;
  bool _aiThinking = false;
  bool _gameOver = false;
  String _status = '';

  chess_lib.Color get _me => _playerWhite ? chess_lib.Color.WHITE : chess_lib.Color.BLACK;
  String get _myName => _playerWhite ? 'Blancs' : 'Noirs';

  @override
  void initState() {
    super.initState();
    final s = widget.saved;
    if (s != null) {
      _playerWhite = s['playerWhite'] as bool;
      _difficulty = Difficulty.values[s['difficulty'] as int];
      _game.load(s['fen'] as String);
    } else {
      _playerWhite = widget.playerWhite;
      _difficulty = widget.difficulty;
    }
    _status = _turnStatus();
    // Si c'est à l'ordinateur de jouer (nouvelle partie en Noirs, ou reprise), il joue.
    if (_game.turn != _me && !_game.game_over) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _aiMove());
    }
  }

  String _turnStatus() => _game.in_check
      ? 'Échec ! À vous de jouer ($_myName)'
      : 'À vous de jouer ($_myName)';

  void _save() {
    if (_gameOver) return;
    SaveStore.save(SaveStore.chessKey, {
      'info': 'Échecs — ${_difficulty.label}, $_myName',
      'fen': _game.fen,
      'playerWhite': _playerWhite,
      'difficulty': _difficulty.index,
    });
  }

  void _onSquareTap(String sq) {
    if (_aiThinking || _gameOver || _game.turn != _me) return;

    if (_selected != null && _targets.contains(sq)) {
      _playHuman(_selected!, sq);
      return;
    }
    final piece = pieceAt(_game, sq);
    setState(() {
      if (piece != null && piece.color == _me) {
        HapticFeedback.selectionClick();
        _selected = sq;
        _targets = legalTargets(_game, sq).toSet();
      } else {
        _selected = null;
        _targets = {};
      }
    });
  }

  Future<void> _playHuman(String from, String to) async {
    _undoStack.add(_game.fen);
    tryMove(_game, from, to);
    HapticFeedback.lightImpact();
    setState(() {
      _selected = null;
      _targets = {};
      _hint = {};
      _lastFrom = from;
      _lastTo = to;
      _moveId++;
    });
    if (_checkGameOver()) return;
    _save();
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

    final String? best = await compute(computeBestMove, {
      'fen': _game.fen,
      'difficulty': _difficulty.index,
    });
    if (!mounted) return;

    setState(() {
      if (best != null) {
        final p = best.split('-');
        tryMove(_game, p[0], p[1]);
        _lastFrom = p[0];
        _lastTo = p[1];
        _moveId++;
      }
      _aiThinking = false;
      _status = _turnStatus();
    });
    HapticFeedback.lightImpact();
    if (!_checkGameOver()) _save();
  }

  Future<void> _getHint() async {
    if (_aiThinking || _gameOver || _game.turn != _me) return;
    setState(() => _status = "Recherche d'une suggestion...");
    final String? best = await compute(computeBestMove, {
      'fen': _game.fen,
      'difficulty': Difficulty.medium.index,
    });
    if (!mounted) return;
    setState(() {
      if (best == null) {
        _status = 'Aucun coup suggéré';
      } else {
        final p = best.split('-');
        _hint = {p[0], p[1]};
        _status = 'Suggestion : ${p[0]} → ${p[1]}';
      }
    });
  }

  void _undo() {
    if (_aiThinking || _gameOver || _undoStack.isEmpty) return;
    setState(() {
      _game.load(_undoStack.removeLast());
      _selected = null;
      _targets = {};
      _hint = {};
      _lastFrom = null;
      _lastTo = null;
      _status = _turnStatus();
    });
    _save();
  }

  bool _checkGameOver() {
    if (!_game.game_over) return false;
    _gameOver = true;
    final String result;
    if (_game.in_checkmate) {
      // Le joueur au trait est celui qui est mat.
      result = _game.turn == _me ? 'Défaite' : 'Victoire';
    } else {
      result = 'Égalité';
    }
    setState(() => _status = 'Partie terminée : $result');
    SaveStore.clear(SaveStore.chessKey);
    HistoryStore.add(HistoryStore.chessKey, 'Échecs (${_difficulty.label}, $_myName) — $result');
    // Attend la fin de l'animation avant d'afficher la boîte de dialogue.
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) showEndDialog(context, result, _resetNow);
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
    SaveStore.clear(SaveStore.chessKey);
    setState(() {
      _game.reset();
      _undoStack.clear();
      _selected = null;
      _targets = {};
      _hint = {};
      _lastFrom = null;
      _lastTo = null;
      _gameOver = false;
      _aiThinking = false;
      _status = 'À vous de jouer ($_myName)';
    });
    if (!_playerWhite) _aiMove();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Échecs — $_myName'),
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
                    _save();
                  },
          ),
          const SizedBox(width: 16),
        ],
      ),
      // SafeArea : garde les boutons au-dessus de la barre de navigation Android.
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ChessBoardView(
                    game: _game,
                    flipped: !_playerWhite,
                    selected: _selected,
                    targets: _targets,
                    highlights: _hint,
                    lastFrom: _lastFrom,
                    lastTo: _lastTo,
                    moveId: _moveId,
                    onTap: _onSquareTap,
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
