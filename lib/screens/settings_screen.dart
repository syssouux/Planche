import 'dart:io';

import 'package:flutter/material.dart';

import '../app/library.dart';
import '../app/prefs.dart';
import '../app/ui.dart';
import '../l10n/l10n.dart';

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
          Text(context.t.settingValue(label, fmt(shown.round())), style: const TextStyle(fontSize: 16, color: ink)),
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
      SnackBar(content: Text(context.t.cacheCleared)),
    );
  }

  Future<void> _reset() async {
    final ok = await showInstantDialog<bool>(
      context,
      (ctx) => AlertDialog(
        content: Text(ctx.t.resetQuestion),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(ctx.t.no)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(ctx.t.yes)),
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
    final t = context.t;
    String pct(int v) => '$v %';
    String tenths(int v) => (v / 10).toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(title: Text(t.settings)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _section(t.sectionReading),
          _choice<int>(t.language, prefs.language, {0: t.languageAuto, 1: 'English', 2: 'Français'},
              (v) => _setInt(Prefs.kLanguage, v)),
          _choice<bool>(t.readingDirection, prefs.rightToLeft, {false: t.leftToRight, true: t.manga},
              (v) => _setBool(Prefs.kRtl, v)),
          _choice<int>(t.orientation, prefs.orientation, {0: t.orientationAuto, 1: t.portrait, 2: t.landscape},
              (v) => _setInt(Prefs.kOrientation, v)),
          _switch(t.pairInLandscape, Prefs.kPair, prefs.pairInLandscape),
          _switch(t.smartPairing, Prefs.kSmartPair, prefs.smartPairing),
          _switch(t.hideNeighbors, Prefs.kHideNeighbors, prefs.hideNeighbors),
          _switch(t.pagePreview, Prefs.kPreview, prefs.pagePreview),
          _switch(t.showProgress, Prefs.kProgress, prefs.showProgress),
          _switch(t.tapInvert, Prefs.kTapInvert, prefs.tapInvert),
          if (Platform.isAndroid) _switch(t.volumeKeys, Prefs.kVolume, prefs.volumeKeys),
          if (Platform.isAndroid) _switch(t.volumeInvert, Prefs.kVolumeInvert, prefs.volumeInvert),
          _section(t.sectionEink),
          _slider(t.saturation, Prefs.kSaturation, prefs.saturationPct, 0, 250, pct),
          _slider(t.contrast, Prefs.kContrast, prefs.contrastPct, 50, 200, pct),
          _slider(t.lighten, Prefs.kLighten, prefs.lightenPct, 0, 50, (v) => '$v'),
          _switch(t.blackBackground, Prefs.kBlackBg, prefs.blackBackground),
          _slider(t.flash, Prefs.kRefresh, prefs.refreshEvery, 0, 20, (v) => v == 0 ? t.flashNever : t.flashEvery(v)),
          _choice<bool>(t.flashColor, prefs.flashBlack, {false: t.white, true: t.black},
              (v) => _setBool(Prefs.kFlashBlack, v)),
          _hint(t.einkHint),
          _section(t.sectionDetection),
          _slider(t.tolerance, Prefs.kTolerance, prefs.bgTolerance, 10, 100, (v) => '$v'),
          _slider(t.minPanel, Prefs.kMinPanel, prefs.minPanelPermil, 3, 60, (v) => t.percentOfPage(tenths(v))),
          _slider(t.margin, Prefs.kMargin, prefs.marginPermil, 0, 30, (v) => '${tenths(v)} %'),
          _switch(t.sharedBorders, Prefs.kShared, prefs.sharedBorders),
          _hint(t.detectionHint),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ButtonRow([
              InkButton(t.clearCache, _clearCache),
              InkButton(t.defaults, _reset),
            ]),
          ),
          _section(t.sectionHelp),
          _hint(t.helpText),
        ],
      ),
    );
  }
}
