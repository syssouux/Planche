// Traitement d'une page dans un isolate : fond blanc sous la transparence, détection des cases
// sur une copie réduite, puis renfort des couleurs pour l'encre électronique.
// Dart pur (testable sans Flutter).

import 'dart:math' as math;
import 'dart:typed_data';

import '../panels/panel_detector.dart';

class PageJob {
  /// pixels RGBA 8 bits (alpha prémultiplié, tel que rendu par ui.Image.toByteData)
  final Uint8List rgba;
  final int width;
  final int height;
  final double saturation;
  final double contrast;
  final double gamma;

  /// null : cases déjà connues, pas de détection
  final DetectorConfig? detector;
  final int workSize;

  const PageJob({
    required this.rgba,
    required this.width,
    required this.height,
    required this.saturation,
    required this.contrast,
    required this.gamma,
    required this.detector,
    required this.workSize,
  });
}

/// Masque d'une case prêt à afficher : couleur de la gouttière là où il faut effacer
/// les morceaux des cases voisines, transparent ailleurs (RGBA, alpha prémultiplié).
class MaskImage {
  final Uint8List rgba;
  final int width;
  final int height;
  const MaskImage(this.rgba, this.width, this.height);
}

class PageJobResult {
  final Uint8List rgba;
  final List<PanelRect>? panels;

  /// alignés sur [panels] ; null pour une case sans voisine à effacer
  final List<MaskImage?>? masks;
  final String? method;
  const PageJobResult(this.rgba, this.panels, this.masks, this.method);
}

PageJobResult processPage(PageJob job) {
  final px = job.rgba;
  final n = job.width * job.height;
  _flattenOnWhite(px, n);
  List<PanelRect>? panels;
  List<PanelMask?>? rawMasks;
  int bg = 0xFFFFFFFF;
  String? method;
  final cfg = job.detector;
  if (cfg != null) {
    final small = downscaleToArgb(px, job.width, job.height, job.workSize);
    final res = PanelDetector.detect(small.pixels, small.width, small.height, cfg);
    panels = res.panels;
    rawMasks = res.masks;
    bg = res.background;
    method = res.method;
  }
  enhance(px, n, job.saturation, job.contrast, job.gamma);
  List<MaskImage?>? masks;
  if (rawMasks != null) {
    // couleur d'effacement = gouttière détectée, avec le même renfort que la page
    final c = Uint8List.fromList([(bg >> 16) & 0xFF, (bg >> 8) & 0xFF, bg & 0xFF, 255]);
    enhance(c, 1, job.saturation, job.contrast, job.gamma);
    masks = [for (final mk in rawMasks) mk == null ? null : maskToRgba(mk, c[0], c[1], c[2])];
  }
  return PageJobResult(px, panels, masks, method);
}

MaskImage maskToRgba(PanelMask mk, int r, int g, int b) {
  final out = Uint8List(mk.width * mk.height * 4);
  for (var i = 0; i < mk.erase.length; i++) {
    if (mk.erase[i] == 0) continue;
    final o = i * 4;
    out[o] = r;
    out[o + 1] = g;
    out[o + 2] = b;
    out[o + 3] = 255;
  }
  return MaskImage(out, mk.width, mk.height);
}

/// Alpha prémultiplié → composé sur blanc, alpha opaque.
void _flattenOnWhite(Uint8List px, int n) {
  for (var i = 0; i < n; i++) {
    final o = i * 4;
    final a = px[o + 3];
    if (a == 255) continue;
    final add = 255 - a;
    px[o] = math.min(255, px[o] + add);
    px[o + 1] = math.min(255, px[o + 1] + add);
    px[o + 2] = math.min(255, px[o + 2] + add);
    px[o + 3] = 255;
  }
}

class ArgbImage {
  final Uint32List pixels;
  final int width;
  final int height;
  const ArgbImage(this.pixels, this.width, this.height);
}

/// Réduction par moyenne de blocs, sortie en 0xAARRGGBB pour le détecteur.
ArgbImage downscaleToArgb(Uint8List rgba, int w, int h, int maxSide) {
  final s = maxSide / math.max(w, h);
  if (s >= 1) {
    final out = Uint32List(w * h);
    for (var i = 0; i < w * h; i++) {
      final o = i * 4;
      out[i] = 0xFF000000 | (rgba[o] << 16) | (rgba[o + 1] << 8) | rgba[o + 2];
    }
    return ArgbImage(out, w, h);
  }
  final sw = math.max(9, (w * s).round());
  final sh = math.max(9, (h * s).round());
  final xs = Int32List(sw + 1);
  for (var x = 0; x <= sw; x++) {
    xs[x] = x * w ~/ sw;
  }
  final ys = Int32List(sh + 1);
  for (var y = 0; y <= sh; y++) {
    ys[y] = y * h ~/ sh;
  }
  final out = Uint32List(sw * sh);
  for (var oy = 0; oy < sh; oy++) {
    final y0 = ys[oy];
    final y1 = math.max(y0 + 1, ys[oy + 1]);
    for (var ox = 0; ox < sw; ox++) {
      final x0 = xs[ox];
      final x1 = math.max(x0 + 1, xs[ox + 1]);
      var r = 0, g = 0, b = 0;
      for (var y = y0; y < y1; y++) {
        var o = (y * w + x0) * 4;
        for (var x = x0; x < x1; x++) {
          r += rgba[o];
          g += rgba[o + 1];
          b += rgba[o + 2];
          o += 4;
        }
      }
      final cnt = (x1 - x0) * (y1 - y0);
      out[oy * sw + ox] = 0xFF000000 | ((r ~/ cnt) << 16) | ((g ~/ cnt) << 8) | (b ~/ cnt);
    }
  }
  return ArgbImage(out, sw, sh);
}

int _c255(int v) => v < 0 ? 0 : (v > 255 ? 255 : v);

/// Saturation, gamma et contraste en une passe (le blanc et le noir purs ne bougent pas).
/// Indispensable sur Kaleido : sans renfort, les aplats de BD sortent délavés.
void enhance(Uint8List px, int n, double saturation, double contrast, double gamma) {
  if (saturation == 1 && contrast == 1 && gamma == 1) return;
  final lut = Uint8List(256);
  for (var v = 0; v < 256; v++) {
    var x = math.pow(v / 255, gamma).toDouble();
    x = (x - 0.5) * contrast + 0.5;
    lut[v] = _c255((x * 255).round());
  }
  final sat = (saturation * 256).round();
  for (var i = 0; i < n; i++) {
    final o = i * 4;
    var r = px[o];
    var g = px[o + 1];
    var b = px[o + 2];
    if (sat != 256) {
      final l = (r * 77 + g * 150 + b * 29) >> 8;
      r = _c255(l + (((r - l) * sat) >> 8));
      g = _c255(l + (((g - l) * sat) >> 8));
      b = _c255(l + (((b - l) * sat) >> 8));
    }
    px[o] = lut[r];
    px[o + 1] = lut[g];
    px[o + 2] = lut[b];
  }
}
