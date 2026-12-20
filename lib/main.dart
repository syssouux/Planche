import 'package:flutter/material.dart';

import 'app/library.dart';
import 'app/prefs.dart';
import 'app/ui.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  await Library.init();
  runApp(const VignettesApp());
}

class VignettesApp extends StatelessWidget {
  const VignettesApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Vignettes',
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: Duration.zero,
        theme: einkTheme(),
        home: const HomeScreen(),
      );
}
