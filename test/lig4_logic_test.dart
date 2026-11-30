import 'package:flutter_test/flutter_test.dart';
import 'package:lig4_online/game/lig4_logic.dart';

/// Joga uma sequência de colunas alternando 1, 2, 1, 2...
MoveResult playAll(List<int> cols) {
  var board = emptyBoard();
  MoveResult? last;
  for (var i = 0; i < cols.length; i++) {
    last = applyMove(board, cols[i], i.isEven ? 1 : 2)!;
    board = last.board;
  }
  return last!;
}

void main() {
  test('peça cai até o fundo da coluna', () {
    final r = applyMove(emptyBoard(), 3, 1)!;
    expect(r.index, cellIndex(kRows - 1, 3));
    expect(r.winner, kNoWinner);
  });

  test('coluna cheia não aceita jogada', () {
    var board = emptyBoard();
    for (var i = 0; i < kRows; i++) {
      board = applyMove(board, 0, i.isEven ? 1 : 2)!.board;
    }
    expect(applyMove(board, 0, 1), isNull);
  });

  test('vitória horizontal', () {
    final r = playAll([0, 0, 1, 1, 2, 2, 3]);
    expect(r.winner, 1);
    expect(r.winLine.length, 4);
  });

  test('vitória vertical', () {
    final r = playAll([0, 1, 0, 1, 0, 1, 0]);
    expect(r.winner, 1);
  });

  test('vitória na diagonal subindo', () {
    final r = playAll([0, 1, 1, 2, 2, 3, 2, 3, 3, 6, 3]);
    expect(r.winner, 1);
  });

  test('vitória na diagonal descendo', () {
    final r = playAll([6, 5, 5, 4, 4, 3, 4, 3, 3, 0, 3]);
    expect(r.winner, 1);
  });

  test('tabuleiro cheio sem 4 alinhadas é empate', () {
    // Sequência de 42 jogadas que enche o tabuleiro sem ninguém alinhar 4.
    const cols = [
      5, 3, 2, 3, 1, 5, 3, 1, 0, 1, 4, 1, 2, 5, 0, 5, 6, 6, 2, 0, 6, //
      0, 4, 2, 3, 0, 3, 4, 2, 3, 2, 6, 1, 1, 5, 4, 6, 6, 0, 4, 4, 5,
    ];
    final r = playAll(cols);
    expect(r.winner, kDraw);
  });
}
