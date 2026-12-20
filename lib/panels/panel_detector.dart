// Détection des cases (vignettes) d'une planche de BD.
//
// Dart pur (aucune dépendance Flutter) : tourne dans un isolate et dans `flutter test`.
// Entrée : pixels ARGB 0xAARRGGBB d'une version réduite de la page (~800 px de grand côté).
// Sortie : rectangles normalisés (0..1), dans l'ordre de lecture.
//
// Principe :
//  1. couleur de gouttière = couleur dominante du pourtour de la page ;
//  2. masque « contenu » = pixels loin de cette couleur, petite fermeture ;
//  3. remplissage depuis les bords : ce que la gouttière n'atteint pas est dans une case
//     (les intérieurs blancs des cases encadrées sont ainsi bouchés) ;
//  4. composantes connexes = cases candidates ;
//  5. redécoupage de chaque candidate par coupes X/Y : une bulle à cheval sur la gouttière
//     qui soude deux cases laisse une bande peu remplie, où l'on coupe ;
//  6. découpe sur filet noir commun (cases jointives sans gouttière) ;
//  7. cases sans cadre : les morceaux proches (texte + dessin) sont regroupés ;
//  8. rattachement des petits morceaux, fusion des chevauchements, ordre de lecture.

import 'dart:math' as math;
import 'dart:typed_data';

/// Case en coordonnées normalisées (fractions de la page).
class PanelRect {
  final double left, top, right, bottom;
  const PanelRect(this.left, this.top, this.right, this.bottom);

  static const whole = PanelRect(0, 0, 1, 1);

  double get width => right - left;
  double get height => bottom - top;

  List<double> toList() => [left, top, right, bottom];

