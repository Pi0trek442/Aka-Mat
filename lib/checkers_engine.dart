import 'dart:math';
import 'difficulty.dart';

/// Plateau 8x8 aplati (index = ligne * 8 + colonne).
/// Valeurs : 0 vide, 1 pion blanc, 2 dame blanche, -1 pion noir, -2 dame noire.
/// Les blancs sont en bas et montent (ligne décroissante). Cases foncées : (l + c) impair.
///
/// Règles : prise obligatoire, prise en avant ET en arrière pour les pions,
/// dame « volante » (se déplace et prend à distance), prises multiples,
/// obligation de prendre le maximum de pièces.
class CMove {
  const CMove(this.path, this.captures);
  final List<int> path; // cases successives (départ, étapes, arrivée)
  final List<int> captures; // cases des pièces prises
  int get from => path.first;
  int get to => path.last;
  bool get isCapture => captures.isNotEmpty;
}

class Checkers {
  static const List<List<int>> _dirs = [
    [-1, -1],
    [-1, 1],
    [1, -1],
    [1, 1],
  ];

  static List<int> emptyBoard() => List<int>.filled(64, 0);

  static List<int> initialBoard() {
    final b = emptyBoard();
    for (int r = 0; r < 8; r++) {
      for (int c = 0; c < 8; c++) {
        if ((r + c) % 2 == 1) {
          if (r < 3) b[r * 8 + c] = -1;
          if (r > 4) b[r * 8 + c] = 1;
        }
      }
    }
    return b;
  }

  static bool _inb(int r, int c) => r >= 0 && r < 8 && c >= 0 && c < 8;
  static int _sign(int v) => v > 0 ? 1 : (v < 0 ? -1 : 0);

  /// Coups légaux pour [side] (1 = blancs, -1 = noirs).
  static List<CMove> legalMoves(List<int> b, int side) {
    final caps = <CMove>[];
    final simple = <CMove>[];

    for (int i = 0; i < 64; i++) {
      final p = b[i];
      if (p == 0 || _sign(p) != side) continue;
      final r = i ~/ 8;
      final c = i % 8;
      final isKing = p.abs() == 2;

      final work = List<int>.of(b);
      work[i] = 0; // la pièce qui joue libère sa case de départ
      _captureDfs(work, r, c, isKing, side, [i], <int>[], caps);

      for (final d in _dirs) {
        if (!isKing) {
          if (d[0] != -side) continue; // les pions ne reculent pas (sans prise)
          final nr = r + d[0];
          final nc = c + d[1];
          if (_inb(nr, nc) && b[nr * 8 + nc] == 0) {
            simple.add(CMove([i, nr * 8 + nc], <int>[]));
          }
        } else {
          int nr = r + d[0];
          int nc = c + d[1];
          while (_inb(nr, nc) && b[nr * 8 + nc] == 0) {
            simple.add(CMove([i, nr * 8 + nc], <int>[]));
            nr += d[0];
            nc += d[1];
          }
        }
      }
    }

    if (caps.isNotEmpty) {
      final maxLen = caps.map((m) => m.captures.length).reduce(max);
      return caps.where((m) => m.captures.length == maxLen).toList();
    }
    return simple;
  }

