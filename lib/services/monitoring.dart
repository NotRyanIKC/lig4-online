import 'dart:ui';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Tudo que envolve o Firebase Crashlytics fica concentrado aqui.
///
/// Três tipos de informação vão para o console:
///  * crash (fatal): o app fecha; registrado automaticamente pelos handlers.
///  * erro não fatal: uma exceção capturada que não derruba o app (recordError).
///  * logs / chaves: trilha do que o usuário fez antes do erro (log, setCustomKey).
class Monitoring {
  static FirebaseCrashlytics get _c => FirebaseCrashlytics.instance;

  static Future<void> init() async {
    // Coleta ligada também em debug, para a demonstração em laboratório.
    await _c.setCrashlyticsCollectionEnabled(true);

    // Erros dentro do framework Flutter (build, layout, etc.).
    FlutterError.onError = _c.recordFlutterFatalError;

    // Erros assíncronos que ninguém capturou.
    PlatformDispatcher.instance.onError = (error, stack) {
      _c.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// ID aleatório do aparelho (não é dado pessoal), para agrupar relatórios.
  static Future<void> setPlayer(String playerId) =>
      _c.setUserIdentifier(playerId);

  static Future<void> setRoom(String code, int playerNumber) async {
    await _c.setCustomKey('room_code', code);
    await _c.setCustomKey('player_number', playerNumber);
  }

  /// Breadcrumb: aparece na aba "Registros" do relatório no console.
  static void log(String message) {
    _c.log(message);
    if (kDebugMode) debugPrint('[crashlytics] $message');
  }

  static Future<void> nonFatal(
    Object error,
    StackTrace stack, {
    required String reason,
  }) =>
      _c.recordError(error, stack, reason: reason, fatal: false);

  /// Força um crash real. Usar só na tela de testes (ambiente de desenvolvimento).
  static void forceCrash() => _c.crash();

  static Future<void> sendPending() => _c.sendUnsentReports();
}
