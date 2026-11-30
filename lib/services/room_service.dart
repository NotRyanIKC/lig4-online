import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../game/lig4_logic.dart';
import '../game/room.dart';
import 'monitoring.dart';
import 'player_service.dart';

/// Toda a comunicação multiplayer passa por aqui.
///
/// Cada sala é um documento rooms/{CODIGO} no Firestore. Os dois aparelhos
/// escutam o mesmo documento em tempo real (snapshots) e toda alteração é
/// feita dentro de uma transação: o Firestore garante que, se os dois
/// tentarem escrever ao mesmo tempo, uma das transações é refeita com o
/// dado atualizado. Assim o estado nunca fica diferente entre os jogadores.
///
/// Os métodos que mudam a sala retornam null em caso de sucesso ou uma
/// mensagem de erro para mostrar ao usuário.
class RoomService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection('rooms');

  static const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String _randomCode() {
    final r = Random.secure();
    return List.generate(4, (_) => _codeChars[r.nextInt(_codeChars.length)])
        .join();
  }

  Stream<Room?> watch(String code) {
    return _rooms.doc(code).snapshots().map(
          (snap) => snap.exists ? Room.fromMap(snap.id, snap.data()!) : null,
        );
  }

  Future<String> createRoom(Player me) async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = _randomCode();
      final ref = _rooms.doc(code);
      final created = await _db.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) return false;
        tx.set(ref, {
          'status': RoomStatus.waiting,
          'board': emptyBoard(),
          'turn': 1,
          'startingPlayer': 1,
          'p1Id': me.id,
          'p1Name': me.name,
          'p2Id': null,
          'p2Name': null,
          'winner': kNoWinner,
          'winLine': <int>[],
          'lastMove': -1,
          'moveCount': 0,
          'endReason': '',
          'rematch1': false,
          'rematch2': false,
          'left1': false,
          'left2': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (created) {
        Monitoring.log('sala criada: $code');
        return code;
      }
    }
    throw StateError('Não foi possível gerar um código de sala livre');
  }

  Future<String?> joinRoom(String code, Player me) async {
    final ref = _rooms.doc(code);
    return _db.runTransaction<String?>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return 'Sala $code não encontrada.';
      final room = Room.fromMap(snap.id, snap.data()!);

      // Já faço parte da sala (ex.: reabri o app): só volto para ela.
      if (room.playerNumberOf(me.id) != 0) return null;

      if (room.status != RoomStatus.waiting || room.p2Id != null) {
        return 'Essa sala já está cheia.';
      }

      tx.update(ref, {
        'p2Id': me.id,
        'p2Name': me.name,
        'status': RoomStatus.playing,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      Monitoring.log('entrou na sala: $code');
      return null;
    });
  }

  Future<String?> play(String code, Player me, int col) async {
    final ref = _rooms.doc(code);
    return _db.runTransaction<String?>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return 'A sala não existe mais.';
      final room = Room.fromMap(snap.id, snap.data()!);
      final myNumber = room.playerNumberOf(me.id);

      if (room.status != RoomStatus.playing) return 'A partida não está ativa.';
      if (myNumber == 0) return 'Você não está nesta sala.';
      if (room.turn != myNumber) return 'Aguarde a sua vez.';

      final result = applyMove(room.board, col, myNumber);
      if (result == null) return 'Essa coluna está cheia.';

      final finished = result.winner != kNoWinner;
      tx.update(ref, {
        'board': result.board,
        'lastMove': result.index,
        'moveCount': room.moveCount + 1,
        'turn': myNumber == 1 ? 2 : 1,
        'winner': result.winner,
        'winLine': result.winLine,
        'status': finished ? RoomStatus.finished : RoomStatus.playing,
        'endReason': !finished ? '' : (result.winner == kDraw ? 'draw' : 'four'),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      Monitoring.log('jogada: jogador $myNumber coluna ${col + 1}');
      return null;
    });
  }

  Future<String?> requestRematch(String code, Player me) async {
    final ref = _rooms.doc(code);
    return _db.runTransaction<String?>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return 'A sala não existe mais.';
      final room = Room.fromMap(snap.id, snap.data()!);
      final myNumber = room.playerNumberOf(me.id);

      if (room.status != RoomStatus.finished) return null;
      if (myNumber == 0) return 'Você não está nesta sala.';
      if (room.left1 || room.left2) return 'O adversário saiu da sala.';

      final other = myNumber == 1 ? 2 : 1;
      if (!room.wantsRematch(other)) {
        tx.update(ref, {
          'rematch$myNumber': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return null;
      }

      // Os dois querem revanche: zera o tabuleiro e alterna quem começa.
      final starter = room.startingPlayer == 1 ? 2 : 1;
      tx.update(ref, {
        'status': RoomStatus.playing,
        'board': emptyBoard(),
        'turn': starter,
        'startingPlayer': starter,
        'winner': kNoWinner,
        'winLine': <int>[],
        'lastMove': -1,
        'moveCount': 0,
        'endReason': '',
        'rematch1': false,
        'rematch2': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      Monitoring.log('revanche iniciada na sala $code');
      return null;
    });
  }

  Future<void> leave(String code, Player me) async {
    final ref = _rooms.doc(code);
    await _db.runTransaction<void>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final room = Room.fromMap(snap.id, snap.data()!);
      final myNumber = room.playerNumberOf(me.id);
      if (myNumber == 0) return;

      if (room.status == RoomStatus.waiting) {
        // Ninguém entrou ainda: apaga a sala.
        tx.delete(ref);
      } else if (room.status == RoomStatus.playing) {
        // Desistência: o outro jogador vence.
        tx.update(ref, {
          'status': RoomStatus.finished,
          'winner': myNumber == 1 ? 2 : 1,
          'winLine': <int>[],
          'endReason': 'abandon',
          'left$myNumber': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        tx.update(ref, {
          'left$myNumber': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
    Monitoring.log('saiu da sala $code');
  }
}
