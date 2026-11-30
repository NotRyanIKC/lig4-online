import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/lig4_logic.dart';
import '../game/room.dart';
import '../services/monitoring.dart';
import '../services/player_service.dart';
import '../services/room_service.dart';
import '../widgets/board_widget.dart';

class GameScreen extends StatefulWidget {
  final String code;
  final Player player;

  const GameScreen({super.key, required this.code, required this.player});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _rooms = RoomService();
  late final Stream<Room?> _stream = _rooms.watch(widget.code);
  bool _busy = false;
  bool _keysSet = false;

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _run(Future<String?> Function() action, String reason) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final error = await action();
      if (error != null) _toast(error);
    } catch (e, s) {
      await Monitoring.nonFatal(e, s, reason: reason);
      _toast('Falha de conexão. Tente de novo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave({required bool confirm, Room? room}) async {
    if (confirm && room != null && room.status == RoomStatus.playing) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Sair da partida?'),
          content: const Text('Sair agora conta como desistência.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Continuar jogando')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Sair')),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await _rooms.leave(widget.code, widget.player);
    } catch (e, s) {
      await Monitoring.nonFatal(e, s, reason: 'falha ao sair da sala');
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Room?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return _Message(
            text: 'Erro ao conectar com a sala.',
            onBack: () => Navigator.of(context).pop(),
          );
        }
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final room = snap.data;
        if (room == null) {
          return _Message(
            text: 'Essa sala foi encerrada.',
            onBack: () => Navigator.of(context).pop(),
          );
        }

        final me = room.playerNumberOf(widget.player.id);
        if (!_keysSet && me != 0) {
          _keysSet = true;
          Monitoring.setRoom(room.code, me);
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave(confirm: true, room: room);
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text('Sala ${room.code}'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => _leave(confirm: true, room: room),
              ),
            ),
            body: SafeArea(
              child: room.status == RoomStatus.waiting
                  ? _WaitingView(code: room.code)
                  : _buildGame(room, me),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGame(Room room, int me) {
    final theme = Theme.of(context);
    final myTurn = room.status == RoomStatus.playing && room.turn == me;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(child: _PlayerChip(
            name: room.nameOf(1),
            color: kP1Color,
            active: room.status == RoomStatus.playing && room.turn == 1,
            isMe: me == 1,
          )),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('vs', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: _PlayerChip(
            name: room.nameOf(2),
            color: kP2Color,
            active: room.status == RoomStatus.playing && room.turn == 2,
            isMe: me == 2,
          )),
        ]),
        const SizedBox(height: 16),
        Text(
          _statusText(room, me),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        BoardWidget(
          board: room.board,
          winLine: room.winLine,
          lastMove: room.lastMove,
          enabled: myTurn && !_busy,
          onColumnTap: (col) => _run(
            () => _rooms.play(room.code, widget.player, col),
            'falha ao enviar jogada',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Jogadas: ${room.moveCount}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        if (room.status == RoomStatus.finished) ...[
          const SizedBox(height: 16),
          _rematchArea(room, me),
        ],
      ],
    );
  }

  String _statusText(Room room, int me) {
    if (room.status == RoomStatus.playing) {
      return room.turn == me ? 'Sua vez!' : 'Vez de ${room.nameOf(room.turn)}';
    }
    if (room.winner == kDraw) return 'Empate! Tabuleiro cheio.';
    final iWon = room.winner == me;
    if (room.endReason == 'abandon') {
      return iWon ? 'Você venceu: o adversário desistiu.' : 'Você desistiu.';
    }
    return iWon ? 'Você venceu! 🎉' : '${room.nameOf(room.winner)} venceu!';
  }

  Widget _rematchArea(Room room, int me) {
    final other = me == 1 ? 2 : 1;
    if (room.hasLeft(other)) {
      return Column(children: [
        const Text('O adversário saiu da sala.', textAlign: TextAlign.center),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _leave(confirm: false),
          child: const Text('Voltar ao início'),
        ),
      ]);
    }
    final iAsked = room.wantsRematch(me);
    final otherAsked = room.wantsRematch(other);
    return Column(children: [
      if (otherAsked && !iAsked)
        Text('${room.nameOf(other)} quer revanche!', textAlign: TextAlign.center),
      if (iAsked)
        const Text('Aguardando o adversário aceitar...', textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => _leave(confirm: false),
            child: const Text('Sair'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: iAsked || _busy
                ? null
                : () => _run(
                      () => _rooms.requestRematch(room.code, widget.player),
                      'falha ao pedir revanche',
                    ),
            child: const Text('Revanche'),
          ),
        ),
      ]),
    ]);
  }
}

class _WaitingView extends StatelessWidget {
  final String code;

  const _WaitingView({required this.code});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Passe este código para o outro jogador:',
                textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            SelectableText(
              code,
              style: theme.textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 12,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Código copiado')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copiar código'),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            const Text('Aguardando o segundo jogador entrar...'),
          ],
        ),
      ),
    );
  }
}

class _PlayerChip extends StatelessWidget {
  final String name;
  final Color color;
  final bool active;
  final bool isMe;

  const _PlayerChip({
    required this.name,
    required this.color,
    required this.active,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: active ? color.withValues(alpha: 0.25) : Colors.transparent,
        border: Border.all(color: active ? color : Colors.black12, width: 2),
      ),
      child: Row(children: [
        CircleAvatar(radius: 10, backgroundColor: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            isMe ? '$name (você)' : name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: active ? FontWeight.bold : FontWeight.normal),
          ),
        ),
      ]),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final VoidCallback onBack;

  const _Message({required this.text, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton(onPressed: onBack, child: const Text('Voltar')),
        ]),
      ),
    );
  }
}
