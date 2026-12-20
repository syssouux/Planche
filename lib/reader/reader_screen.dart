import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/library.dart';
import '../app/prefs.dart';
import '../app/ui.dart';
import '../book/book.dart';
import '../l10n/l10n.dart';
import '../panels/panel_detector.dart';
import '../panels/steps.dart';
import '../screens/settings_screen.dart';
import 'page_store.dart';

/// Lecture case par case.
///  - tap à droite / balayage vers la gauche / volume bas : écran suivant ; à gauche : précédent ;
///  - tap au centre : menu ; appui long : vue d'ensemble de la page (toucher une case pour y aller).
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.item});

  final LibraryItem item;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

enum _Target { first, last }

class _ReaderScreenState extends State<ReaderScreen> {
  final prefs = Prefs.instance;
  final _focus = FocusNode();

  Book? _book;
  PageStore? _store;
  String _storeSig = '';
  int _pageCount = 0;

  int _pageIndex = 0;
  PageData? _page;
  List<ReadStep> _steps = const [];
  int _stepIndex = 0;
  bool _pageMode = false;
  bool _overview = false;
  bool _menu = false;
  bool _flash = false;
  String? _status;

  int _changes = 0;
  bool _forceFlash = false;
  Size _view = Size.zero;
  _Target? _pendingTarget;
  int _pendingPanel = -1;
  int _loadToken = 0;
  Timer? _loadingTimer;
  Timer? _statusTimer;

  static const _gap = 8.0;

  // ------------------------------------------------------------------ cycle de vie

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _applyOrientation();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _loadingTimer?.cancel();
    _statusTimer?.cancel();
    final store = _store;
    if (store != null) {
      store.close(closeBook: true);
    } else {
      _book?.close();
    }
    _focus.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  void _applyOrientation() {
    switch (prefs.orientation) {
      case 1:
        SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
      case 2:
        SystemChrome.setPreferredOrientations(
            const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      default:
        SystemChrome.setPreferredOrientations(const []);
    }
  }

  // ------------------------------------------------------------------ livre

  Future<void> _open() async {
    if (!mounted) return;
    setState(() => _status = context.t.opening);
    try {
      final book = await Books.open(widget.item.path, cacheDir: Library.instance.cacheDir);
      if (!mounted) {
        await book.close();
        return;
      }
      _book = book;
      _pageCount = book.pageCount;
      _makeStore();
      final pos = prefs.position(widget.item.key);
      final start = math.min<int>(math.max<int>(pos?.page ?? 0, 0), math.max<int>(0, _pageCount - 1));
      _goTo(start, panel: pos?.panel ?? -1);
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = e is BookException ? bookErrorText(context.t, e) : context.t.openFailed('$e'));
    }
  }

  String _fullSignature() => '${prefs.detectorSignature()}#${prefs.look().signature}';

  void _makeStore() {
    final book = _book;
    if (book == null) return;
    _store?.close(closeBook: false);
    _storeSig = _fullSignature();
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final side = math.min<int>(2600, math.max<int>(1400, (math.max(size.width, size.height) * dpr * 1.7).round()));
    _store = PageStore(
      book: book,
      cacheFile: File('${Library.instance.supportDir.path}/cases/${widget.item.cacheKey}.json'),
      detector: prefs.detectorConfig(),
      renderSide: side,
      look: prefs.look(),
    );
  }

  // ------------------------------------------------------------------ navigation

