import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vignettes/panels/panel_detector.dart';
import 'package:vignettes/reader/page_pipeline.dart';

import 'pages.dart';

Uint8List toRgba(TestPage p) {
  final out = Uint8List(p.w * p.h * 4);
  for (var i = 0; i < p.w * p.h; i++) {
    final c = p.px[i];
    out[i * 4] = (c >> 16) & 0xFF;
    out[i * 4 + 1] = (c >> 8) & 0xFF;
    out[i * 4 + 2] = c & 0xFF;
    out[i * 4 + 3] = 0xFF;
  }
  return out;
}

void main() {
  test('masque : couleur de gouttière opaque là où il faut effacer, transparent ailleurs', () {
    final m = maskToRgba(PanelMask(2, 1, Uint8List.fromList([1, 0])), 250, 240, 230);
    expect(m.rgba, [250, 240, 230, 255, 0, 0, 0, 0]);
  });

  test('renfort e-ink : blanc et noir intacts, couleurs plus saturées', () {
    final px = Uint8List.fromList([255, 255, 255, 255, 0, 0, 0, 255, 200, 120, 100, 255]);
    enhance(px, 3, 1.5, 1.15, 0.9);
    expect(px.sublist(0, 3), [255, 255, 255]);
    expect(px.sublist(4, 7), [0, 0, 0]);
    expect(px[8] - px[10] > 200 - 100, isTrue);
  });

  test('page complète : réduction + détection dans le traitement', () {
    final p = gridPage();
    // page « rendue » au double de la taille de travail
    final big = TestPage(p.w * 2, p.h * 2);
    for (var y = 0; y < big.h; y++) {
      for (var x = 0; x < big.w; x++) {
        big.px[y * big.w + x] = p.px[(y ~/ 2) * p.w + x ~/ 2];
      }
    }
    final res = processPage(PageJob(
      rgba: toRgba(big),
      width: big.w,
      height: big.h,
      saturation: 1.5,
      contrast: 1.15,
      gamma: 0.9,
      detector: const DetectorConfig(),
      workSize: 800,
    ));
    expect(res.panels, isNotNull);
    expect(res.panels!.length, 5);
    expect(res.masks, isNotNull);
    expect(res.masks!.length, 5);
    expect(res.rgba.length, big.w * big.h * 4);
  });

  test('conversion RGBA → ARGB sans réduction', () {
    final small = downscaleToArgb(Uint8List.fromList([10, 20, 30, 255]), 1, 1, 800);
    expect(small.pixels[0], 0xFF0A141E);
  });
}
