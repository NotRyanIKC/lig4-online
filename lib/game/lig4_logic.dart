// Regras puras do Lig 4 (sem Flutter, sem Firebase), fáceis de testar.
//
// O tabuleiro é uma lista de 42 inteiros (7 colunas x 6 linhas),
// linha 0 no topo. Valores: 0 = vazio, 1 = jogador 1, 2 = jogador 2.

const int kCols = 7;
const int kRows = 6;
const int kCells = kCols * kRows;

/// Resultado da partida: 0 = em andamento, 1 ou 2 = vencedor, 3 = empate.
const int kNoWinner = 0;
const int kDraw = 3;

List<int> emptyBoard() => List<int>.filled(kCells, 0);

int cellIndex(int row, int col) => row * kCols + col;

/// Índice da célula onde a peça cai na coluna [col], ou -1 se estiver cheia.
int dropIndex(List<int> board, int col) {
  if (col < 0 || col >= kCols) return -1;
  for (var row = kRows - 1; row >= 0; row--) {
    final i = cellIndex(row, col);
    if (board[i] == 0) return i;
  }
  return -1;
}

/// Procura 4 (ou mais) peças alinhadas passando pela última jogada.
/// Retorna os índices da linha vencedora, ou lista vazia.
List<int> winningLine(List<int> board, int lastIndex) {
  final player = board[lastIndex];
  if (player == 0) return const [];

  final row = lastIndex ~/ kCols;
  final col = lastIndex % kCols;

  // horizontal, vertical, diagonal descendo, diagonal subindo
  const directions = [
    [0, 1],
    [1, 0],
    [1, 1],
    [1, -1],
  ];

  for (final d in directions) {
    final line = <int>[lastIndex];
    for (final sign in const [1, -1]) {
      var r = row + d[0] * sign;
      var c = col + d[1] * sign;
      while (r >= 0 &&
          r < kRows &&
          c >= 0 &&
          c < kCols &&
          board[cellIndex(r, c)] == player) {
        line.add(cellIndex(r, c));
        r += d[0] * sign;
        c += d[1] * sign;
      }
    }
    if (line.length >= 4) return line;
  }
  return const [];
}

bool isBoardFull(List<int> board) => !board.contains(0);

class MoveResult {
  final List<int> board;
  final int index;
  final int winner;
  final List<int> winLine;

  const MoveResult({
    required this.board,
    required this.index,
    required this.winner,
    required this.winLine,
  });
}

/// Aplica a jogada do [player] na coluna [col].
/// Retorna null se a coluna for inválida ou estiver cheia.
MoveResult? applyMove(List<int> board, int col, int player) {
  final index = dropIndex(board, col);
  if (index < 0) return null;

  final next = List<int>.from(board);
  next[index] = player;

  final line = winningLine(next, index);
  final winner = line.isNotEmpty
      ? player
      : (isBoardFull(next) ? kDraw : kNoWinner);

  return MoveResult(board: next, index: index, winner: winner, winLine: line);
}