  void _goTo(int index, {_Target target = _Target.first, int panel = -1}) {
    final store = _store;
    if (store == null || _pageCount == 0) return;
    _pageIndex = math.min<int>(math.max<int>(index, 0), _pageCount - 1);
    _overview = false;
    final token = ++_loadToken;
    final wanted = _pageIndex;
    _loadingTimer?.cancel();
    _loadingTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted && token == _loadToken) setState(() => _status = context.t.loadingPage(wanted + 1));
    });
    store.get(wanted).then((data) {
      if (!mounted || token != _loadToken || !identical(store, _store)) return;
      _loadingTimer?.cancel();
      setState(() {
        _status = null;
        _page = data;
        store.current = wanted;
        _rebuildSteps(target: target, panel: panel);
        _onScreenChanged();
      });
      store.prefetch(wanted + 1);
    }, onError: (Object e) {
      if (!mounted || token != _loadToken) return;
      _loadingTimer?.cancel();
      setState(() {
        _page = null;
        _steps = const [];
        _status = context.t.pageUnreadable(wanted + 1, errorText(context.t, e));
      });
    });
  }

  void _rebuildSteps({_Target target = _Target.first, int panel = -1}) {
    final d = _page;
    if (d == null) return;
    if (_view.isEmpty) {
      _pendingTarget = target;
      _pendingPanel = panel;
      return;
    }
    _pendingTarget = null;
    _steps = _pageMode
        ? const [ReadStep.fullPage]
        : Steps.build(
            panels: d.panels,
            pageW: d.image.width.toDouble(),
            pageH: d.image.height.toDouble(),
            viewW: _view.width,
            viewH: _view.height,
            pairInLandscape: prefs.pairInLandscape,
            smartPairing: prefs.smartPairing,
            pagePreview: prefs.pagePreview,
            gap: _gap,
          );
    if (panel >= 0) {
      _stepIndex = Steps.indexOfPanel(_steps, panel);
    } else {
      _stepIndex = target == _Target.last ? _steps.length - 1 : 0;
    }
  }

  int _currentFirstPanel() {
    if (_stepIndex < 0 || _stepIndex >= _steps.length) return -1;
    final p = _steps[_stepIndex].panels;
    return p.isEmpty ? -1 : p.first;
  }

  void _next() {
    if (_dismissOverlays()) return;
    if (_page != null && _stepIndex < _steps.length - 1) {
      setState(() {
        _stepIndex++;
        _onScreenChanged();
      });
    } else if (_pageIndex < _pageCount - 1) {
      _goTo(_pageIndex + 1);
    } else if (_pageCount > 0) {
      _flashStatus(context.t.endOfBook);
    }
  }

  void _prev() {
    if (_dismissOverlays()) return;
    if (_page != null && _stepIndex > 0) {
      setState(() {
        _stepIndex--;
        _onScreenChanged();
      });
    } else if (_pageIndex > 0) {
      _goTo(_pageIndex - 1, target: _Target.last);
    } else if (_pageCount > 0) {
      _flashStatus(context.t.startOfBook);
    }
  }

  bool _dismissOverlays() {
    if (_menu || _overview) {
      setState(() {
        _menu = false;
        _overview = false;
      });
      return true;
    }
    return false;
  }

  /// À appeler dans setState à chaque nouvel écran : flash anti-rémanence + position.
  void _onScreenChanged() {
    final n = prefs.refreshEvery;
    _changes++;
    if (_forceFlash || (n > 0 && _changes >= n)) {
      _forceFlash = false;
      _changes = 0;
      _flash = true;
      Timer(const Duration(milliseconds: 200), () {
        if (mounted) setState(() => _flash = false);
      });
    }
    _saveProgress();
  }

  void _saveProgress() {
    if (_pageCount == 0) return;
    prefs.savePosition(
      widget.item.key,
      ReadPos(_pageIndex, _currentFirstPanel(), _pageCount, DateTime.now().millisecondsSinceEpoch),
    );
  }

  void _flashStatus(String msg) {
    setState(() => _status = msg);
    _statusTimer?.cancel();
    _statusTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted && _status == msg) setState(() => _status = null);
    });
  }

  // ------------------------------------------------------------------ gestes

  bool get _leftIsNext => prefs.rightToLeft != prefs.tapInvert;

  void _onTapUp(TapUpDetails d) {
    if (_overview) {
      final i = _overviewHit(d.localPosition);
      setState(() {
        _overview = false;
        if (i >= 0 && !_pageMode) _stepIndex = Steps.indexOfPanel(_steps, i);
        _onScreenChanged();
      });
      return;
    }
    if (_menu) {
      setState(() => _menu = false);
      return;
    }
    final x = d.localPosition.dx;
    final third = _view.width / 3;
    final left = x < third;
    final right = x > _view.width - third;
    if (left || right) {
      if (left == _leftIsNext) {
        _next();
      } else {
        _prev();
      }
    } else {
      setState(() => _menu = true);
    }
  }

  void _onLongPress() {
    if (_page == null) return;
    setState(() {
      _menu = false;
      _overview = true;
    });
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v.abs() < 300) return;
    // balayage vers la gauche = avancer (inversé en manga)
    final forward = (v < 0) != _leftIsNext;
    if (forward) {
      _next();
    } else {
      _prev();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final k = e.logicalKey;
    var dir = 0;
    if (k == LogicalKeyboardKey.audioVolumeDown) {
      if (prefs.volumeKeys) dir = prefs.volumeInvert ? -1 : 1;
    } else if (k == LogicalKeyboardKey.audioVolumeUp) {
      if (prefs.volumeKeys) dir = prefs.volumeInvert ? 1 : -1;
    } else if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.pageDown || k == LogicalKeyboardKey.space) {
      dir = 1;
    } else if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.pageUp) {
      dir = -1;
    }
    if (dir == 0) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      if (dir > 0) {
        _next();
      } else {
        _prev();
      }
    }
    return KeyEventResult.handled;
  }

  // ------------------------------------------------------------------ vue d'ensemble

  static Rect overviewRect(Size view, ui.Image img) {
    final margin = view.height * 0.02;
    return _fit(img.width.toDouble(), img.height.toDouble(),
        Rect.fromLTRB(margin, margin, view.width - margin, view.height - margin));
  }

  int _overviewHit(Offset p) {
    final d = _page;
    if (d == null) return -1;
    final r = overviewRect(_view, d.image);
    if (!r.contains(p)) return -1;
    final u = (p.dx - r.left) / r.width;
    final v = (p.dy - r.top) / r.height;
    var best = -1;
    var bestArea = double.infinity;
    for (var i = 0; i < d.panels.length; i++) {
      final q = d.panels[i];
      final area = q.width * q.height;
      if (u >= q.left && u <= q.right && v >= q.top && v <= q.bottom && area < bestArea) {
        best = i;
        bestArea = area;
      }
    }
    return best;
  }

  // ------------------------------------------------------------------ menu

  bool get _isWholeOverride {
    final p = _page?.panels;
    return p != null && p.length == 1 && p[0] == PanelRect.whole;
  }

  void _toggleMode() {
    final keep = _currentFirstPanel();
    setState(() {
      _pageMode = !_pageMode;
      _rebuildSteps(panel: keep);
      _onScreenChanged();
    });
  }

  /// Page mal découpée : l'afficher en entier (mémorisé), ou relancer la détection.
  void _toggleWhole() {
    final s = _store;
    final d = _page;
    if (s == null || d == null) return;
    if (_isWholeOverride) {
      s.forgetPanels(d.index);
      _goTo(d.index);
    } else {
      s.setPanels(d.index, const [PanelRect.whole]);
      setState(() {
        _page = PageData(d.index, d.image, const [PanelRect.whole]);
        _rebuildSteps();
        _onScreenChanged();
      });
    }
  }

  Future<void> _askPage() async {
    if (_pageCount <= 1) return;
    final ctrl = TextEditingController(text: '${_pageIndex + 1}');
    final res = await showInstantDialog<int>(
      context,
      (ctx) => AlertDialog(
        title: Text(ctx.t.goToPage),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(helperText: ctx.t.pageRange(_pageCount)),
          onSubmitted: (t) => Navigator.of(ctx).pop(int.tryParse(t.trim())),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ctx.t.cancel)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(int.tryParse(ctrl.text.trim())), child: Text(ctx.t.go)),
        ],
      ),
    );
    if (res == null || !mounted) return;
    setState(() => _menu = false);
    _goTo(res - 1);
  }

  Future<void> _openSettings() async {
    setState(() => _menu = false);
    await Navigator.of(context).push(instantRoute<void>(const SettingsScreen()));
    if (!mounted) return;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _applyOrientation();
    if (_book == null) return;
    if (_fullSignature() != _storeSig) {
      final keep = _currentFirstPanel();
      _makeStore();
      _goTo(_pageIndex, panel: keep);
    } else {
      setState(() => _rebuildSteps(panel: _currentFirstPanel()));
    }
  }

  Widget _buildMenu() {
    final t = context.t;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ink, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: ink)),
          const SizedBox(height: 8),
          ButtonRow([
            InkButton(t.prevPage, _pageIndex > 0 ? () => _goToFromMenu(_pageIndex - 1) : null),
            InkButton(_pageCount > 0 ? t.pageOf(_pageIndex + 1, _pageCount) : t.page, _askPage),
            InkButton(t.nextPage, _pageIndex < _pageCount - 1 ? () => _goToFromMenu(_pageIndex + 1) : null),
          ]),
          const SizedBox(height: 8),
          ButtonRow([
            InkButton(_pageMode ? t.modePage : t.modePanels, _toggleMode),
            InkButton(t.overview, _page == null ? null : _onLongPress),
            InkButton(_isWholeOverride ? t.detectAgain : t.wholePageHere, _page == null ? null : _toggleWhole),
          ]),
          const SizedBox(height: 8),
          ButtonRow([
            InkButton(t.settings, _openSettings),
            InkButton(t.refreshScreen, () {
              setState(() {
                _menu = false;
                _forceFlash = true;
                _onScreenChanged();
              });
            }),
            InkButton(t.close, () => Navigator.of(context).pop()),
          ]),
        ],
      ),
    );
  }

  void _goToFromMenu(int index) {
    setState(() => _menu = false);
    _goTo(index);
  }

  String? _progressText() {
    final d = _page;
    if (d == null) return null;
    if (_overview) return context.t.overviewHint(_pageIndex + 1, _pageCount, d.panels.length);
    if (!prefs.showProgress) return null;
    var cases = '';
    if (_stepIndex < _steps.length) {
      final st = _steps[_stepIndex];
      if (!st.isFullPage && d.panels.length > 1) {
        final a = st.panels.first + 1;
        final b = st.panels.last + 1;
        cases = ' · ${a == b ? '$a' : '$a-$b'}/${d.panels.length}';
      }
    }
    return '${_pageIndex + 1}/$_pageCount$cases';
  }

  // ------------------------------------------------------------------ construction

  @override
  Widget build(BuildContext context) {
    final look = prefs.look();
    final bg = Color(look.background);
    final fg = look.background == 0xFF000000 ? Colors.white70 : Colors.black87;
    return PopScope<Object?>(
      canPop: !_menu && !_overview,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          setState(() {
            _menu = false;
            _overview = false;
          });
        }
      },
      child: Scaffold(
        backgroundColor: bg,
        resizeToAvoidBottomInset: false,
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: LayoutBuilder(builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            if (size != _view) {
              final pending = _pendingTarget;
              final anchor = _currentFirstPanel();
              _view = size;
              if (_page != null) {
                if (pending != null) {
                  _rebuildSteps(target: pending, panel: _pendingPanel);
                } else {
                  _rebuildSteps(panel: anchor);
                }
              }
            }
            final progress = _progressText();
            final step = (_stepIndex >= 0 && _stepIndex < _steps.length) ? _steps[_stepIndex] : null;
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: _onTapUp,
                    onLongPress: _onLongPress,
                    onHorizontalDragEnd: _onDragEnd,
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _ReaderPainter(
                        page: _page,
                        step: step,
                        overview: _overview,
                        rtl: prefs.rightToLeft,
                        gap: _gap,
                        background: bg,
                        hideNeighbors: prefs.hideNeighbors,
                      ),
                    ),
                  ),
                ),
                if (progress != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Container(
                        color: bg,
                        padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
                        child: Text(progress, style: TextStyle(fontSize: 13, color: fg)),
                      ),
                    ),
                  ),
                if (_status != null)
                  Center(
                    child: IgnorePointer(
                      child: Container(
                        margin: const EdgeInsets.all(24),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: ink, width: 2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(_status!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ink)),
                      ),
                    ),
                  ),
                if (_menu) Positioned(left: 0, right: 0, bottom: 0, child: _buildMenu()),
                if (_flash)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(color: prefs.flashBlack ? Colors.black : Colors.white),
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

