import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/monitoring.dart';
import '../services/player_service.dart';
import '../services/room_service.dart';
import 'diagnostics_screen.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  final Player player;

  const HomeScreen({super.key, required this.player});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _rooms = RoomService();
  late final TextEditingController _name =
      TextEditingController(text: widget.player.name);
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _ensureName() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _toast('Digite seu apelido antes.');
      return false;
    }
    widget.player.name = name;
    await PlayerService.saveName(name);
    return true;
  }

  void _openGame(String code) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => GameScreen(code: code, player: widget.player),
    ));
  }

  Future<void> _create() async {
    if (_busy || !await _ensureName()) return;
    setState(() => _busy = true);
    try {
      final code = await _rooms.createRoom(widget.player);
      if (mounted) _openGame(code);
    } catch (e, s) {
      await Monitoring.nonFatal(e, s, reason: 'falha ao criar sala');
      _toast('Não foi possível criar a sala. Verifique a internet.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    if (_busy || !await _ensureName()) return;
    final code = _code.text.trim().toUpperCase();
    if (code.length != 4) {
      _toast('O código da sala tem 4 caracteres.');
      return;
    }
    setState(() => _busy = true);
    try {
      final error = await _rooms.joinRoom(code, widget.player);
      if (error != null) {
        _toast(error);
      } else if (mounted) {
        _code.clear();
        _openGame(code);
      }
    } catch (e, s) {
      await Monitoring.nonFatal(e, s, reason: 'falha ao entrar na sala');
      _toast('Não foi possível entrar. Verifique a internet.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lig 4 Online'),
        actions: [
          IconButton(
            tooltip: 'Testes do Crashlytics',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DiagnosticsScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _name,
              maxLength: 16,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Seu apelido',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.add_circle_outline),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Criar sala'),
              ),
            ),
            const SizedBox(height: 28),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _code,
                  maxLength: 4,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Código da sala',
                    prefixIcon: Icon(Icons.vpn_key_outlined),
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  onSubmitted: (_) => _join(),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonal(
                onPressed: _busy ? null : _join,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text('Entrar'),
                ),
              ),
            ]),
            if (_busy) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator()),
            ],
            const SizedBox(height: 32),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Como jogar', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    const Text(
                      '1. Um jogador cria a sala e passa o código de 4 letras.\n'
                      '2. O outro digita o código e entra.\n'
                      '3. Na sua vez, toque numa coluna: a peça cai até o fundo.\n'
                      '4. Vence quem alinhar 4 peças na horizontal, vertical ou diagonal.\n'
                      '5. Tabuleiro cheio sem 4 alinhadas: empate.\n'
                      '6. Sair no meio da partida conta como desistência.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
