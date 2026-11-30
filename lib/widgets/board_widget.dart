import 'package:flutter/material.dart';

import '../game/lig4_logic.dart';

const kP1Color = Color(0xFFE53935); // vermelho
const kP2Color = Color(0xFFFDD835); // amarelo
const kBoardColor = Color(0xFF1E4FD8);

Color colorOfPlayer(int n) => n == 1 ? kP1Color : kP2Color;

class BoardWidget extends StatelessWidget {
  final List<int> board;
  final List<int> winLine;
  final int lastMove;
  final bool enabled;
  final ValueChanged<int> onColumnTap;

  const BoardWidget({
    super.key,
    required this.board,
    required this.winLine,
    required this.lastMove,
    required this.enabled,
    required this.onColumnTap,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: kCols / kRows,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: kBoardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(blurRadius: 12, offset: Offset(0, 6), color: Colors.black26),
          ],
        ),
        child: Row(
          children: List.generate(kCols, (col) {
            final columnFull = dropIndex(board, col) < 0;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: enabled && !columnFull ? () => onColumnTap(col) : null,
                child: Column(
                  children: List.generate(kRows, (row) {
                    final i = cellIndex(row, col);
                    return Expanded(child: _Cell(
                      value: board[i],
                      highlighted: winLine.contains(i),
                      isLast: i == lastMove,
                    ));
                  }),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final int value;
  final bool highlighted;
  final bool isLast;

  const _Cell({
    required this.value,
    required this.highlighted,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final fill = value == 0 ? Colors.white : colorOfPlayer(value);
    return Padding(
      padding: const EdgeInsets.all(3),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: highlighted
              ? Border.all(color: Colors.white, width: 4)
              : (isLast
                  ? Border.all(color: Colors.black.withValues(alpha: 0.35), width: 2)
                  : null),
          boxShadow: highlighted
              ? [BoxShadow(color: fill.withValues(alpha: 0.8), blurRadius: 10)]
              : null,
        ),
      ),
    );
  }
}
