import 'package:flutter/material.dart';

import 'app/library.dart';
import 'app/prefs.dart';
import 'app/ui.dart';
import 'l10n/l10n.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  await Library.init();
  runApp(const PlancheApp());
}

class PlancheApp extends StatefulWidget {
  const PlancheApp({super.key});

  @override
  State<PlancheApp> createState() => _PlancheAppState();
}

class _PlancheAppState extends State<PlancheApp> {
  static final _theme = einkTheme();
  late int _language = Prefs.instance.language;

  @override
  void initState() {
    super.initState();
    Prefs.instance.addListener(_onPrefs);
  }

  @override
  void dispose() {
    Prefs.instance.removeListener(_onPrefs);
    super.dispose();
  }

  // ne reconstruit l'appli que si la langue change (pas à chaque réglage)
  void _onPrefs() {
    final l = Prefs.instance.language;
    if (l != _language) setState(() => _language = l);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Planche',
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: Duration.zero,
        theme: _theme,
        // anglais par défaut, français si le téléphone est en français (ou forcé dans les réglages)
        locale: Prefs.instance.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const HomeScreen(),
      );
}
