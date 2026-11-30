import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart'; // gerado pelo comando `flutterfire configure`
import 'screens/home_screen.dart';
import 'services/monitoring.dart';
import 'services/player_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Monitoring.init();

  final player = await PlayerService.load();
  await Monitoring.setPlayer(player.id);
  Monitoring.log('app iniciado');

  runApp(Lig4App(player: player));
}

class Lig4App extends StatelessWidget {
  final Player player;

  const Lig4App({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lig 4 Online',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1E4FD8),
        brightness: Brightness.light,
      ),
      home: HomeScreen(player: player),
    );
  }
}
