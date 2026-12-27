import 'dart:math';
import 'package:chess/chess.dart' as chess_lib;
import 'difficulty.dart';

class AdvancedChessEngine {
  final chess_lib.Chess game = chess_lib.Chess();

  static const Map<String, int> pieceValues = {
    'p': 100, 'n': 320, 'b': 330, 'r': 500, 'q': 900, 'k': 20000
  };

  /// Dans chess 0.7, le plateau est un tableau 0x88 de 128 cases.
  int evaluateBoard() {
    int total = 0;
    for (int i = 0; i < 128; i++) {
      if ((i & 0x88) != 0) continue;
      final piece = game.board[i];
      if (piece != null) {
        final val = pieceValues[piece.type.name] ?? 0;
        total += (piece.color == chess_lib.Color.WHITE) ? val : -val;
      }
    }
    return total;
  }

  String? getBestMove(Difficulty difficulty) {
    // Profondeurs volontairement modestes pour rester fluide sur téléphone.
    final int depth = switch (difficulty) {
      Difficulty.easy => 1,
      Difficulty.medium => 2,
      Difficulty.hard => 3,
    };

    final moves = game.generate_moves();
    if (moves.isEmpty) return null;

    // Niveau facile : 30 % de coups au hasard pour laisser une chance au débutant.
    if (difficulty == Difficulty.easy) {
      final rng = Random();
      if (rng.nextInt(100) < 30) {
        final m = moves[rng.nextInt(moves.length)];
        return '${m.fromAlgebraic}-${m.toAlgebraic}';
      }
    }

    final bool isMaximizing = game.turn == chess_lib.Color.WHITE;
    chess_lib.Move? bestMove;
    int bestValue = isMaximizing ? -999999 : 999999;

    for (final move in moves) {
      game.make_move(move);
      final value = alphaBeta(depth - 1, -1000000, 1000000, !isMaximizing);
      game.undo_move();

      if (isMaximizing ? value > bestValue : value < bestValue) {
        bestValue = value;
        bestMove = move;
      }
    }
    bestMove ??= moves.first;
    return '${bestMove.fromAlgebraic}-${bestMove.toAlgebraic}';
  }

  int alphaBeta(int depth, int alpha, int beta, bool isMaximizing) {
    if (game.in_checkmate) return isMaximizing ? -99999 : 99999;
    if (game.in_stalemate || game.in_draw) return 0;
    if (depth == 0) return evaluateBoard();

    final moves = game.generate_moves();
    if (moves.isEmpty) return 0;

    if (isMaximizing) {
      int maxEval = -1000000;
      for (final move in moves) {
        game.make_move(move);
        final eval = alphaBeta(depth - 1, alpha, beta, false);
        game.undo_move();
        if (eval > maxEval) maxEval = eval;
        if (eval > alpha) alpha = eval;
        if (beta <= alpha) break;
      }
      return maxEval;
    } else {
      int minEval = 1000000;
      for (final move in moves) {
        game.make_move(move);
        final eval = alphaBeta(depth - 1, alpha, beta, true);
        game.undo_move();
        if (eval < minEval) minEval = eval;
        if (eval < beta) beta = eval;
        if (beta <= alpha) break;
      }
      return minEval;
    }
  }
}

/// Exécutée dans un isolate (compute) pour ne pas geler l'interface.
String? computeBestMove(Map<String, dynamic> args) {
  final engine = AdvancedChessEngine();
  engine.game.load(args['fen'] as String);
  return engine.getBestMove(Difficulty.values[args['difficulty'] as int]);
}