  static PanelRect fromList(List<dynamic> l) => PanelRect(
        (l[0] as num).toDouble(),
        (l[1] as num).toDouble(),
        (l[2] as num).toDouble(),
        (l[3] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is PanelRect && other.left == left && other.top == top && other.right == right && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() =>
      'PanelRect(${left.toStringAsFixed(3)}, ${top.toStringAsFixed(3)}, ${right.toStringAsFixed(3)}, ${bottom.toStringAsFixed(3)})';
}

/// Rectangle entier, bornes x1/y1 exclusives.
class Box {
  final int x0, y0, x1, y1;
  const Box(this.x0, this.y0, this.x1, this.y1);

  int get w => x1 - x0;
  int get h => y1 - y0;
  int get area => w * h;

  Box union(Box o) => Box(math.min(x0, o.x0), math.min(y0, o.y0), math.max(x1, o.x1), math.max(y1, o.y1));

  int intersectArea(Box o) {
    // <int> explicite : sinon math.max, opérande droit de « - », est inféré en num
    final iw = math.min<int>(x1, o.x1) - math.max<int>(x0, o.x0);
    final ih = math.min<int>(y1, o.y1) - math.max<int>(y0, o.y0);
    return (iw > 0 && ih > 0) ? iw * ih : 0;
  }

  int distanceTo(Box o) {
    final dx = math.max<int>(0, math.max<int>(o.x0 - x1, x0 - o.x1));
    final dy = math.max<int>(0, math.max<int>(o.y0 - y1, y0 - o.y1));
    return math.max<int>(dx, dy);
  }

  bool contains(int px, int py) => px >= x0 && px < x1 && py >= y0 && py < y1;

  Box? intersect(Box o) {
    final a0 = math.max<int>(x0, o.x0), b0 = math.max<int>(y0, o.y0);
    final a1 = math.min<int>(x1, o.x1), b1 = math.min<int>(y1, o.y1);
    return (a1 > a0 && b1 > b0) ? Box(a0, b0, a1, b1) : null;
  }

  @override
  String toString() => 'Box($x0,$y0,$x1,$y1)';
}

class DetectorConfig {
  /// distance RVB max à la couleur de fond pour être considéré comme gouttière
  final int bgTolerance;

  /// rayon de fermeture du masque de contenu (px de travail)
  final int closeRadius;

  /// aire mini d'une case, en fraction de la page
  final double minPanelAreaFrac;
  final double minPanelWFrac;
  final double minPanelHFrac;

  /// remplissage max (fraction de la largeur) d'une bande de gouttière lors d'un redécoupage
  final double splitMaxFill;
  final int minGutterPx;

  /// distance max (fraction du grand côté) pour rattacher un petit morceau à une case
  final double attachDistFrac;
  final double minAttachAreaFrac;

  /// rayon de regroupement des morceaux hors case (fraction du grand côté)
  final double groupRadiusFrac;

  /// marge ajoutée autour de chaque case (fraction du grand côté)
  final double marginFrac;

  /// sens de lecture manga
  final bool rightToLeft;

  /// découpe sur filets noirs partagés
  final bool splitOnSharedBorders;

  const DetectorConfig({
    this.bgTolerance = 48,
    this.closeRadius = 1,
    this.minPanelAreaFrac = 0.012,
    this.minPanelWFrac = 0.06,
    this.minPanelHFrac = 0.04,
    this.splitMaxFill = 0.50,
    this.minGutterPx = 2,
    this.attachDistFrac = 0.03,
    this.minAttachAreaFrac = 0.0008,
    this.groupRadiusFrac = 0.008,
    this.marginFrac = 0.006,
    this.rightToLeft = false,
    this.splitOnSharedBorders = true,
  });
}

class DetectionResult {
  final List<PanelRect> panels;

  /// par case : pixels à effacer (morceaux des cases voisines) sur le cadre de la case, ou null
  final List<PanelMask?> masks;
  final int background;
  final String method;
  const DetectionResult(this.panels, this.masks, this.background, this.method);
}

/// Masque d'une case, à la résolution de travail, couvrant exactement son cadre :
/// erase[y * width + x] = 1 pour un pixel appartenant à une autre case.
class PanelMask {
  final int width;
  final int height;
  final Uint8List erase;
  const PanelMask(this.width, this.height, this.erase);
}

class _Comp {
  final int label;
  final Box box;
  final int count;
  _Comp(this.label, this.box, this.count);
}

class _Cluster {
  final Box box;
  final int count;
  final int id;
  _Cluster(this.box, this.count, this.id);
}

class _PoolResult {
  final List<_Cluster> clusters;

  /// groupe de chaque pixel du réservoir (0 ailleurs)
  final Int32List groupOf;
  _PoolResult(this.clusters, this.groupOf);
}

const _partLabel = 0; // pixels d'une composante encadrée
const _partPool = 1; // pixels d'un groupe du réservoir
const _partContent = 2; // pixels de contenu (secours sans cadre)

/// Morceau d'une case : les pixels d'un certain genre, dans une boîte.
class _Part {
  final int kind;
  final int id;
  final Box box;
  _Part(this.kind, this.id, this.box);
}

/// Case candidate : sa boîte et les morceaux qui la composent.
class _Cand {
  Box box;
  final List<_Part> parts;
  _Cand(this.box, this.parts);
}

class _Band {
  final int start, end;
  final double score;
  _Band(this.start, this.end, this.score);
}

class _Span {
  final int first, second;
  _Span(this.first, this.second);
}

class PanelDetector {
  PanelDetector._();

  static DetectionResult detect(Uint32List px, int w, int h, [DetectorConfig cfg = const DetectorConfig()]) {
    if (px.length < w * h || w <= 8 || h <= 8) {
      throw ArgumentError('image trop petite');
    }
    final n = w * h;
    final pageArea = n;

    // 1. fond
    final bg = estimateBackground(px, w, h);
    final br = (bg >> 16) & 0xFF;
    final bgG = (bg >> 8) & 0xFF;
    final bb = bg & 0xFF;
    final tol2 = cfg.bgTolerance * cfg.bgTolerance;
    final bgLum = (br * 299 + bgG * 587 + bb * 114) ~/ 1000;

    // 2. contenu
    final content = Uint8List(n);
    for (var i = 0; i < n; i++) {
      final c = px[i];
      final dr = ((c >> 16) & 0xFF) - br;
      final dg = ((c >> 8) & 0xFF) - bgG;
      final db = (c & 0xFF) - bb;
      if (dr * dr + dg * dg + db * db > tol2) content[i] = 1;
    }
    final closed = cfg.closeRadius > 0 ? _dilate(content, w, h, cfg.closeRadius) : content;

    // 3. fond atteignable depuis les bords
    final outside = _floodFromBorders(closed, w, h);

    // 4. composantes connexes du masque rempli
    final inside = Uint8List(n);
    for (var i = 0; i < n; i++) {
      if (outside[i] == 0) inside[i] = 1;
    }
    final labels = Int32List(n);
    final comps = _labelComponents(w, h, labels, inside);

    final minArea = (cfg.minPanelAreaFrac * pageArea).toInt();
    final minW = math.max(4, (cfg.minPanelWFrac * w).toInt());
    final minH = math.max(4, (cfg.minPanelHFrac * h).toInt());

    bool panelSized(Box b) => b.w >= minW && b.h >= minH && b.area >= minArea;

    // cases encadrées = grandes composantes « pleines » ; le reste (texte, bulles hors case,
    // dessins sans cadre, numéros de page...) part dans un réservoir regroupé plus loin
    final framed = <_Comp>[];
    final isPool = Uint8List(comps.length + 1);
    for (final c in comps) {
      if (panelSized(c.box) && c.count >= minArea * 0.4 && c.count >= 0.45 * c.box.area) {
        framed.add(c);
      } else {
        isPool[c.label] = 1;
      }
    }

    // 5. redécoupage de chaque case encadrée ; les profils comptent aussi les autres cases
    //    encadrées (une bulle qui soude une grande case à une petite reste une vallée)
    var panels = <_Cand>[];
    final isFramed = Uint8List(comps.length + 1);
    for (final c in framed) {
      isFramed[c.label] = 1;
    }
    for (final c in framed) {
      final leaves = <Box>[];
      _splitComponent(labels, isFramed, w, c, cfg, minW, minH, minArea ~/ 2, leaves);
      for (final l in leaves) {
        panels.add(_Cand(l, [_Part(_partLabel, c.label, l)]));
      }
    }
    var method = 'contours';

    // 6. filets partagés (cases jointives)
    if (cfg.splitOnSharedBorders && bgLum > 128 && panels.isNotEmpty) {
      final lum = Uint8List(n);
      for (var i = 0; i < n; i++) {
        final c = px[i];
        lum[i] = (((c >> 16) & 0xFF) * 299 + ((c >> 8) & 0xFF) * 587 + (c & 0xFF) * 114) ~/ 1000;
      }
      final out = <_Cand>[];
      for (final p in panels) {
        final boxes = <Box>[];
        _splitOnDarkLines(lum, w, h, p.box, minW, minH, boxes, 0);
        if (boxes.length == 1) {
          out.add(p);
          continue;
        }
        if (!method.contains('filets')) method += '+filets';
        for (final bx in boxes) {
          out.add(_Cand(bx, [for (final part in p.parts) _Part(part.kind, part.id, part.box.intersect(bx) ?? bx)]));
        }
      }
      panels = out;
    }

    // 7. regroupement du réservoir : texte + dessin proches = case sans cadre ;
    //    un groupe posé sur une case lui appartient (pour le masquage des voisines)
    final pool = _groupPool(labels, isPool, w, h, math.max(2, (cfg.groupRadiusFrac * math.max(w, h)).toInt()));
    final leftovers = <_Cluster>[];
    final frameless = <_Cand>[];
    for (final cl in pool.clusters) {
      final b = cl.box;
      final cx = (b.x0 + b.x1) ~/ 2;
      final cy = (b.y0 + b.y1) ~/ 2;
      _Cand? host;
      for (final p in panels) {
        if (p.box.contains(cx, cy) || p.box.intersectArea(b) > 0.5 * b.area) {
          host = p;
          break;
        }
      }
      if (host != null) {
        host.parts.add(_Part(_partPool, cl.id, b));
      } else if (panelSized(b) && cl.count >= minArea * 0.05) {
        frameless.add(_Cand(b, [_Part(_partPool, cl.id, b)]));
      } else {
        leftovers.add(cl);
      }
    }
    if (frameless.isNotEmpty) {
      method += '+sans-cadre';
      _absorbIntoFrameless(frameless, panels);
      panels.addAll(frameless);
    }

    // 7b. secours : page entièrement sans cadre et mal séparée
    if (panels.length <= 1) {
      final tight = _tightBox(closed, w, Box(0, 0, w, h));
      if (tight != null) {
        final leaves = <Box>[];
        final gMinX = math.max(3, (0.012 * w).toInt());
        final gMinY = math.max(3, (0.012 * h).toInt());
        _xyCutRaw(closed, w, tight, minW, minH, gMinX, gMinY, leaves, 0);
        final good = leaves.where((b) => b.area >= minArea ~/ 2).toList();
        if (good.length >= 2) {
          panels = [
            for (final b in good) _Cand(b, [_Part(_partContent, 0, b)])
          ];
          method = 'xy';
        }
      }
    }

    // 8a. rattachement des petits morceaux proches (bulles hors case)
    if (panels.isNotEmpty) {
      final attachDist = (cfg.attachDistFrac * math.max(w, h)).toInt();
      final minAttach = (cfg.minAttachAreaFrac * pageArea).toInt();
      for (final cl in leftovers) {
        if (cl.count < minAttach) continue;
        final b = cl.box;
        final cx = (b.x0 + b.x1) ~/ 2;
        final cy = (b.y0 + b.y1) ~/ 2;
        if (panels.any((p) => p.box.contains(cx, cy))) continue;
        var best = -1;
        var bestD = 1 << 30;
        for (var i = 0; i < panels.length; i++) {
          final d = panels[i].box.distanceTo(b);
          if (d < bestD) {
            bestD = d;
            best = i;
          }
        }
        if (best >= 0 && bestD <= attachDist) {
          // on n'agrandit pas une case au point de la souder à une voisine
          final u = panels[best].box.union(b);
          var collides = false;
          for (var j = 0; j < panels.length; j++) {
            if (j != best && u.intersectArea(panels[j].box) > 0.15 * panels[j].box.area) {
              collides = true;
              break;
            }
          }
          if (!collides) {
            panels[best].box = u;
            panels[best].parts.add(_Part(_partPool, cl.id, b));
          }
        }
      }
    }

    // 8b. fusion des chevauchements forts
    panels = _mergeOverlaps(panels);

    if (panels.isEmpty) {
      final t = _tightBox(closed, w, Box(0, 0, w, h)) ?? Box(0, 0, w, h);
      panels = [
        _Cand(t, [_Part(_partContent, 0, t)])
      ];
      method = 'page';
    }

    // 8c. ordre de lecture
    final tolX = math.max(2, (0.02 * w).toInt());
    final tolY = math.max(2, (0.02 * h).toInt());
    final ordered = _readingOrder(panels, cfg.rightToLeft, tolX, tolY);

    // 9. cadrage (marge) et masque des voisines : chaque pixel est attribué à une case ;
    //    dans le cadre d'une case, les pixels des autres cases (+1 px) sont à effacer
    final owner = Int32List(n)..fillRange(0, n, -1);
    for (var pi = 0; pi < ordered.length; pi++) {
      for (final part in ordered[pi].parts) {
        final b = part.box;
        for (var y = b.y0; y < b.y1; y++) {
          final base = y * w;
          for (var x = b.x0; x < b.x1; x++) {
            final i = base + x;
            if (owner[i] != -1) continue;
            final bool hit;
            if (part.kind == _partLabel) {
              hit = labels[i] == part.id;
            } else if (part.kind == _partPool) {
              hit = pool.groupOf[i] == part.id;
            } else {
              hit = closed[i] != 0;
            }
            if (hit) owner[i] = pi;
          }
        }
      }
    }
    final m = cfg.marginFrac * math.max(w, h);
    final rects = <PanelRect>[];
    final masks = <PanelMask?>[];
    for (var pi = 0; pi < ordered.length; pi++) {
      final b = ordered[pi].box;
      final cx0 = _clampInt((b.x0 - m).floor(), 0, w - 1);
      final cy0 = _clampInt((b.y0 - m).floor(), 0, h - 1);
      final cx1 = _clampInt((b.x1 + m).ceil(), cx0 + 1, w);
      final cy1 = _clampInt((b.y1 + m).ceil(), cy0 + 1, h);
      rects.add(PanelRect(cx0 / w, cy0 / h, cx1 / w, cy1 / h));
      final cw = cx1 - cx0;
      final ch = cy1 - cy0;
      final erase = Uint8List(cw * ch);
      var any = false;
      for (var y = 0; y < ch; y++) {
        final gy = cy0 + y;
        for (var x = 0; x < cw; x++) {
          final gx = cx0 + x;
          if (owner[gy * w + gx] == pi) continue;
          var hit = false;
          for (var dy = -1; dy <= 1 && !hit; dy++) {
            final yy = gy + dy;
            if (yy < 0 || yy >= h) continue;
            for (var dx = -1; dx <= 1; dx++) {
              final xx = gx + dx;
              if (xx < 0 || xx >= w) continue;
              final o = owner[yy * w + xx];
              if (o >= 0 && o != pi) {
                hit = true;
                break;
              }
            }
          }
          if (hit) {
            erase[y * cw + x] = 1;
            any = true;
          }
        }
      }
      masks.add(any ? PanelMask(cw, ch, erase) : null);
    }
    return DetectionResult(rects, masks, bg, method);
  }

  static int _clampInt(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);


  // ------------------------------------------------------------------ fond

  /// Couleur dominante du pourtour (histogramme 5 bits/canal).
  static int estimateBackground(Uint32List px, int w, int h) {
    final band = math.max(2, (math.min(w, h) * 0.02).toInt());
    final counts = Int32List(32768);
    final sr = Int32List(32768);
    final sg = Int32List(32768);
    final sb = Int32List(32768);
    var total = 0;
    var whiteN = 0;
    var wr = 0, wg = 0, wb = 0;
    for (var y = 0; y < h; y++) {
      final inBandY = y < band || y >= h - band;
      var x = 0;
      while (x < w) {
        if (!inBandY && x == band) {
          x = math.max(w - band, band + 1);
          continue;
        }
        final c = px[y * w + x];
        final r = (c >> 16) & 0xFF;
        final g = (c >> 8) & 0xFF;
        final b = c & 0xFF;
        final k = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3);
        counts[k]++;
        sr[k] += r;
        sg[k] += g;
        sb[k] += b;
        total++;
        final mn = math.min(r, math.min(g, b));
        final mx = math.max(r, math.max(g, b));
        if (mn >= 200 && mx - mn <= 30) {
          whiteN++;
          wr += r;
          wg += g;
          wb += b;
        }
        x++;
      }
    }
    var best = 0;
    for (var k = 1; k < 32768; k++) {
      if (counts[k] > counts[best]) best = k;
    }
    // regroupe les cases voisines de l'histogramme (bruit JPEG, papier légèrement teinté)
    final bR = best >> 10;
    final bG = (best >> 5) & 31;
    final bB = best & 31;
    var cN = 0, cR = 0, cG = 0, cB = 0;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dg = -1; dg <= 1; dg++) {
        for (var db = -1; db <= 1; db++) {
          final r = bR + dr, g = bG + dg, b = bB + db;
          if (r < 0 || r > 31 || g < 0 || g > 31 || b < 0 || b > 31) continue;
          final k = (r << 10) | (g << 5) | b;
          cN += counts[k];
          cR += sr[k];
          cG += sg[k];
          cB += sb[k];
        }
      }
    }
    if (cN == 0) return 0xFFFFFFFF;
    var outR = cR ~/ cN, outG = cG ~/ cN, outB = cB ~/ cN;
    final lum = (outR * 299 + outG * 587 + outB * 114) ~/ 1000;
    // pourtour couvert par du dessin (pleine page) ou par des cadres collés au bord :
    // on préfère le blanc s'il est bien présent (les vraies gouttières noires couvrent tout le bord)
    final whiteShare = whiteN / math.max(1, total);
    if (whiteN > 0 && ((lum >= 51 && lum <= 199 && whiteShare >= 0.15) || (lum <= 50 && whiteShare >= 0.3))) {
      outR = wr ~/ whiteN;
      outG = wg ~/ whiteN;
      outB = wb ~/ whiteN;
    }
    return 0xFF000000 | (outR << 16) | (outG << 8) | outB;
  }

  // ------------------------------------------------------------- morpho

  static Uint8List _dilate(Uint8List src, int w, int h, int r) {
    final tmp = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final base = y * w;
      var cnt = 0;
      for (var x = 0; x < math.min(r, w); x++) {
        if (src[base + x] != 0) cnt++;
      }
      for (var x = 0; x < w; x++) {
        final add = x + r;
        if (add < w && src[base + add] != 0) cnt++;
        final rem = x - r - 1;
        if (rem >= 0 && src[base + rem] != 0) cnt--;
        if (cnt > 0) tmp[base + x] = 1;
      }
    }
    final out = Uint8List(w * h);
    for (var x = 0; x < w; x++) {
      var cnt = 0;
      for (var y = 0; y < math.min(r, h); y++) {
        if (tmp[y * w + x] != 0) cnt++;
      }
      for (var y = 0; y < h; y++) {
        final add = y + r;
        if (add < h && tmp[add * w + x] != 0) cnt++;
        final rem = y - r - 1;
        if (rem >= 0 && tmp[rem * w + x] != 0) cnt--;
        if (cnt > 0) out[y * w + x] = 1;
      }
    }
    return out;
  }

  static Uint8List _floodFromBorders(Uint8List content, int w, int h) {
    final outside = Uint8List(w * h);
    final q = Int32List(w * h);
    var head = 0, tail = 0;
    void seed(int i) {
      if (content[i] == 0 && outside[i] == 0) {
        outside[i] = 1;
        q[tail++] = i;
      }
    }

    for (var x = 0; x < w; x++) {
      seed(x);
      seed((h - 1) * w + x);
    }
    for (var y = 0; y < h; y++) {
      seed(y * w);
      seed(y * w + w - 1);
    }
    while (head < tail) {
      final i = q[head++];
      final x = i % w;
      final y = i ~/ w;
      if (x > 0) seed(i - 1);
      if (x < w - 1) seed(i + 1);
      if (y > 0) seed(i - w);
      if (y < h - 1) seed(i + w);
    }
    return outside;
  }

  // --------------------------------------------------- composantes connexes

  /// Composantes 8-connexes des pixels où fg != 0 ; numérote [labels] à partir de 1.
  static List<_Comp> _labelComponents(int w, int h, Int32List labels, Uint8List fg) {
    final comps = <_Comp>[];
    final q = Int32List(w * h);
    var next = 1;
    for (var start = 0; start < w * h; start++) {
      if (labels[start] != 0 || fg[start] == 0) continue;
      final lab = next++;
      var head = 0, tail = 0;
      labels[start] = lab;
      q[tail++] = start;
      var x0 = w, y0 = h, x1 = -1, y1 = -1;
      var cnt = 0;
      while (head < tail) {
        final i = q[head++];
        final x = i % w;
        final y = i ~/ w;
        cnt++;
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
        for (var dy = -1; dy <= 1; dy++) {
          final yy = y + dy;
          if (yy < 0 || yy >= h) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final xx = x + dx;
            if (xx < 0 || xx >= w) continue;
            final j = yy * w + xx;
            if (labels[j] == 0 && fg[j] != 0) {
              labels[j] = lab;
              q[tail++] = j;
            }
          }
        }
      }
      comps.add(_Comp(lab, Box(x0, y0, x1 + 1, y1 + 1), cnt));
    }
    return comps;
  }

  /// Une case sans cadre est un nuage de morceaux : deux nuages qui se chevauchent sont la
  /// même case, et une petite case encadrée qui empiète sur un nuage (écran, panneau dessiné
  /// dans la case) lui appartient.
  static void _absorbIntoFrameless(List<_Cand> fl, List<_Cand> framedPanels) {
    var changed = true;
    while (changed) {
      changed = false;
      outer:
      for (var i = 0; i < fl.length; i++) {
        for (var j = i + 1; j < fl.length; j++) {
          if (fl[i].box.intersectArea(fl[j].box) > 0) {
            fl[i].box = fl[i].box.union(fl[j].box);
            fl[i].parts.addAll(fl[j].parts);
            fl.removeAt(j);
            changed = true;
            break outer;
          }
        }
        for (var j = 0; j < framedPanels.length; j++) {
          final p = framedPanels[j];
          if (p.box.area < fl[i].box.area && p.box.intersectArea(fl[i].box) > 0) {
            fl[i].box = fl[i].box.union(p.box);
            fl[i].parts.addAll(p.parts);
            framedPanels.removeAt(j);
            changed = true;
            break outer;
          }
        }
      }
    }
  }

  /// Regroupe par dilatation les pixels des composantes du réservoir.
  static _PoolResult _groupPool(Int32List labels, Uint8List isPool, int w, int h, int r) {
    final n = w * h;
    final mask = Uint8List(n);
    var any = false;
    for (var i = 0; i < n; i++) {
      final l = labels[i];
      if (l != 0 && isPool[l] != 0) {
        mask[i] = 1;
        any = true;
      }
    }
    if (!any) return _PoolResult(const [], Int32List(n));
    final grown = _dilate(mask, w, h, r);
    final gl = Int32List(n);
    final groups = _labelComponents(w, h, gl, grown);
    final k = groups.length + 1;
    final x0 = Int32List(k)..fillRange(0, k, 1 << 30);
    final y0 = Int32List(k)..fillRange(0, k, 1 << 30);
    final x1 = Int32List(k)..fillRange(0, k, -1);
    final y1 = Int32List(k)..fillRange(0, k, -1);
    final cnt = Int32List(k);
    for (var i = 0; i < n; i++) {
      if (mask[i] == 0) continue;
      final g = gl[i];
      final x = i % w;
      final y = i ~/ w;
      if (x < x0[g]) x0[g] = x;
      if (x > x1[g]) x1[g] = x;
      if (y < y0[g]) y0[g] = y;
      if (y > y1[g]) y1[g] = y;
      cnt[g]++;
    }
    final out = <_Cluster>[];
    for (var g = 1; g < k; g++) {
      if (cnt[g] > 0) out.add(_Cluster(Box(x0[g], y0[g], x1[g] + 1, y1[g] + 1), cnt[g], g));
    }
    final groupOf = Int32List(n);
    for (var i = 0; i < n; i++) {
      if (mask[i] != 0) groupOf[i] = gl[i];
    }
    return _PoolResult(out, groupOf);
  }

  // ------------------------------------------------ redécoupage d'une candidate

  static void _splitComponent(Int32List labels, Uint8List isFramed, int w, _Comp c, DetectorConfig cfg, int minW,
      int minH, int minCount, List<Box> out) {
    final b = c.box;
    final mw = b.w, mh = b.h;
    final mask = Uint8List(mw * mh);
    final prof = Uint8List(mw * mh);
    for (var y = 0; y < mh; y++) {
      final src = (b.y0 + y) * w + b.x0;
      final dst = y * mw;
      for (var x = 0; x < mw; x++) {
        final l = labels[src + x];
        if (l == c.label) mask[dst + x] = 1;
        if (l != 0 && isFramed[l] != 0) prof[dst + x] = 1;
      }
    }
    final local = <Box>[];
    _splitRegion(mask, prof, mw, Box(0, 0, mw, mh), cfg, minW, minH, minCount, local, 0);
    for (final l in local) {
      out.add(Box(l.x0 + b.x0, l.y0 + b.y0, l.x1 + b.x0, l.y1 + b.y0));
    }
  }

  /// [mask] : pixels de la composante (boîtes englobantes) ; [prof] : pixels comptés dans les profils.
  static void _splitRegion(Uint8List mask, Uint8List prof, int mw, Box r, DetectorConfig cfg, int minW, int minH,
      int minCount, List<Box> out, int depth) {
    final t = _tightBox(mask, mw, r);
    if (t == null) return;
    if (depth > 16 || (t.w < 2 * minW && t.h < 2 * minH)) {
      out.add(t);
      return;
    }
    final rows = Int32List(t.h);
    final cols = Int32List(t.w);
    for (var y = t.y0; y < t.y1; y++) {
      final base = y * mw;
      var cnt = 0;
      for (var x = t.x0; x < t.x1; x++) {
        if (prof[base + x] != 0) {
          cnt++;
          cols[x - t.x0]++;
        }
      }
      rows[y - t.y0] = cnt;
    }
    final hb = _bestBand(rows, t.w, cfg.splitMaxFill, cfg.minGutterPx, minH, minCount);
    final vb = _bestBand(cols, t.h, cfg.splitMaxFill, cfg.minGutterPx, minW, minCount);
    if (hb == null && vb == null) {
      out.add(t);
      return;
    }
    final bool useH;
    if (hb == null) {
      useH = false;
    } else if (vb == null) {
      useH = true;
    } else {
      useH = hb.score <= vb.score + 0.02;
    }
    if (useH) {
      final band = hb!;
      _splitRegion(mask, prof, mw, Box(t.x0, t.y0, t.x1, t.y0 + band.start), cfg, minW, minH, minCount, out, depth + 1);
      _splitRegion(mask, prof, mw, Box(t.x0, t.y0 + band.end, t.x1, t.y1), cfg, minW, minH, minCount, out, depth + 1);
    } else {
      final band = vb!;
      _splitRegion(mask, prof, mw, Box(t.x0, t.y0, t.x0 + band.start, t.y1), cfg, minW, minH, minCount, out, depth + 1);
      _splitRegion(mask, prof, mw, Box(t.x0 + band.end, t.y0, t.x1, t.y1), cfg, minW, minH, minCount, out, depth + 1);
    }
  }

  /// Bande intérieure la moins remplie (vallée nette entre deux parties « pleines »)
  /// qui laisse de part et d'autre une partie d'au moins [minPart].
  static _Band? _bestBand(Int32List profile, int span, double maxFill, int minLen, int minPart, int minCount) {
    final n = profile.length;
    if (n < 2 * minPart + minLen) return null;
    // vallée : ligne moins remplie que la moitié de la ligne la plus pleine de chaque côté
    final pre = Int32List(n);
    final suf = Int32List(n);
    var m = 0;
    for (var k = 0; k < n; k++) {
      m = math.max(m, profile[k]);
      pre[k] = m;
    }
    m = 0;
    for (var k = n - 1; k >= 0; k--) {
      m = math.max(m, profile[k]);
      suf[k] = m;
    }
    final absThr = maxFill * span;
    bool low(int k) => profile[k] <= absThr && profile[k] * 2 <= math.min(pre[k], suf[k]);
    final cum = List<int>.filled(n + 1, 0);
    for (var k = 0; k < n; k++) {
      cum[k + 1] = cum[k] + profile[k];
    }
    _Band? best;
    var i = 0;
    while (i < n) {
      if (!low(i)) {
        i++;
        continue;
      }
      final s = i;
      while (i < n && low(i)) {
        i++;
      }
      final e = i;
      if (e - s < minLen || s < minPart || n - e < minPart) continue;
      // chaque côté doit contenir une vraie case
      if (cum[s] < minCount || cum[n] - cum[e] < minCount) continue;
      final maxL = pre[s - 1];
      final maxR = suf[e];
      if (!_sideIsSolid(profile, 0, s, maxL) || !_sideIsSolid(profile, e, n, maxR)) continue;
      final denom = (e - s) * math.min<int>(maxL, maxR);
      if (denom <= 0) continue;
      final score = (cum[e] - cum[s]) / denom;
      if (best == null ||
          score < best.score - 1e-4 ||
          (score <= best.score + 1e-4 && e - s > best.end - best.start)) {
        best = _Band(s, e, score);
      }
    }
    return best;
  }

  static bool _sideIsSolid(Int32List profile, int from, int to, int sideMax) {
    var solid = 0;
    final thr = 0.6 * sideMax;
    for (var k = from; k < to; k++) {
      if (profile[k] >= thr) solid++;
    }
    return solid >= math.max(2, (to - from) ~/ 4);
  }

  // -------------------------------------------------- filets noirs partagés

  static void _splitOnDarkLines(
      Uint8List lum, int w, int h, Box b, int minW, int minH, List<Box> out, int depth) {
    if (depth > 8 || (b.w < 2 * minW && b.h < 2 * minH)) {
      out.add(b);
      return;
    }
    const dark = 90;
    final rowDark = Int32List(b.h);
    final colDark = Int32List(b.w);
    for (var y = b.y0; y < b.y1; y++) {
      final base = y * w;
      var c = 0;
      for (var x = b.x0; x < b.x1; x++) {
        if (lum[base + x] < dark) {
          c++;
          colDark[x - b.x0]++;
        }
      }
      rowDark[y - b.y0] = c;
    }
    final maxThick = math.max(2, (0.012 * math.max(w, h)).toInt());
    final hl = _findLine(rowDark, b.w, minH, maxThick);
    final vl = _findLine(colDark, b.h, minW, maxThick);
    if (hl != null) {
      _splitOnDarkLines(lum, w, h, Box(b.x0, b.y0, b.x1, b.y0 + hl.first), minW, minH, out, depth + 1);
      _splitOnDarkLines(lum, w, h, Box(b.x0, b.y0 + hl.second, b.x1, b.y1), minW, minH, out, depth + 1);
    } else if (vl != null) {
      _splitOnDarkLines(lum, w, h, Box(b.x0, b.y0, b.x0 + vl.first, b.y1), minW, minH, out, depth + 1);
      _splitOnDarkLines(lum, w, h, Box(b.x0 + vl.second, b.y0, b.x1, b.y1), minW, minH, out, depth + 1);
    } else {
      out.add(b);
    }
  }

  /// Ligne sombre fine couvrant ≥ 95 % de la largeur, entourée de lignes nettement moins sombres.
  static _Span? _findLine(Int32List profile, int span, int minPart, int maxThick) {
    final n = profile.length;
    final thr = (0.95 * span).toInt();
    final calm = (0.5 * span).toInt();
    var i = minPart;
    while (i < n - minPart) {
      if (profile[i] < thr) {
        i++;
        continue;
      }
      final s = i;
      while (i < n && profile[i] >= thr) {
        i++;
      }
      final e = i;
      if (e - s > maxThick) continue;
      if (n - e < minPart) return null;
      final before = s - 2;
      final after = e + 1;
      if (before >= 0 && after < n && profile[before] < calm && profile[after] < calm) return _Span(s, e);
    }
    return null;
  }

  // --------------------------------------------------------- sans cadre

  static void _xyCutRaw(Uint8List mask, int w, Box r, int minW, int minH, int gMinX, int gMinY, List<Box> out,
      int depth) {
    final t = _tightBox(mask, w, r);
    if (t == null) return;
    if (depth > 16) {
      out.add(t);
      return;
    }
    final rows = Int32List(t.h);
    final cols = Int32List(t.w);
    for (var y = t.y0; y < t.y1; y++) {
      final base = y * w;
      var cnt = 0;
      for (var x = t.x0; x < t.x1; x++) {
        if (mask[base + x] != 0) {
          cnt++;
          cols[x - t.x0]++;
        }
      }
      rows[y - t.y0] = cnt;
    }
    final hb = _emptyBand(rows, (0.005 * t.w).toInt(), gMinY, minH);
    final vb = _emptyBand(cols, (0.005 * t.h).toInt(), gMinX, minW);
    if (hb == null && vb == null) {
      out.add(t);
      return;
    }
    final bool useH;
    if (hb == null) {
      useH = false;
    } else if (vb == null) {
      useH = true;
    } else {
      useH = (hb.second - hb.first) / t.h >= (vb.second - vb.first) / t.w * 0.8;
    }
    if (useH) {
      _xyCutRaw(mask, w, Box(t.x0, t.y0, t.x1, t.y0 + hb!.first), minW, minH, gMinX, gMinY, out, depth + 1);
      _xyCutRaw(mask, w, Box(t.x0, t.y0 + hb.second, t.x1, t.y1), minW, minH, gMinX, gMinY, out, depth + 1);
    } else {
      _xyCutRaw(mask, w, Box(t.x0, t.y0, t.x0 + vb!.first, t.y1), minW, minH, gMinX, gMinY, out, depth + 1);
      _xyCutRaw(mask, w, Box(t.x0 + vb.second, t.y0, t.x1, t.y1), minW, minH, gMinX, gMinY, out, depth + 1);
    }
  }

  /// Bande la plus large quasi vide (≤ maxCount px), avec des parties ≥ minPart de chaque côté.
  static _Span? _emptyBand(Int32List profile, int maxCount, int minLen, int minPart) {
    final n = profile.length;
    _Span? best;
    var i = 0;
    while (i < n) {
      if (profile[i] > maxCount) {
        i++;
        continue;
      }
      final s = i;
      while (i < n && profile[i] <= maxCount) {
        i++;
      }
      final e = i;
      if (e - s < minLen || s < minPart || n - e < minPart) continue;
      if (best == null || e - s > best.second - best.first) best = _Span(s, e);
    }
    return best;
  }

  // --------------------------------------------------------- utilitaires

  static Box? _tightBox(Uint8List mask, int mw, Box r) {
    var x0 = 1 << 30, y0 = 1 << 30, x1 = -1, y1 = -1;
    for (var y = r.y0; y < r.y1; y++) {
      final base = y * mw;
      for (var x = r.x0; x < r.x1; x++) {
        if (mask[base + x] != 0) {
          if (x < x0) x0 = x;
          if (x > x1) x1 = x;
          if (y < y0) y0 = y;
          if (y > y1) y1 = y;
        }
      }
    }
    return x1 < 0 ? null : Box(x0, y0, x1 + 1, y1 + 1);
  }

  static List<_Cand> _mergeOverlaps(List<_Cand> input) {
    final list = List<_Cand>.of(input);
    var changed = true;
    while (changed) {
      changed = false;
      loop:
      for (var i = 0; i < list.length; i++) {
        for (var j = i + 1; j < list.length; j++) {
          final a = list[i], b = list[j];
          if (a.box.intersectArea(b.box) > 0.25 * math.min<int>(a.box.area, b.box.area)) {
            list[i] = _Cand(a.box.union(b.box), [...a.parts, ...b.parts]);
            list.removeAt(j);
            changed = true;
            break loop;
          }
        }
      }
    }
    return list;
  }

  /// Ordre de lecture : coupes horizontales d'abord (bandes), puis colonnes.
  static List<_Cand> _readingOrder(List<_Cand> boxes, bool rtl, int tolX, int tolY) {
    if (boxes.length <= 1) return boxes;
    final byY = List<_Cand>.of(boxes)..sort((a, b) => a.box.y0 != b.box.y0 ? a.box.y0 - b.box.y0 : a.box.x0 - b.box.x0);
    var maxBottom = byY[0].box.y1;
    for (var i = 1; i < byY.length; i++) {
      if (byY[i].box.y0 >= maxBottom - tolY) {
        return [
          ..._readingOrder(byY.sublist(0, i), rtl, tolX, tolY),
          ..._readingOrder(byY.sublist(i), rtl, tolX, tolY),
        ];
      }
      maxBottom = math.max<int>(maxBottom, byY[i].box.y1);
    }
    if (!rtl) {
      final byX = List<_Cand>.of(boxes)..sort((a, b) => a.box.x0 != b.box.x0 ? a.box.x0 - b.box.x0 : a.box.y0 - b.box.y0);
      var maxRight = byX[0].box.x1;
      for (var i = 1; i < byX.length; i++) {
        if (byX[i].box.x0 >= maxRight - tolX) {
          return [
            ..._readingOrder(byX.sublist(0, i), rtl, tolX, tolY),
            ..._readingOrder(byX.sublist(i), rtl, tolX, tolY),
          ];
        }
        maxRight = math.max<int>(maxRight, byX[i].box.x1);
      }
    } else {
      final byX = List<_Cand>.of(boxes)..sort((a, b) => a.box.x1 != b.box.x1 ? b.box.x1 - a.box.x1 : a.box.y0 - b.box.y0);
      var minLeft = byX[0].box.x0;
      for (var i = 1; i < byX.length; i++) {
        if (byX[i].box.x1 <= minLeft + tolX) {
          return [
            ..._readingOrder(byX.sublist(0, i), rtl, tolX, tolY),
            ..._readingOrder(byX.sublist(i), rtl, tolX, tolY),
          ];
        }
        minLeft = math.min<int>(minLeft, byX[i].box.x0);
      }
    }
    // mise en page irrégulière : ligne par ligne grossière
    final rowH = math.max(1, tolY * 2);
    int rowOf(_Cand c) => (c.box.y0 + c.box.y1) ~/ 2 ~/ rowH;
    return List<_Cand>.of(boxes)
      ..sort((a, b) {
        final ra = rowOf(a), rb = rowOf(b);
        if (ra != rb) return ra - rb;
        return rtl ? b.box.x1 - a.box.x1 : a.box.x0 - b.box.x0;
      });
  }
}
