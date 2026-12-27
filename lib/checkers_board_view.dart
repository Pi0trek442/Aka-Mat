import 'package:flutter/material.dart';
import 'theme.dart';

class CheckersBoardView extends StatelessWidget {
  const CheckersBoardView({
    super.key,
    required this.board,
    this.selected,
    this.targets = const <int>{},
    this.highlights = const <int>{},
    this.flipped = false,
    this.lastFrom,
    this.lastTo,
    this.lastPath,
    this.moveId = 0,
    this.onTap,
  });

  final List<int> board;
  final int? selected;
  final Set<int> targets;
  final Set<int> highlights;
  final bool flipped; // true : les noirs sont en bas
  final int? lastFrom;
  final int? lastTo;
  final List<int>? lastPath; // trajet complet (prises multiples)
  final int moveId;
  final void Function(int index)? onTap;

  static const Color _dark = Color(0xFF8B5A2B);
  static const Color _light = Color(0xFFF0D9B5);

  int _idxAt(int row, int col) {
    final r = flipped ? 7 - row : row;
    final c = flipped ? 7 - col : col;
    return r * 8 + c;
  }

  List<int> _pos(int idx) {
    final r = idx ~/ 8;
    final c = idx % 8;
    return flipped ? [7 - r, 7 - c] : [r, c];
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
                Column(
                  children: [
                    for (int row = 0; row < 8; row++)
                      Expanded(
                        child: Row(
                          children: [
                            for (int col = 0; col < 8; col++)
                              Expanded(child: _square(row, col, cell)),
                          ],
                        ),
                      ),
                  ],
                ),
                IgnorePointer(
                  child: Stack(
                    children: [
                      for (int row = 0; row < 8; row++)
                        for (int col = 0; col < 8; col++)
                          if (board[_idxAt(row, col)] != 0)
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
    final idx = _idxAt(row, col);
    final child = _piece(board[idx], cell);
    if (lastFrom != null && lastTo == idx) {
      // La pièce suit le vrai trajet, case intermédiaire par case intermédiaire.
      final path = (lastPath != null && lastPath!.length >= 2)
          ? lastPath!
          : <int>[lastFrom!, idx];
      final segs = path.length - 1;
      return TweenAnimationBuilder<double>(
        key: ValueKey('move$moveId'),
        tween: Tween<double>(begin: 0, end: segs.toDouble()),
        duration: Duration(milliseconds: 450 * segs),
        curve: Curves.linear,
        builder: (context, t, c) {
          int i = t.floor();
          if (i >= segs) i = segs - 1;
          final f = t - i;
          final a = _pos(path[i]);
          final b = _pos(path[i + 1]);
          final r = a[0] + (b[0] - a[0]) * f;
          final cc = a[1] + (b[1] - a[1]) * f;
          return Transform.translate(
            offset: Offset((cc - col) * cell, (r - row) * cell),
            child: c,
          );
        },
        child: child,
      );
    }
    return child;
  }

  Widget _piece(int p, double cell) {
    final isWhite = p > 0;
    return Center(
      child: Container(
        width: cell * 0.78,
        height: cell * 0.78,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isWhite ? const Color(0xFFF5F5F5) : const Color(0xFF2B2B2B),
          border: Border.all(
            color: isWhite ? Colors.grey.shade600 : Colors.black,
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(1, 2)),
          ],
        ),
        child: p.abs() == 2
            ? Icon(Icons.star_rounded, size: cell * 0.5, color: AppTheme.accentGold)
            : null,
      ),
    );
  }

  Widget _square(int row, int col, double cell) {
    final idx = _idxAt(row, col);
    final isDark = (row + col) % 2 == 1;

    return GestureDetector(
      onTap: (onTap == null || !isDark) ? null : () => onTap!(idx),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: isDark ? _dark : _light),
          if (isDark && (idx == lastFrom || idx == lastTo))
            Container(color: Colors.amber.withValues(alpha: 0.4)),
          if (selected == idx)
            Container(color: AppTheme.accentGold.withValues(alpha: 0.55)),
          if (highlights.contains(idx))
            Container(
              decoration: BoxDecoration(
                color: Colors.lightBlueAccent.withValues(alpha: 0.3),
                border: Border.all(color: Colors.lightBlueAccent, width: 3),
              ),
            ),
          if (targets.contains(idx))
            Center(
              child: Container(
                width: cell * 0.3,
                height: cell * 0.3,
                decoration: const BoxDecoration(
                  color: Color(0x88FFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
