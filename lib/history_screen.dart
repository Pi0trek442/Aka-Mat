import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';

class HistoryStore {
  static const String chessKey = 'chess_history';
  static const String checkersKey = 'checkers_history';
  static const String sudokuKey = 'sudoku_history';

  static Future<void> add(String key, String text) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(key) ?? <String>[];
    list.add('${DateTime.now().toString().substring(0, 16)} — $text');
    await prefs.setStringList(key, list);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(chessKey);
    await prefs.remove(checkersKey);
    await prefs.remove(sudokuKey);
  }
}

class _Entry {
  _Entry(this.text, this.icon);
  final String text;
  final IconData icon;
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<_Entry> _entries = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final entries = <_Entry>[];
    void add(String key, IconData icon) {
      for (final t in prefs.getStringList(key) ?? <String>[]) {
        entries.add(_Entry(t, icon));
      }
    }

    add(HistoryStore.chessKey, Icons.sports_esports);
    add(HistoryStore.checkersKey, Icons.circle);
    add(HistoryStore.sudokuKey, Icons.grid_on);
    entries.sort((a, b) => b.text.compareTo(a.text)); // plus récent d'abord
    if (!mounted) return;
    setState(() => _entries = entries);
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Effacer l'historique ?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Effacer')),
        ],
      ),
    );
    if (ok == true) {
      await HistoryStore.clear();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: [
          if (_entries.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmClear,
            ),
        ],
      ),
      body: _entries.isEmpty
          ? const Center(child: Text('Aucune partie enregistrée.'))
          : ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
              itemCount: _entries.length,
              itemBuilder: (context, index) {
                final e = _entries[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(e.icon, color: AppTheme.accentGold),
                    title: Text(e.text),
                  ),
                );
              },
            ),
    );
  }
}
