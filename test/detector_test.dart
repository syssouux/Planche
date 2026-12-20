// Tests du détecteur de cases sur des planches synthétiques (test/pages.dart).
// Les valeurs attendues (cases et masques) ont été obtenues avec l'implémentation de référence
// (Kotlin) du même algorithme : si ces tests passent, le portage Dart est fidèle.

import 'package:flutter_test/flutter_test.dart';
import 'package:vignettes/panels/panel_detector.dart';
import 'package:vignettes/panels/steps.dart';

import 'pages.dart';

void expectPanels(List<PanelRect> got, List<List<double>> want, {double tol = 0.012}) {
  expect(got.length, want.length, reason: 'nombre de cases : $got');
  for (var i = 0; i < want.length; i++) {
    final g = got[i].toList();
    for (var k = 0; k < 4; k++) {
      expect((g[k] - want[i][k]).abs() < tol, isTrue, reason: 'case ${i + 1} : ${got[i]} au lieu de ${want[i]}');
    }
  }
}

void main() {
  const p1 = [0.040, 0.028, 0.494, 0.301];
  const p2 = [0.496, 0.028, 0.960, 0.301];
  const p3 = [0.040, 0.303, 0.960, 0.595];
  const p4 = [0.040, 0.598, 0.444, 0.972];
  const p5 = [0.447, 0.598, 0.960, 0.972];

  test('grille avec bulles à cheval sur les gouttières et ciel blanc', () {
    final p = gridPage();
    final r = PanelDetector.detect(p.px, p.w, p.h);
    expect(r.background & 0xFFFFFF, 0xFFFFFF);
    expectPanels(r.panels, [p1, p2, p3, p4, p5]);
    // gouttières nettes : aucune voisine à effacer
    expect(r.masks.length, 5);
    expect(r.masks.every((m) => m == null), isTrue);
  });

  test('ordre manga (droite → gauche)', () {
    final p = gridPage();
    final r = PanelDetector.detect(p.px, p.w, p.h, const DetectorConfig(rightToLeft: true));
    expectPanels(r.panels, [p2, p1, p3, p5, p4]);
  });

  test('fond noir, cases sans cadre', () {
    final p = darkPage();
    final r = PanelDetector.detect(p.px, p.w, p.h);
    expect(r.background & 0xFFFFFF, 0x000000);
    expectPanels(r.panels, [
      [0.040, 0.028, 0.494, 0.490],
      [0.496, 0.028, 0.960, 0.490],
      [0.040, 0.492, 0.494, 0.972],
      [0.496, 0.492, 0.960, 0.972],
    ]);
  });

  test('cases jointives séparées par un filet noir', () {
    final p = sharedBorderPage();
    final r = PanelDetector.detect(p.px, p.w, p.h);
    expect(r.method, contains('filets'));
    expectPanels(r.panels, [
      [0.040, 0.028, 0.505, 0.478],
      [0.495, 0.028, 0.960, 0.478],
      [0.040, 0.480, 0.960, 0.972],
    ]);
    // la marge de chaque case jointive déborde sur sa voisine : ce bord-là est effacé
    final left = r.masks[0]!, right = r.masks[1]!;
    expect(r.masks[2], isNull);
    var nLeft = 0, nRight = 0;
    for (var i = 0; i < left.erase.length; i++) {
      if (left.erase[i] != 0) {
        nLeft++;
        expect(i % left.width >= left.width - 4, isTrue, reason: 'effacement hors du bord droit');
      }
    }
    for (var i = 0; i < right.erase.length; i++) {
      if (right.erase[i] != 0) {
        nRight++;
        expect(i % right.width < 4, isTrue, reason: 'effacement hors du bord gauche');
      }
    }
    expect(nLeft, greaterThan(left.height));
    expect(nRight, greaterThan(right.height));
  });

  test('cases sans cadre (texte + personnage)', () {
    final p = framelessPage();
    final r = PanelDetector.detect(p.px, p.w, p.h);
    expect(r.method, contains('sans-cadre'));
    expectPanels(r.panels, [
      [0.057, 0.110, 0.277, 0.431],
      [0.365, 0.110, 0.585, 0.431],
      [0.673, 0.110, 0.893, 0.431],
    ]);
  });

  test('paysage : paires de cases, la case large reste seule', () {
    const panels = [
      PanelRect(0.05, 0.035, 0.483, 0.294),
      PanelRect(0.507, 0.035, 0.95, 0.294),
      PanelRect(0.05, 0.31, 0.95, 0.588),
      PanelRect(0.05, 0.605, 0.433, 0.965),
      PanelRect(0.457, 0.605, 0.95, 0.965),
    ];
    final land = Steps.build(
      panels: panels,
      pageW: 600,
      pageH: 850,
      viewW: 1440,
      viewH: 720,
      pairInLandscape: true,
      smartPairing: true,
      pagePreview: false,
      gap: 8,
    );
    expect(land.map((s) => s.panels).toList(), [
      [0, 1],
      [2],
      [3, 4],
    ]);
    final portrait = Steps.build(
      panels: panels,
      pageW: 600,
      pageH: 850,
      viewW: 720,
      viewH: 1440,
      pairInLandscape: true,
      smartPairing: true,
      pagePreview: true,
      gap: 8,
    );
    expect(portrait.length, 6);
    expect(portrait.first.isFullPage, isTrue);
    expect(Steps.indexOfPanel(portrait, 3), 4);
  });
}
