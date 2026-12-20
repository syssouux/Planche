import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../panels/panel_detector.dart';
import '../reader/look.dart';

/// Position de lecture d'un livre.
class ReadPos {
  final int page;
  final int panel;
  final int pages;
  final int opened;
  const ReadPos(this.page, this.panel, this.pages, this.opened);

  Map<String, dynamic> toJson() => {'p': page, 'c': panel, 'n': pages, 't': opened};

  static ReadPos? fromJson(Object? o) {
    if (o is! Map) return null;
    final Map<dynamic, dynamic> m = o;
    int v(String k, int d) => (m[k] as num?)?.toInt() ?? d;
    return ReadPos(v('p', 0), v('c', -1), v('n', 0), v('t', 0));
  }
}

/// Réglages (SharedPreferences), lus à chaque usage.
class Prefs extends ChangeNotifier {
  Prefs._(this._sp);

  final SharedPreferencesWithCache _sp;

  static late final Prefs instance;

  static Future<void> init() async {
    final sp = await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions());
    instance = Prefs._(sp);
  }

  static const detectorVersion = 2;

  // clés
  static const kLanguage = 'language';
  static const kRtl = 'rtl';
  static const kOrientation = 'orientation';
  static const kPair = 'pair';
  static const kSmartPair = 'smart_pair';
  static const kPreview = 'preview';
  static const kProgress = 'progress';
  static const kTapInvert = 'tap_invert';
  static const kVolume = 'volume';
  static const kVolumeInvert = 'volume_invert';
  static const kSaturation = 'saturation';
  static const kContrast = 'contrast';
  static const kLighten = 'lighten';
  static const kBlackBg = 'black_bg';
  static const kRefresh = 'refresh';
  static const kFlashBlack = 'flash_black';
  static const kHideNeighbors = 'hide_neighbors';
  static const kTolerance = 'tolerance';
  static const kMinPanel = 'min_panel';
  static const kMargin = 'margin';
  static const kShared = 'shared';

  bool _b(String k, bool d) => _sp.getBool(k) ?? d;
  int _i(String k, int d) => _sp.getInt(k) ?? d;

  Future<void> setBool(String k, bool v) async {
    await _sp.setBool(k, v);
    notifyListeners();
  }

  Future<void> setInt(String k, int v) async {
    await _sp.setInt(k, v);
    notifyListeners();
  }

  /// Revient aux réglages par défaut (les positions de lecture sont gardées).
  Future<void> reset() async {
    for (final k in _sp.keys.where((k) => !k.startsWith('pos:')).toList()) {
      await _sp.remove(k);
    }
    notifyListeners();
  }

  // --- langue de l'interface : 0 = celle du téléphone, 1 = anglais, 2 = français
  int get language => _i(kLanguage, 0);
  Locale? get locale => switch (language) {
        1 => const Locale('en'),
        2 => const Locale('fr'),
        _ => null,
      };

  // --- lecture
  bool get rightToLeft => _b(kRtl, false);

  /// 0 = auto, 1 = portrait, 2 = paysage
  int get orientation => _i(kOrientation, 0);
  bool get pairInLandscape => _b(kPair, true);
  bool get smartPairing => _b(kSmartPair, true);
  bool get pagePreview => _b(kPreview, false);
  bool get showProgress => _b(kProgress, true);
  bool get tapInvert => _b(kTapInvert, false);
  bool get volumeKeys => _b(kVolume, true);
  bool get volumeInvert => _b(kVolumeInvert, false);

  /// efface les morceaux des cases voisines visibles dans le cadre d'une case
  bool get hideNeighbors => _b(kHideNeighbors, true);

  // --- écran e-ink couleur
  int get saturationPct => _i(kSaturation, 150);
  int get contrastPct => _i(kContrast, 115);
  int get lightenPct => _i(kLighten, 10);
  bool get blackBackground => _b(kBlackBg, false);

  /// flash noir tous les N changements d'écran (0 = jamais)
  int get refreshEvery => _i(kRefresh, 8);

  /// couleur du flash : blanc par défaut
  bool get flashBlack => _b(kFlashBlack, false);

  // --- détection
  int get bgTolerance => _i(kTolerance, 48);

  /// aire mini d'une case en dixièmes de % de la page
  int get minPanelPermil => _i(kMinPanel, 12);

  /// marge autour des cases en dixièmes de %
  int get marginPermil => _i(kMargin, 6);
  bool get sharedBorders => _b(kShared, true);

  Look look() => Look(
        saturation: saturationPct / 100,
        contrast: contrastPct / 100,
        gamma: 1 - lightenPct / 100,
        background: blackBackground ? 0xFF000000 : 0xFFFFFFFF,
      );

  DetectorConfig detectorConfig() => DetectorConfig(
        bgTolerance: bgTolerance,
        minPanelAreaFrac: minPanelPermil / 1000,
        marginFrac: marginPermil / 1000,
        rightToLeft: rightToLeft,
        splitOnSharedBorders: sharedBorders,
      );

  /// Change dès qu'un réglage influant sur les cases change → les cases sont recalculées.
  String detectorSignature() =>
      'd$detectorVersion|$bgTolerance|$minPanelPermil|$marginPermil|$sharedBorders|$rightToLeft';

  // --- positions de lecture
  ReadPos? position(String key) {
    final s = _sp.getString('pos:$key');
    if (s == null) return null;
    try {
      return ReadPos.fromJson(jsonDecode(s));
    } catch (_) {
      return null;
    }
  }

  Future<void> savePosition(String key, ReadPos p) => _sp.setString('pos:$key', jsonEncode(p.toJson()));

  Future<void> forgetPosition(String key) => _sp.remove('pos:$key');
}
