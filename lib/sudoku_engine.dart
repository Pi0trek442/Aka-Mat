import 'dart:math';
import 'difficulty.dart';

/// Générateur de grilles de sudoku à solution unique.
/// Grille aplatie : index = ligne * 9 + colonne, 0 = case vide.
class SudokuEngine {
  /// Nombre d'indices (cases pré-remplies) visé selon la difficulté.
  static int clueTarget(Difficulty d) {
    switch (d) {
      case Difficulty.easy:
        return 42;
      case Difficulty.medium:
        return 34;
      case Difficulty.hard:
        return 27;
    }
  }

  /// Masque des chiffres possibles (bits 1 à 9) pour la case [idx].
  static int candMask(List<int> g, int idx) {
    final r = idx ~/ 9;
    final c = idx % 9;
    int used = 0;
    for (int k = 0; k < 9; k++) {
      used |= 1 << g[r * 9 + k];
      used |= 1 << g[k * 9 + c];
    }
    final br = (r ~/ 3) * 3;
    final bc = (c ~/ 3) * 3;
    for (int dr = 0; dr < 3; dr++) {
      for (int dc = 0; dc < 3; dc++) {
        used |= 1 << g[(br + dr) * 9 + bc + dc];
      }
    }
    return (~used) & 0x3FE;
  }

  static int _pop(int m) {
    int n = 0;
    while (m != 0) {
      n += m & 1;
      m >>= 1;
    }
    return n;
  }

  /// Remplit complètement la grille par retour sur trace, avec ordre aléatoire.
  static bool _fill(List<int> g, Random rng) {
    final idx = g.indexOf(0);
    if (idx == -1) return true;
    final mask = candMask(g, idx);
    final digits = <int>[
      for (int v = 1; v <= 9; v++)
        if (((mask >> v) & 1) == 1) v
    ]..shuffle(rng);
    for (final v in digits) {
      g[idx] = v;
      if (_fill(g, rng)) return true;
    }
    g[idx] = 0;
    return false;
  }

  /// Compte les solutions (s'arrête dès [limit]).
  static int _count(List<int> g, int limit) {
    int best = -1;
    int bestMask = 0;
    int bestCnt = 10;
    for (int i = 0; i < 81; i++) {
      if (g[i] != 0) continue;
      final m = candMask(g, i);
      final cnt = _pop(m);
      if (cnt == 0) return 0;
      if (cnt < bestCnt) {
        best = i;
        bestMask = m;
        bestCnt = cnt;
        if (cnt == 1) break;
      }
    }
    if (best == -1) return 1; // grille complète
    int total = 0;
    for (int v = 1; v <= 9; v++) {
      if (((bestMask >> v) & 1) == 0) continue;
      g[best] = v;
      total += _count(g, limit - total);
      g[best] = 0;
      if (total >= limit) break;
    }
    return total;
  }

  /// Génère une grille : {'puzzle': List<int>, 'solution': List<int>}.
  static Map<String, dynamic> generate(Difficulty d, [int? seed]) {
    final rng = Random(seed);
    final solution = List<int>.filled(81, 0);
    _fill(solution, rng);

    final puzzle = List<int>.of(solution);
    final order = List<int>.generate(81, (i) => i)..shuffle(rng);
    final target = clueTarget(d);
    int clues = 81;
    for (final idx in order) {
      if (clues <= target) break;
      final backup = puzzle[idx];
      puzzle[idx] = 0;
      // On ne retire l'indice que si la solution reste unique.
      if (_count(List<int>.of(puzzle), 2) != 1) {
        puzzle[idx] = backup;
      } else {
        clues--;
      }
    }
    return {'puzzle': puzzle, 'solution': solution};
  }
}

/// Exécutée dans un isolate (compute) : la génération peut prendre un instant.
Map<String, dynamic> generateSudoku(int difficultyIndex) {
  return SudokuEngine.generate(Difficulty.values[difficultyIndex]);
}
