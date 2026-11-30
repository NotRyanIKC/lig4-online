import 'lig4_logic.dart';

/// Estados possíveis de uma sala.
class RoomStatus {
  static const waiting = 'waiting'; // esperando o 2º jogador
  static const playing = 'playing';
  static const finished = 'finished';
}

/// Espelho do documento rooms/{code} no Firestore.
class Room {
  final String code;
  final String status;
  final List<int> board;
  final int turn;
  final int startingPlayer;
  final String p1Id;
  final String p1Name;
  final String? p2Id;
  final String? p2Name;
  final int winner; // 0 em andamento, 1 ou 2 vencedor, 3 empate
  final List<int> winLine;
  final int lastMove;
  final int moveCount;
  final String endReason; // '', 'four', 'draw', 'abandon'
  final bool rematch1;
  final bool rematch2;
  final bool left1;
  final bool left2;

  const Room({
    required this.code,
    required this.status,
    required this.board,
    required this.turn,
    required this.startingPlayer,
    required this.p1Id,
    required this.p1Name,
    required this.p2Id,
    required this.p2Name,
    required this.winner,
    required this.winLine,
    required this.lastMove,
    required this.moveCount,
    required this.endReason,
    required this.rematch1,
    required this.rematch2,
    required this.left1,
    required this.left2,
  });

  static List<int> _ints(dynamic value) =>
      (value as List? ?? const []).map((e) => (e as num).toInt()).toList();

  factory Room.fromMap(String code, Map<String, dynamic> m) {
    final board = _ints(m['board']);
    return Room(
      code: code,
      status: m['status'] as String? ?? RoomStatus.waiting,
      board: board.length == kCells ? board : emptyBoard(),
      turn: (m['turn'] as num?)?.toInt() ?? 1,
      startingPlayer: (m['startingPlayer'] as num?)?.toInt() ?? 1,
      p1Id: m['p1Id'] as String? ?? '',
      p1Name: m['p1Name'] as String? ?? 'Jogador 1',
      p2Id: m['p2Id'] as String?,
      p2Name: m['p2Name'] as String?,
      winner: (m['winner'] as num?)?.toInt() ?? kNoWinner,
      winLine: _ints(m['winLine']),
      lastMove: (m['lastMove'] as num?)?.toInt() ?? -1,
      moveCount: (m['moveCount'] as num?)?.toInt() ?? 0,
      endReason: m['endReason'] as String? ?? '',
      rematch1: m['rematch1'] as bool? ?? false,
      rematch2: m['rematch2'] as bool? ?? false,
      left1: m['left1'] as bool? ?? false,
      left2: m['left2'] as bool? ?? false,
    );
  }

  /// 1, 2 ou 0 (espectador / não está na sala).
  int playerNumberOf(String playerId) {
    if (playerId == p1Id) return 1;
    if (playerId == p2Id) return 2;
    return 0;
  }

  String nameOf(int number) =>
      number == 1 ? p1Name : (p2Name ?? 'Aguardando...');

  bool wantsRematch(int number) => number == 1 ? rematch1 : rematch2;

  bool hasLeft(int number) => number == 1 ? left1 : left2;
}
