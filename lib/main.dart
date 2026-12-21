import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'store.dart';
import 'ui/home_screen.dart';
import 'ui/style.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Store.load();
  Sfx.load();
  runApp(const SottoghiaccioApp());
}

class SottoghiaccioApp extends StatelessWidget {
  const SottoghiaccioApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sottoghiaccio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: Tint.deep,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Tint.panel,
            brightness: Brightness.dark,
          ),
        ),
        home: const HomeScreen(),
      );
}
