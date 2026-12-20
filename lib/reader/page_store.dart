import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../book/book.dart';
import '../panels/panel_detector.dart';
import 'look.dart';
import 'page_pipeline.dart';

class PageData {
  final int index;
  final ui.Image image;
  final List<PanelRect> panels;

  /// masques des cases voisines, alignés sur [panels] (vide si aucun)
  final List<ui.Image?> masks;
  const PageData(this.index, this.image, this.panels, [this.masks = const []]);

  ui.Image? maskOf(int panel) => panel < masks.length ? masks[panel] : null;

  void dispose() {
    image.dispose();
    for (final m in masks) {
      m?.dispose();
    }
  }
}

/// Rendu des pages + détection des cases, une page à la fois (mémoire bornée).
/// Les images (déjà renforcées pour l'e-ink) sont gardées en LRU. Les cases sont recalculées
/// à chaque chargement (rapide, et nécessaire aux masques) ; seules les pages forcées
/// « en entier » sont mémorisées sur disque.
class PageStore {
  PageStore({
    required this.book,
    required this.cacheFile,
    required this.detector,
    required this.renderSide,
    required this.look,
  }) {
    _loaded = _loadOverrides();
  }

  final Book book;
  final File cacheFile;
  final DetectorConfig detector;
  final int renderSide;
  final Look look;

  /// taille de travail de la détection (grand côté, px)
  static const workSize = 800;
  static const keep = 5;

  final _lru = <int, PageData>{};
  final _inflight = <int, Future<PageData>>{};
  final _overrides = <int, List<PanelRect>>{};
  late final Future<void> _loaded;
  Future<void> _chain = Future<void>.value();
  Timer? _saveTimer;
  bool _closed = false;

  /// page affichée : jamais évincée du cache
  int current = -1;

  int get pageCount => book.pageCount;

  Future<PageData> get(int index) {
    final hit = _lru.remove(index);
    if (hit != null) {
      _lru[index] = hit;
      return Future<PageData>.value(hit);
    }
    final pending = _inflight[index];
    if (pending != null) return pending;
    final f = _enqueue(index);
    _inflight[index] = f;
    f.whenComplete(() {
      _inflight.remove(index);
    }).ignore();
    return f;
  }

  void prefetch(int index) {
    if (_closed || index < 0 || index >= pageCount) return;
    if (_lru.containsKey(index) || _inflight.containsKey(index)) return;
    get(index).ignore();
  }

  /// Force les cases d'une page (ex. « page entière ici »), mémorisé sur disque.
  void setPanels(int index, List<PanelRect> list) {
    _overrides[index] = list;
    final d = _lru[index];
    if (d != null) _lru[index] = PageData(index, d.image, list);
    _scheduleSave();
  }

  /// Revient à la détection automatique pour cette page (au prochain get()).
  void forgetPanels(int index) {
    _overrides.remove(index);
    _lru.remove(index);
    _scheduleSave();
  }

  /// Arrête le stockage ; ferme le livre si [closeBook]. Les images restent valides
  /// (libérées par le ramasse-miettes) pour que l'écran courant reste affiché.
  Future<void> close({required bool closeBook}) async {
    _closed = true;
    _saveTimer?.cancel();
    await _save();
    if (closeBook) {
      try {
        await _chain;
        await book.close();
      } catch (_) {}
    }
  }

  Future<PageData> _enqueue(int index) {
    final f = _chain.then((_) => _load(index));
    _chain = f.then<void>((_) {}, onError: (Object _) {});
    return f;
  }

  Future<PageData> _load(int index) async {
    if (_closed) throw StateError('stockage fermé');
    await _loaded;
    final hit = _lru[index];
    if (hit != null) return hit;

    final raw = await book.render(index, renderSide);
    final w = raw.width, h = raw.height;
    final bd = await raw.toByteData(format: ui.ImageByteFormat.rawRgba);
    raw.dispose();
    if (bd == null) throw const BookException('Rendu de la page impossible');

    final forced = _overrides[index];
    final job = PageJob(
      rgba: bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
      width: w,
      height: h,
      saturation: look.saturation,
      contrast: look.contrast,
      gamma: look.gamma,
      detector: forced == null ? detector : null,
      workSize: workSize,
    );
    final res = await _process(job);
    final img = await _fromPixels(res.rgba, w, h);
    final panels = forced ?? res.panels ?? const [PanelRect.whole];
    final masks = <ui.Image?>[];
    final raws = res.masks;
    if (forced == null && raws != null) {
      for (final m in raws) {
        masks.add(m == null ? null : await _fromPixels(m.rgba, m.width, m.height));
      }
    }
    final data = PageData(index, img, panels, masks);
    if (_closed) return data;
    _lru[index] = data;
    _evict();
    return data;
  }

  static Future<PageJobResult> _process(PageJob job) => Isolate.run(() => processPage(job));

  static Future<ui.Image> _fromPixels(Uint8List px, int w, int h) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, (img) => c.complete(img));
    return c.future;
  }

  void _evict() {
    while (_lru.length > keep) {
      int? victim;
      for (final k in _lru.keys) {
        if (k != current) {
          victim = k;
          break;
        }
      }
      if (victim == null) break;
      _lru.remove(victim)?.dispose();
    }
  }

  // --------------------------------------------------------- pages forcées (disque)

  Future<void> _loadOverrides() async {
    try {
      if (!await cacheFile.exists()) return;
      final o = jsonDecode(await cacheFile.readAsString());
      if (o is! Map) return;
      final pages = o['forcees'];
      if (pages is! Map) return;
      pages.forEach((k, v) {
        final idx = int.tryParse('$k');
        if (idx == null || v is! List) return;
        _overrides[idx] = [for (final r in v) PanelRect.fromList(r as List)];
      });
    } catch (_) {}
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), () {
      _save();
    });
  }

  Future<void> _save() async {
    try {
      if (_overrides.isEmpty && !await cacheFile.exists()) return;
      final pages = <String, dynamic>{
        for (final e in _overrides.entries) '${e.key}': [for (final p in e.value) p.toList()],
      };
      await cacheFile.parent.create(recursive: true);
      final tmp = File('${cacheFile.path}.tmp');
      await tmp.writeAsString(jsonEncode({'forcees': pages}));
      await tmp.rename(cacheFile.path);
    } catch (_) {}
  }
}
