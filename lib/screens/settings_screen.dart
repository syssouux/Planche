import 'dart:io';

import 'package:flutter/material.dart';

import '../app/library.dart';
import '../app/prefs.dart';
import '../app/ui.dart';

/// Réglages ; chaque changement est enregistré aussitôt.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final prefs = Prefs.instance;

  /// valeurs des curseurs pendant le glissement (enregistrées au relâchement)
  final _dragging = <String, double>{};

  Future<void> _setBool(String k, bool v) async {
    await prefs.setBool(k, v);
    if (mounted) setState(() {});
  }

  Future<void> _setInt(String k, int v) async {
    await prefs.setInt(k, v);
    if (mounted) setState(() {});
  }

  Widget _section(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(s.toUpperCase(),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54, letterSpacing: 1)),
      );

  Widget _hint(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Text(s, style: const TextStyle(fontSize: 14, color: Colors.black54)),
      );

  Widget _switch(String label, String key, bool value) => SwitchListTile(
        title: Text(label, style: const TextStyle(color: ink)),
        value: value,
        onChanged: (v) => _setBool(key, v),
      );

  Widget _choice<T extends Object>(String label, T value, Map<T, String> options, ValueChanged<T> onChanged) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: const TextStyle(fontSize: 16, color: ink)),
            const SizedBox(height: 6),
            SegmentedButton<T>(
              showSelectedIcon: false,
              segments: [
                for (final e in options.entries) ButtonSegment<T>(value: e.key, label: Text(e.value)),
              ],
              selected: {value},
              onSelectionChanged: (s) => onChanged(s.first),
            ),
          ],
        ),
      );

  Widget _slider(String label, String key, int value, int lo, int hi, String Function(int) fmt) {
    final raw = _dragging[key] ?? value.toDouble();
    final shown = raw < lo ? lo.toDouble() : (raw > hi ? hi.toDouble() : raw);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$label : ${fmt(shown.round())}', style: const TextStyle(fontSize: 16, color: ink)),
          Slider(
            value: shown,
            min: lo.toDouble(),
            max: hi.toDouble(),
            divisions: hi - lo,
            onChanged: (v) => setState(() => _dragging[key] = v),
            onChangeEnd: (v) {
              _dragging.remove(key);
              _setInt(key, v.round());
            },
          ),
        ],
      ),
    );
  }

  Future<void> _clearCache() async {
    final dir = Directory('${Library.instance.supportDir.path}/cases');
    if (await dir.exists()) await dir.delete(recursive: true);
    final rar = Directory('${Library.instance.cacheDir.path}/rar');
    if (await rar.exists()) await rar.delete(recursive: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pages forcées en entier oubliées, archives CBR à réextraire.')),
    );
  }

  Future<void> _reset() async {
    final ok = await showInstantDialog<bool>(
      context,
      (ctx) => AlertDialog(
        content: const Text('Revenir aux réglages par défaut ?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Non')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Oui')),
        ],
      ),
    );
    if (ok == true) {
      await prefs.reset();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _section('Lecture'),
          _choice<bool>('Sens de lecture', prefs.rightToLeft, const {false: 'Gauche → droite', true: 'Manga'},
              (v) => _setBool(Prefs.kRtl, v)),
          _choice<int>('Orientation', prefs.orientation, const {0: 'Auto', 1: 'Portrait', 2: 'Paysage'},
              (v) => _setInt(Prefs.kOrientation, v)),
          _switch('Paysage : 2 cases côte à côte', Prefs.kPair, prefs.pairInLandscape),
          _switch('… sauf les cases larges (appairage intelligent)', Prefs.kSmartPair, prefs.smartPairing),
          _switch('Masquer les morceaux des cases voisines', Prefs.kHideNeighbors, prefs.hideNeighbors),
          _switch('Montrer la page entière avant ses cases', Prefs.kPreview, prefs.pagePreview),
          _switch('Afficher la progression', Prefs.kProgress, prefs.showProgress),
          _switch('Inverser les zones de tap', Prefs.kTapInvert, prefs.tapInvert),
          if (Platform.isAndroid) _switch('Touches de volume pour tourner', Prefs.kVolume, prefs.volumeKeys),
          if (Platform.isAndroid) _switch('Inverser les touches de volume', Prefs.kVolumeInvert, prefs.volumeInvert),
          _section('Écran couleur e-ink'),
          _slider('Saturation', Prefs.kSaturation, prefs.saturationPct, 0, 250, (v) => '$v %'),
          _slider('Contraste', Prefs.kContrast, prefs.contrastPct, 50, 200, (v) => '$v %'),
          _slider('Éclaircissement des tons moyens', Prefs.kLighten, prefs.lightenPct, 0, 50, (v) => '$v'),
          _switch('Fond noir autour des cases', Prefs.kBlackBg, prefs.blackBackground),
          _slider('Flash anti-rémanence', Prefs.kRefresh, prefs.refreshEvery, 0, 20,
              (v) => v == 0 ? 'jamais' : 'tous les $v écrans'),
          _choice<bool>('Couleur du flash', prefs.flashBlack, const {false: 'Blanc', true: 'Noir'},
              (v) => _setBool(Prefs.kFlashBlack, v)),
          _hint('Saturation 0 % = noir et blanc. Sur Kaleido, 140–180 % redonne des aplats lisibles. '
              'Mettez 100 % / 100 % / 0 sur un écran classique. Le flash noir nettoie mieux la '
              'rémanence, le blanc est plus doux à l\'œil.'),
          _section('Détection des cases'),
          _slider('Tolérance de la couleur de gouttière', Prefs.kTolerance, prefs.bgTolerance, 10, 100, (v) => '$v'),
          _slider('Taille minimale d\'une case', Prefs.kMinPanel, prefs.minPanelPermil, 3, 60,
              (v) => '${(v / 10).toStringAsFixed(1)} % de la page'),
          _slider('Marge autour des cases', Prefs.kMargin, prefs.marginPermil, 0, 30,
              (v) => '${(v / 10).toStringAsFixed(1)} %'),
          _switch('Séparer les cases jointives (filet noir commun)', Prefs.kShared, prefs.sharedBorders),
          _hint('Tolérance plus haute si le papier scanné est jauni ou bruité ; plus basse si des ciels '
              'pâles fuient dans la gouttière.'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ButtonRow([
              InkButton('Vider le cache', _clearCache),
              InkButton('Valeurs par défaut', _reset),
            ]),
          ),
          _section('Aide'),
          _hint('Tap à droite, balayage vers la gauche ou volume bas : écran suivant. '
              'Tap à gauche : précédent. Tap au centre : menu. '
              'Appui long : vue d\'ensemble de la page, touchez une case pour y aller. '
              'Une page mal découpée : menu › « Page entière ici ». '
              'Appui long sur un livre de l\'accueil : le supprimer.'),
        ],
      ),
    );
  }
}
