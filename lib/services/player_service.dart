import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Jogador local: um ID aleatório gerado na 1ª abertura + o apelido digitado.
/// Não usamos login: o ID só serve para saber quem é o jogador 1 e o 2 na sala.
class Player {
  final String id;
  String name;

  Player({required this.id, required this.name});
}

class PlayerService {
  static const _kId = 'player_id';
  static const _kName = 'player_name';

  static Future<Player> load() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kId);
    if (id == null) {
      id = _randomId();
      await prefs.setString(_kId, id);
    }
    return Player(id: id, name: prefs.getString(_kName) ?? '');
  }

  static Future<void> saveName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, name);
  }

  static String _randomId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}
