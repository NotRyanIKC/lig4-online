import 'package:flutter/material.dart';

import '../services/monitoring.dart';

/// Exceção de teste com nome fácil de achar no console do Crashlytics.
class Lig4TestException implements Exception {
  final String message;
  Lig4TestException(this.message);

  @override
  String toString() => 'Lig4TestException: $message';
}

/// Tela de testes do Crashlytics. Usar apenas em ambiente de desenvolvimento.
class DiagnosticsScreen extends StatelessWidget {
  const DiagnosticsScreen({super.key});

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _nonFatal(BuildContext context) async {
    Monitoring.log('teste: usuário tocou em "erro não fatal"');
    try {
      throw Lig4TestException('erro não fatal de teste (app continua aberto)');
    } catch (e, s) {
      await Monitoring.nonFatal(e, s, reason: 'teste manual na tela de diagnóstico');
    }
    await Monitoring.sendPending();
    if (context.mounted) {
      _toast(context, 'Erro não fatal registrado. Pode levar alguns minutos para aparecer.');
    }
  }

  Future<void> _crash(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forçar crash de teste?'),
        content: const Text(
          'O app vai fechar na hora. Abra ele de novo para o relatório '
          'ser enviado ao Firebase.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Fechar o app')),
        ],
      ),
    );
    if (ok == true) {
      Monitoring.log('teste: crash forçado pelo usuário');
      Monitoring.forceCrash();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Testes do Crashlytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: theme.colorScheme.errorContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Área de testes. Use somente em ambiente de desenvolvimento.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Section(
            title: 'Erro não fatal',
            body: 'Uma exceção é lançada e capturada. O app continua funcionando, '
                'mas o erro vai para o console com stack trace, versão do app, '
                'aparelho e as chaves (sala, número do jogador).',
            button: FilledButton.tonalIcon(
              onPressed: () => _nonFatal(context),
              icon: const Icon(Icons.warning_amber_outlined),
              label: const Text('Registrar erro não fatal'),
            ),
          ),
          _Section(
            title: 'Crash (fatal)',
            body: 'O app é encerrado de propósito. O relatório é salvo no aparelho '
                'e enviado na próxima abertura.',
            button: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
              onPressed: () => _crash(context),
              icon: const Icon(Icons.dangerous_outlined),
              label: const Text('Forçar crash de teste'),
            ),
          ),
          _Section(
            title: 'Crash x erro não fatal x evento',
            body: '• Crash: falha que fecha o app. Pior caso, afeta direto o usuário.\n'
                '• Erro não fatal: exceção tratada; o app segue, mas algo deu errado '
                '(ex.: falha de rede ao enviar a jogada).\n'
                '• Evento de uso: registro de algo que o usuário fez, sem erro '
                '(ex.: "sala criada", "jogada coluna 3"). No Crashlytics aparecem '
                'como logs dentro do relatório, para entender o que levou ao erro.',
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String body;
  final Widget? button;

  const _Section({required this.title, required this.body, this.button});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(body),
            if (button != null) ...[const SizedBox(height: 12), button!],
          ],
        ),
      ),
    );
  }
}
