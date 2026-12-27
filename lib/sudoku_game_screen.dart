import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'common_widgets.dart';
import 'difficulty.dart';
import 'history_screen.dart';
import 'save_store.dart';
import 'sudoku_engine.dart';
import 'theme.dart';

class _Snap {
  _Snap(this.values, this.notes);
  final List<int> values;
  final List<int> notes;
}

class SudokuGameScreen extends StatefulWidget {
  const SudokuGameScreen({
    super.key,
    this.difficulty = Difficulty.medium,
    this.saved,
  });

  final Difficulty difficulty;
  final Map<String, dynamic>? saved; // partie sauvegardée à reprendre

  @override
  State<SudokuGameScreen> createState() => _SudokuGameScreenState();
}

class _SudokuGameScreenState extends State<SudokuGameScreen> with WidgetsBindingObserver {
  bool _loading = true;
  late Difficulty _difficulty;
  List<int> _puzzle = List<int>.filled(81, 0);
  List<int> _solution = List<int>.filled(81, 0);
  List<int> _values = List<int>.filled(81, 0);
  List<int> _notes = List<int>.filled(81, 0); // masque de bits : bit n = note du chiffre n
  int? _selected;
  bool _noteMode = false;
  bool _autoCheck = true;
  bool _finished = false;
  int _elapsed = 0;
  int _hints = 0;
  int _mistakes = 0;
  Timer? _timer;
  final List<_Snap> _undo = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final s = widget.saved;
    _difficulty = widget.difficulty;
    if (s != null) {
      _difficulty = Difficulty.values[s['difficulty'] as int];
      _puzzle = SaveStore.ints(s['puzzle']);
      _solution = SaveStore.ints(s['solution']);
      _values = SaveStore.ints(s['values']);
      _notes = SaveStore.ints(s['notes']);
      _elapsed = s['elapsed'] as int;
      _hints = s['hints'] as int;
      _mistakes = s['mistakes'] as int;
      _autoCheck = s['autoCheck'] as bool;
      _loading = false;
      _startTimer();
    } else {
      // Génération lancée après le premier affichage (écran de chargement).
      WidgetsBinding.instance.addPostFrameCallback((_) => _newGame(_difficulty));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _save();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_finished && !_loading) _startTimer();
    } else {
      // L'app passe en arrière-plan : on arrête le chrono et on sauvegarde.
      _timer?.cancel();
      _save();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_finished && !_loading && mounted) setState(() => _elapsed++);
    });
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  void _save() {
    if (_finished || _loading) return;
    SaveStore.save(SaveStore.sudokuKey, {
      'info': 'Sudoku — ${_difficulty.label} · ${_fmt(_elapsed)}',
      'difficulty': _difficulty.index,
      'puzzle': _puzzle,
      'solution': _solution,
      'values': _values,
      'notes': _notes,
      'elapsed': _elapsed,
      'hints': _hints,
      'mistakes': _mistakes,
      'autoCheck': _autoCheck,
    });
  }

  Future<void> _newGame(Difficulty d) async {
    _timer?.cancel();
    setState(() {
      _loading = true;
      _difficulty = d;
    });
    final r = await compute(generateSudoku, d.index);
    if (!mounted) return;
    final puzzle = List<int>.from(r['puzzle'] as List);
    setState(() {
      _puzzle = puzzle;
      _solution = List<int>.from(r['solution'] as List);
      _values = List<int>.of(puzzle);
      _notes = List<int>.filled(81, 0);
      _selected = null;
      _noteMode = false;
      _finished = false;
      _elapsed = 0;
      _hints = 0;
      _mistakes = 0;
      _undo.clear();
      _loading = false;
    });
    _startTimer();
    _save();
  }

  bool _hasProgress() {
    for (int i = 0; i < 81; i++) {
      if (_values[i] != _puzzle[i] || _notes[i] != 0) return true;
    }
    return false;
  }

  Future<void> _confirmNew(Difficulty d) async {
    if (!_finished && _hasProgress()) {
      final ok = await confirmDialog(context, 'Nouvelle grille ?',
          message: 'La grille en cours sera perdue.');
      if (!ok || !mounted) return;
    }
    _newGame(d);
  }

  bool _isGiven(int i) => _puzzle[i] != 0;

  bool _peer(int a, int b) {
    final ra = a ~/ 9, ca = a % 9, rb = b ~/ 9, cb = b % 9;
    return ra == rb || ca == cb || (ra ~/ 3 == rb ~/ 3 && ca ~/ 3 == cb ~/ 3);
  }

  void _pushUndo() {
    _undo.add(_Snap(List<int>.of(_values), List<int>.of(_notes)));
    if (_undo.length > 100) _undo.removeAt(0);
  }

  void _clearPeerNotes(int s, int n) {
    for (int i = 0; i < 81; i++) {
      if (_peer(i, s)) _notes[i] &= ~(1 << n);
    }
  }

  void _inputNumber(int n) {
    final s = _selected;
    if (s == null || _isGiven(s) || _finished) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_noteMode) {
        if (_values[s] != 0) return;
        _pushUndo();
        _notes[s] ^= (1 << n);
      } else {
        if (_values[s] == n) return;
        _pushUndo();
        _values[s] = n;
        _notes[s] = 0;
        if (n != _solution[s]) {
          _mistakes++;
        } else {
          _clearPeerNotes(s, n);
        }
      }
    });
    _afterChange();
  }

  void _erase() {
    final s = _selected;
    if (s == null || _isGiven(s) || _finished) return;
    if (_values[s] == 0 && _notes[s] == 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pushUndo();
      _values[s] = 0;
      _notes[s] = 0;
    });
    _afterChange();
  }

  void _undoMove() {
    if (_undo.isEmpty || _finished) return;
    final snap = _undo.removeLast();
    setState(() {
      _values = snap.values;
      _notes = snap.notes;
    });
    _save();
  }

  void _giveHint() {
    if (_finished) return;
    final wrong = <int>[
      for (int i = 0; i < 81; i++)
        if (_values[i] != _solution[i]) i
    ];
    if (wrong.isEmpty) return;
    final s = _selected;
    final target = (s != null && wrong.contains(s)) ? s : wrong[DateTime.now().microsecond % wrong.length];
    HapticFeedback.mediumImpact();
    setState(() {
      _pushUndo();
      _values[target] = _solution[target];
      _notes[target] = 0;
      _clearPeerNotes(target, _solution[target]);
      _hints++;
      _selected = target;
    });
    _afterChange();
  }

  void _afterChange() {
    for (int i = 0; i < 81; i++) {
      if (_values[i] != _solution[i]) {
        _save();
        return;
      }
    }
    _finish();
  }

  void _finish() {
    _timer?.cancel();
    setState(() => _finished = true);
    SaveStore.clear(SaveStore.sudokuKey);
    HistoryStore.add(
      HistoryStore.sudokuKey,
      'Sudoku (${_difficulty.label}) — terminé en ${_fmt(_elapsed)}, '
      '$_mistakes erreur(s), $_hints indice(s)',
    );
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Grille terminée !'),
          content: Text('Temps : ${_fmt(_elapsed)}\nErreurs : $_mistakes\nIndices : $_hints'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _newGame(_difficulty);
              },
              child: const Text('Nouvelle grille'),
            ),
          ],
        ),
      );
    });
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Sudoku — ${_difficulty.label}'),
        actions: [
          Center(
            child: Text(_fmt(_elapsed),
                style: const TextStyle(fontSize: 16)),
          ),
          IconButton(
            tooltip: 'Afficher les erreurs',
            icon: Icon(_autoCheck ? Icons.spellcheck : Icons.visibility_off_outlined),
            color: _autoCheck ? AppTheme.accentGold : Colors.white54,
            onPressed: () {
              setState(() => _autoCheck = !_autoCheck);
              _save();
            },
          ),
          PopupMenuButton<Difficulty>(
            tooltip: 'Nouvelle grille',
            icon: const Icon(Icons.add_circle_outline),
            onSelected: _confirmNew,
            itemBuilder: (_) => [
              for (final d in Difficulty.values)
                PopupMenuItem(value: d, child: Text('Nouvelle grille — ${d.label}')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppTheme.accentGold),
                    SizedBox(height: 16),
                    Text('Génération de la grille...'),
                  ],
                ),
              )
            : _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    final counts = List<int>.filled(10, 0);
    for (final v in _values) {
      if (v != 0) counts[v]++;
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_autoCheck ? 'Erreurs : $_mistakes' : 'Vérification désactivée',
                  style: const TextStyle(color: Colors.white70)),
              Text('Indices : $_hints', style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _buildGrid(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: ToolButton(
                  icon: Icons.undo,
                  label: 'Annuler',
                  onPressed: _undo.isEmpty ? null : _undoMove,
                ),
              ),
              Expanded(
                child: ToolButton(
                  icon: Icons.backspace_outlined,
                  label: 'Effacer',
                  onPressed: _erase,
                ),
              ),
              Expanded(
                child: ToolButton(
                  icon: Icons.edit_outlined,
                  label: _noteMode ? 'Notes : OUI' : 'Notes : non',
                  active: _noteMode,
                  onPressed: () => setState(() => _noteMode = !_noteMode),
                ),
              ),
              Expanded(
                child: ToolButton(
                  icon: Icons.lightbulb_outline,
                  label: 'Indice',
                  onPressed: _giveHint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
          child: Row(
            children: [for (int n = 1; n <= 9; n++) _padButton(n, counts[n])],
          ),
        ),
      ],
    );
  }

  Widget _padButton(int n, int count) {
    final remaining = 9 - count;
    final enabled = remaining > 0 && !_finished;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: !enabled
              ? Colors.white10
              : (_noteMode
                  ? Colors.white12
                  : AppTheme.accentGold.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: enabled ? () => _inputNumber(n) : null,
            child: SizedBox(
              height: 60,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$n',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: enabled ? AppTheme.accentGold : Colors.white24,
                      )),
                  Text(remaining > 0 ? '$remaining' : '',
                      style: const TextStyle(fontSize: 10, color: Colors.white54)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGrid() {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.white70, width: 2.5)),
        child: LayoutBuilder(
          builder: (context, cons) {
            final cell = cons.maxWidth / 9;
            return Column(
              children: [
                for (int r = 0; r < 9; r++)
                  Expanded(
                    child: Row(
                      children: [
                        for (int c = 0; c < 9; c++)
                          Expanded(child: _buildCell(r * 9 + c, cell)),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCell(int i, double cell) {
    final r = i ~/ 9;
    final c = i % 9;
    final v = _values[i];
    final given = _isGiven(i);
    final sel = _selected;

    Color bg = const Color(0xFF2B2D42);
    if (sel != null) {
      if (i == sel) {
        bg = AppTheme.accentGold.withValues(alpha: 0.45);
      } else if (v != 0 && v == _values[sel]) {
        bg = Colors.lightBlueAccent.withValues(alpha: 0.28);
      } else if (_peer(i, sel)) {
        bg = Colors.white.withValues(alpha: 0.09);
      }
    }
    final wrong = _autoCheck && v != 0 && !given && v != _solution[i];
    if (wrong && i != sel) bg = Colors.redAccent.withValues(alpha: 0.28);

    final Color textColor =
        given ? Colors.white : (wrong ? Colors.redAccent : Colors.lightBlueAccent);

    final thickRight = c % 3 == 2 && c < 8;
    final thickBottom = r % 3 == 2 && r < 8;
    final border = Border(
      right: BorderSide(
          color: thickRight ? Colors.white70 : Colors.white24, width: thickRight ? 2 : 0.5),
      bottom: BorderSide(
          color: thickBottom ? Colors.white70 : Colors.white24, width: thickBottom ? 2 : 0.5),
    );

    Widget? content;
    if (v != 0) {
      content = Center(
        child: Text(
          '$v',
          style: TextStyle(
            fontSize: cell * 0.6,
            fontWeight: given ? FontWeight.w800 : FontWeight.w500,
            color: textColor,
          ),
        ),
      );
    } else if (_notes[i] != 0) {
      content = _notesGrid(_notes[i], cell);
    }

    // onTapDown : la case est sélectionnée dès que le doigt touche l'écran.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        HapticFeedback.selectionClick();
        setState(() => _selected = i);
      },
      child: Container(
        decoration: BoxDecoration(color: bg, border: border),
        child: content,
      ),
    );
  }

  Widget _notesGrid(int mask, double cell) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Column(
        children: [
          for (int r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: [
                  for (int c = 0; c < 3; c++)
                    Expanded(
                      child: Center(
                        child: Text(
                          ((mask >> (r * 3 + c + 1)) & 1) == 1 ? '${r * 3 + c + 1}' : '',
                          style: TextStyle(fontSize: cell * 0.24, color: Colors.white60),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
