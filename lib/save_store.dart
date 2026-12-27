import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Sauvegarde de la partie en cours de chaque jeu (reprise après fermeture de l'app).
class SaveStore {
  static const String chessKey = 'save_chess';
  static const String checkersKey = 'save_checkers';
  static const String sudokuKey = 'save_sudoku';

  static Future<void> save(String key, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    data['savedAt'] = DateTime.now().toString().substring(0, 16);
    await prefs.setString(key, jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> load(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null; // sauvegarde corrompue : on l'ignore
    }
  }

  static Future<void> clear(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  static List<int> ints(dynamic v) => (v as List).map((e) => e as int).toList();
}
