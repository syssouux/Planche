// Planches synthétiques pour les tests du détecteur (dessinées en mémoire, sans fichier).

import 'dart:typed_data';

class TestPage {
  final int w, h;
  final Uint32List px;

  TestPage(this.w, this.h, [int bg = 0xFFFFFFFF]) : px = Uint32List(w * h)..fillRange(0, w * h, bg);

  void fill(int x0, int y0, int x1, int y1, int c) {
    for (var y = y0 < 0 ? 0 : y0; y < y1 && y < h; y++) {
      for (var x = x0 < 0 ? 0 : x0; x < x1 && x < w; x++) {
        px[y * w + x] = c;
      }
    }
  }

  /// cadre d'épaisseur t à l'intérieur du rectangle [x0,x1)×[y0,y1)
  void frame(int x0, int y0, int x1, int y1, int t, int c) {
    fill(x0, y0, x1, y0 + t, c);
    fill(x0, y1 - t, x1, y1, c);
    fill(x0, y0, x0 + t, y1, c);
    fill(x1 - t, y0, x1, y1, c);
  }

  /// case encadrée de noir, intérieur uni
  void panel(int x0, int y0, int x1, int y1, int c) {
    fill(x0, y0, x1, y1, c);
    frame(x0, y0, x1, y1, 3, 0xFF000000);
  }

  /// ellipse pleine [fillC] avec contour [strokeC] d'épaisseur t
  void ellipse(int cx, int cy, int rx, int ry, int fillC, int strokeC, int t) {
    for (var y = cy - ry; y <= cy + ry; y++) {
      for (var x = cx - rx; x <= cx + rx; x++) {
        if (x < 0 || y < 0 || x >= w || y >= h) continue;
        final dx = (x - cx) / rx, dy = (y - cy) / ry;
        final d = dx * dx + dy * dy;
        if (d > 1) continue;
        final ix = (x - cx) / (rx - t), iy = (y - cy) / (ry - t);
        px[y * w + x] = (ix * ix + iy * iy) <= 1 ? fillC : strokeC;
      }
    }
  }
}

const w = 600, h = 850;

/// 5 cases : 2 + 1 + 2, un ciel blanc dans la 2e, deux bulles à cheval sur les gouttières.
TestPage gridPage() {
  final p = TestPage(w, h);
  p.panel(30, 30, 290, 250, 0xFF6FA8DC);
  p.panel(304, 30, 570, 250, 0xFF93C47D);
  p.fill(307, 33, 567, 140, 0xFFFFFFFF); // ciel blanc
  p.panel(30, 264, 570, 500, 0xFFE69138);
  p.panel(30, 514, 260, 820, 0xFFC27BA0);
  p.panel(274, 514, 570, 820, 0xFFFFD966);
  p.ellipse(297, 90, 50, 28, 0xFFFFFFFF, 0xFF000000, 3);
  p.ellipse(150, 507, 60, 22, 0xFFFFFFFF, 0xFF000000, 3);
  return p;
}

/// 4 cases colorées sans cadre sur fond noir.
TestPage darkPage() {
  final p = TestPage(w, h, 0xFF000000);
  p.fill(30, 30, 290, 410, 0xFF6FA8DC);
  p.fill(304, 30, 570, 410, 0xFF93C47D);
  p.fill(30, 424, 290, 820, 0xFFE69138);
  p.fill(304, 424, 570, 820, 0xFFFFD966);
  return p;
}

/// 2 cases jointives (un seul cadre, filet noir commun) au-dessus d'une case large.
TestPage sharedBorderPage() {
  final p = TestPage(w, h);
  p.fill(30, 30, 570, 400, 0xFF6FA8DC);
  p.fill(300, 30, 570, 400, 0xFF93C47D);
  p.frame(30, 30, 570, 400, 3, 0xFF000000);
  p.fill(298, 30, 302, 400, 0xFF000000);
  p.panel(30, 414, 570, 820, 0xFFE69138);
  return p;
}

/// 3 cases sans cadre (texte + personnage reliés par une queue de bulle), côte à côte.
TestPage framelessPage() {
  final p = TestPage(w, h);
  for (final x0 in [40, 225, 410]) {
    for (var k = 0; k < 7; k++) {
      p.fill(x0, 100 + k * 8, x0 + 120, 103 + k * 8, 0xFF000000);
    }
    final cx = x0 + 60;
    p.fill(cx - 1, 151, cx + 1, 222, 0xFF000000); // queue de bulle
    p.ellipse(cx, 250, 30, 30, 0xFFFFFFFF, 0xFF000000, 3); // tête
    p.fill(cx - 1, 280, cx + 2, 360, 0xFF000000); // corps
    p.fill(cx - 30, 300, cx + 30, 303, 0xFF000000); // bras
  }
  return p;
}
