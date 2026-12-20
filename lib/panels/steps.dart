import 'dart:math' as math;

import 'panel_detector.dart';

/// Un écran de lecture : une ou deux cases, ou la page entière (liste vide).
/// (ReadStep et non Step, qui existe déjà dans Material.)
class ReadStep {
  final List<int> panels;
  const ReadStep(this.panels);

  static const fullPage = ReadStep([]);

  bool get isFullPage => panels.isEmpty;
  bool contains(int panel) => panels.contains(panel);
}

class Steps {
  Steps._();

  /// Découpe une page en écrans successifs.
  ///  - portrait : une case par écran ;
  ///  - paysage : deux cases côte à côte quand elles y gagnent ; une case large reste
  ///    seule (sinon elle serait affichée deux fois plus petite).
  static List<ReadStep> build({
    required List<PanelRect> panels,
    required double pageW,
    required double pageH,
    required double viewW,
    required double viewH,
    required bool pairInLandscape,
    required bool smartPairing,
    required bool pagePreview,
    required double gap,
  }) {
    if (panels.isEmpty) return const [ReadStep.fullPage];
    final out = <ReadStep>[];
    if (pagePreview && panels.length > 1) out.add(ReadStep.fullPage);
    final landscape = viewW > viewH;
    if (!landscape || !pairInLandscape) {
      for (var i = 0; i < panels.length; i++) {
        out.add(ReadStep([i]));
      }
      return out;
    }
    final slotW = (viewW - gap) / 2;
    bool keepsSize(PanelRect p) {
      final pw = p.width * pageW;
      final ph = p.height * pageH;
      if (pw <= 0 || ph <= 0) return true;
      final alone = math.min(viewW / pw, viewH / ph);
      final half = math.min(slotW / pw, viewH / ph);
      return half >= 0.72 * alone;
    }

    var k = 0;
    while (k < panels.length) {
      if (k + 1 < panels.length && (!smartPairing || (keepsSize(panels[k]) && keepsSize(panels[k + 1])))) {
        out.add(ReadStep([k, k + 1]));
        k += 2;
      } else {
        out.add(ReadStep([k]));
        k += 1;
      }
    }
    return out;
  }

  /// Écran contenant la case [panel] (ou le premier écran).
  static int indexOfPanel(List<ReadStep> steps, int panel) {
    if (panel < 0) return 0;
    final k = steps.indexWhere((s) => s.contains(panel));
    return k >= 0 ? k : 0;
  }
}
