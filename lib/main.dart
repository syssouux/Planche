import 'package:flutter/material.dart';

import 'app/library.dart';
import 'app/prefs.dart';
import 'app/ui.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  await Library.init();
  runApp(const PlancheApp());
}

class PlancheApp extends StatelessWidget {
  const PlancheApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Planche',
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: Duration.zero,
        theme: einkTheme(),
        home: const HomeScreen(),
      );
}
