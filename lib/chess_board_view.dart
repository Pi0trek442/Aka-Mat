import 'package:chess/chess.dart' as chess_lib;
import 'package:flutter/material.dart';
import 'theme.dart';

/// Pièce présente sur une case ("e4"), ou null.
chess_lib.Piece? pieceAt(chess_lib.Chess game, String square) {
  final file = square.codeUnitAt(0) - 97;
  final rank = int.parse(square[1]);
  final row = 8 - rank;
  return game.board[row * 16 + file];
}

/// Cases d'arrivée légales pour la pièce située en [from].
List<String> legalTargets(chess_lib.Chess game, String from) {
  return game
      .generate_moves()
      .where((m) => m.fromAlgebraic == from)
      .map((m) => m.toAlgebraic)
      .toSet()
      .toList();
}

/// Joue le coup from->to s'il est légal (promotion : la dame est générée en premier).
bool tryMove(chess_lib.Chess game, String from, String to) {
  for (final m in game.generate_moves()) {
    if (m.fromAlgebraic == from && m.toAlgebraic == to) {
      game.make_move(m);
      return true;
    }
  }
  return false;
}

class ChessBoardView extends StatelessWidget {
  const ChessBoardView({
    super.key,
    required this.game,
    this.selected,
    this.targets = const <String>{},
    this.highlights = const <String>{},
    this.flipped = false,
    this.lastFrom,
    this.lastTo,
    this.moveId = 0,
    this.onTap,
  });

  final chess_lib.Chess game;
  final String? selected;
  final Set<String> targets;
  final Set<String> highlights;
  final bool flipped; // true : les noirs sont en bas
  final String? lastFrom; // dernier coup joué (surbrillance + animation)
  final String? lastTo;
  final int moveId; // change à chaque coup pour relancer l'animation
  final void Function(String square)? onTap;

  static const Map<String, String> _glyphs = {
    'k': '\u265A\uFE0E',
    'q': '\u265B\uFE0E',
    'r': '\u265C\uFE0E',
    'b': '\u265D\uFE0E',
    'n': '\u265E\uFE0E',
  };

  /// [ligne, colonne] affichées d'une case.
  List<int> _pos(String sq) {
    final f = sq.codeUnitAt(0) - 97;
    final row0 = 8 - int.parse(sq[1]);
    return flipped ? [7 - row0, 7 - f] : [row0, f];
  }