Rect _fit(double w, double h, Rect slot) {
  final s = math.min(slot.width / w, slot.height / h);
  final dw = w * s, dh = h * s;
  final x = slot.left + (slot.width - dw) / 2;
  final y = slot.top + (slot.height - dh) / 2;
  return Rect.fromLTWH(x, y, dw, dh);
}

class _ReaderPainter extends CustomPainter {
  _ReaderPainter({
    required this.page,
    required this.step,
    required this.overview,
    required this.rtl,
    required this.gap,
    required this.background,
    required this.hideNeighbors,
  });

  final PageData? page;
  final ReadStep? step;
  final bool overview;
  final bool rtl;
  final double gap;
  final Color background;

  /// recouvre les morceaux des cases voisines (masque calculé à la détection)
  final bool hideNeighbors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final d = page;
    if (d == null) return;
    final img = d.image;
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true;

    if (overview) {
      _paintOverview(canvas, size, d, paint);
      return;
    }
    final st = step;
    if (st == null) return;
    if (st.isFullPage) {
      canvas.drawImageRect(img, Rect.fromLTWH(0, 0, iw, ih), _fit(iw, ih, Offset.zero & size), paint);
      return;
    }
    final k = st.panels.length;
    final slotW = (size.width - gap * (k - 1)) / k;
    for (var j = 0; j < k; j++) {
      final pi = st.panels[j];
      if (pi >= d.panels.length) continue;
      final r = d.panels[pi];
      final src = Rect.fromLTRB(r.left * iw, r.top * ih, r.right * iw, r.bottom * ih);
      if (src.width <= 0 || src.height <= 0) continue;
      final slotIndex = rtl ? k - 1 - j : j;
      final slot = Rect.fromLTWH(slotIndex * (slotW + gap), 0, slotW, size.height);
      final dst = _fit(src.width, src.height, slot);
      canvas.drawImageRect(img, src, dst, paint);
      final mask = hideNeighbors ? d.maskOf(pi) : null;
      if (mask != null) {
        // le masque couvre exactement le cadre de la case : même destination
        canvas.drawImageRect(
            mask, Rect.fromLTWH(0, 0, mask.width.toDouble(), mask.height.toDouble()), dst, paint);
      }
    }
  }

  void _paintOverview(Canvas canvas, Size size, PageData d, Paint paint) {
    final img = d.image;
    final dst = _ReaderScreenState.overviewRect(size, img);
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, paint);
    final current = step?.panels ?? const <int>[];
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, size.width / 300)
      ..color = const Color(0xFFE6283C);
    final thick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4.0, size.width / 120)
      ..color = Colors.black;
    final labelBg = Paint()..color = const Color(0xFFE6283C);
    final fontSize = math.max(14.0, size.width / 28);
    for (var i = 0; i < d.panels.length; i++) {
      final p = d.panels[i];
      final r = Rect.fromLTRB(
        dst.left + p.left * dst.width,
        dst.top + p.top * dst.height,
        dst.left + p.right * dst.width,
        dst.top + p.bottom * dst.height,
      );
      canvas.drawRect(r, current.contains(i) ? thick : thin);
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, tp.width + 10, tp.height + 4), labelBg);
      tp.paint(canvas, Offset(r.left + 5, r.top + 2));
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_ReaderPainter old) => true;
}