  static void _captureDfs(List<int> b, int r, int c, bool king, int side,
      List<int> path, List<int> caps, List<CMove> out) {
    bool found = false;
    for (final d in _dirs) {
      if (!king) {
        final mr = r + d[0];
        final mc = c + d[1];
        final lr = r + 2 * d[0];
        final lc = c + 2 * d[1];
        if (!_inb(lr, lc)) continue;
        final mid = mr * 8 + mc;
        final p = b[mid];
        if (p != 0 && _sign(p) == -side && !caps.contains(mid) && b[lr * 8 + lc] == 0) {
          found = true;
          caps.add(mid);
          path.add(lr * 8 + lc);
          _captureDfs(b, lr, lc, false, side, path, caps, out);
          path.removeLast();
          caps.removeLast();
        }
      } else {
        int rr = r + d[0];
        int cc = c + d[1];
        while (_inb(rr, cc) && b[rr * 8 + cc] == 0) {
          rr += d[0];
          cc += d[1];
        }
        if (!_inb(rr, cc)) continue;
        final mid = rr * 8 + cc;
        final p = b[mid];
        if (_sign(p) != -side || caps.contains(mid)) continue;
        int lr = rr + d[0];
        int lc = cc + d[1];
        while (_inb(lr, lc) && b[lr * 8 + lc] == 0) {
          found = true;
          caps.add(mid);
          path.add(lr * 8 + lc);
          _captureDfs(b, lr, lc, true, side, path, caps, out);
          path.removeLast();
          caps.removeLast();
          lr += d[0];
          lc += d[1];
        }
      }
    }
    if (!found && caps.isNotEmpty) {
      out.add(CMove(List<int>.of(path), List<int>.of(caps)));
    }
  }

  /// Joue le coup sur le plateau (modifie [b]). Promotion en dame en bout de plateau.
  static void applyMove(List<int> b, CMove m) {
    final start = m.from;
    final end = m.to;
    var piece = b[start];
    b[start] = 0;
    for (final c in m.captures) {
      b[c] = 0;
    }
    final endRow = end ~/ 8;
    if (piece == 1 && endRow == 0) piece = 2;
    if (piece == -1 && endRow == 7) piece = -2;
    b[end] = piece;
  }

  static int evaluate(List<int> b, int side) {
    int score = 0;
    for (int i = 0; i < 64; i++) {
      final p = b[i];
      if (p == 0) continue;
      final r = i ~/ 8;
      final c = i % 8;
      int v;
      if (p.abs() == 2) {
        v = 320;
      } else {
        v = 100 + (p > 0 ? (7 - r) : r) * 5;
      }
      if (c >= 2 && c <= 5 && r >= 2 && r <= 5) v += 3;
      score += p > 0 ? v : -v;
    }
    return score * side;
  }

  static int _search(List<int> b, int side, int depth, int alpha, int beta) {
    final moves = legalMoves(b, side);
    if (moves.isEmpty) return -100000 - depth; // le joueur au trait a perdu
    if (depth == 0) return evaluate(b, side);
    int best = -10000000;
    for (final m in moves) {
      final nb = List<int>.of(b);
      applyMove(nb, m);
      final v = -_search(nb, -side, depth - 1, -beta, -alpha);
      if (v > best) best = v;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break;
    }
    return best;
  }

  /// Index du meilleur coup dans legalMoves(b, side), ou -1 s'il n'y a aucun coup.
  static int bestMoveIndex(List<int> b, int side, Difficulty difficulty) {
    final moves = legalMoves(b, side);
    if (moves.isEmpty) return -1;
    if (moves.length == 1) return 0;

    final rng = Random();
    if (difficulty == Difficulty.easy && rng.nextInt(100) < 40) {
      return rng.nextInt(moves.length);
    }
    final int depth = switch (difficulty) {
      Difficulty.easy => 2,
      Difficulty.medium => 4,
      Difficulty.hard => 6,
    };

    int bestIdx = 0;
    int bestVal = -10000000;
    int alpha = -10000000;
    for (int i = 0; i < moves.length; i++) {
      final nb = List<int>.of(b);
      applyMove(nb, moves[i]);
      final v = -_search(nb, -side, depth - 1, -10000000, -alpha);
      if (v > bestVal) {
        bestVal = v;
        bestIdx = i;
      }
      if (bestVal > alpha) alpha = bestVal;
    }
    return bestIdx;
  }
}

/// Exécutée dans un isolate (compute).
int computeCheckersMove(Map<String, dynamic> args) {
  final board = (args['board'] as List).cast<int>().toList();
  return Checkers.bestMoveIndex(
    board,
    args['side'] as int,
    Difficulty.values[args['difficulty'] as int],
  );
}