  String _sqAt(int row, int col) {
    final f = flipped ? 7 - col : col;
    final r0 = flipped ? 7 - row : row;
    return '${String.fromCharCode(97 + f)}${8 - r0}';
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LayoutBuilder(
          builder: (context, cons) {
            final cell = cons.maxWidth / 8;
            return Stack(
              children: [
                // Couche 1 : cases, surbrillances, repères
                Column(
                  children: [
                    for (int row = 0; row < 8; row++)
                      Expanded(
                        child: Row(
                          children: [
                            for (int col = 0; col < 8; col++)
                              Expanded(child: _buildSquare(row, col, cell)),
                          ],
                        ),
                      ),
                  ],
                ),
                // Couche 2 : pièces (au-dessus, pour pouvoir glisser d'une case à l'autre)
                IgnorePointer(
                  child: Stack(
                    children: [
                      for (int row = 0; row < 8; row++)
                        for (int col = 0; col < 8; col++)
                          if (pieceAt(game, _sqAt(row, col)) != null)
                            Positioned(
                              left: col * cell,
                              top: row * cell,
                              width: cell,
                              height: cell,
                              child: _animated(row, col, cell),
                            ),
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

  Widget _animated(int row, int col, double cell) {
    final sq = _sqAt(row, col);
    final piece = pieceAt(game, sq)!;
    final child = _pieceWidget(piece, cell);
    if (lastFrom != null && lastTo == sq) {
      final from = _pos(lastFrom!);
      final begin = Offset((from[1] - col) * cell, (from[0] - row) * cell);
      return TweenAnimationBuilder<Offset>(
        key: ValueKey('move$moveId'),
        tween: Tween<Offset>(begin: begin, end: Offset.zero),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        builder: (context, off, c) => Transform.translate(offset: off, child: c),
        child: child,
      );
    }
    return child;
  }

  Widget _pieceWidget(chess_lib.Piece piece, double cell) {
    final isWhite = piece.color == chess_lib.Color.WHITE;
    if (piece.type.name == 'p') {
      // Pion dessiné à la main : le glyphe Unicode ♟ est affiché comme un emoji
      // noir sur Android, quelle que soit la couleur demandée.
      return Center(
        child: CustomPaint(
          size: Size(cell * 0.8, cell * 0.8),
          painter: _PawnPainter(isWhite ? Colors.white : Colors.black),
        ),
      );
    }
    return Center(
      child: Text(
        _glyphs[piece.type.name] ?? '?',
        style: TextStyle(
          fontSize: cell * 0.85,
          height: 1.0,
          color: isWhite ? Colors.white : Colors.black,
          shadows: isWhite
              ? const [
                  Shadow(color: Colors.black, offset: Offset(1, 1)),
                  Shadow(color: Colors.black, offset: Offset(-1, -1)),
                  Shadow(color: Colors.black, offset: Offset(1, -1)),
                  Shadow(color: Colors.black, offset: Offset(-1, 1)),
                ]
              : null,
        ),
      ),
    );
  }

  Widget _buildSquare(int row, int col, double cell) {
    final sq = _sqAt(row, col);
    final isDark = (row + col) % 2 == 1;
    final hasPiece = pieceAt(game, sq) != null;
    final labelColor = isDark ? AppTheme.lightSquare : AppTheme.darkSquare;

    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(sq),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: isDark ? AppTheme.darkSquare : AppTheme.lightSquare),
          if (sq == lastFrom || sq == lastTo)
            Container(color: Colors.amber.withValues(alpha: 0.4)),
          if (selected == sq)
            Container(color: AppTheme.accentGold.withValues(alpha: 0.6)),
          if (highlights.contains(sq))
            Container(
              decoration: BoxDecoration(
                color: Colors.lightBlueAccent.withValues(alpha: 0.3),
                border: Border.all(color: Colors.lightBlueAccent, width: 3),
              ),
            ),
          if (col == 0)
            Positioned(
              left: 2,
              top: 1,
              child: Text(sq[1],
                  style: TextStyle(fontSize: cell * 0.2, color: labelColor)),
            ),
          if (row == 7)
            Positioned(
              right: 2,
              bottom: 0,
              child: Text(sq[0],
                  style: TextStyle(fontSize: cell * 0.2, color: labelColor)),
            ),
          if (targets.contains(sq))
            Center(
              child: !hasPiece
                  ? Container(
                      width: cell * 0.3,
                      height: cell * 0.3,
                      decoration: const BoxDecoration(
                        color: Color(0x55000000),
                        shape: BoxShape.circle,
                      ),
                    )
                  : Container(
                      width: cell * 0.92,
                      height: cell * 0.92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.redAccent, width: 3),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _PawnPainter extends CustomPainter {
  _PawnPainter(this.fill);
  final Color fill;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final path = Path()
      ..addOval(Rect.fromCircle(center: Offset(w * 0.5, h * 0.27), radius: w * 0.15))
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.34, h * 0.40, w * 0.32, h * 0.07), Radius.circular(w * 0.03)))
      ..moveTo(w * 0.41, h * 0.47)
      ..lineTo(w * 0.59, h * 0.47)
      ..quadraticBezierTo(w * 0.57, h * 0.65, w * 0.69, h * 0.76)
      ..lineTo(w * 0.31, h * 0.76)
      ..quadraticBezierTo(w * 0.43, h * 0.65, w * 0.41, h * 0.47)
      ..close()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.24, h * 0.76, w * 0.52, h * 0.09), Radius.circular(w * 0.03)));
    canvas.drawPath(path, Paint()..color = fill..style = PaintingStyle.fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035 < 1.5 ? 1.5 : w * 0.035,
    );
  }

  @override
  bool shouldRepaint(covariant _PawnPainter old) => old.fill != fill;
}
