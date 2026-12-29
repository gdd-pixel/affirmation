import 'dart:collection';
import 'dart:ui' as ui;

import '/components/accueil_v2/home_v2_style.dart';
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'carnet_chrome.dart';
import 'carnet_model.dart';
import 'carnet_page.dart';
import 'carnet_theme.dart';

/// Filtres de « Mes pages ».
enum MesPagesFilter {
  toutes('Toutes'),
  marquePages('Marque-pages'),
  arrives('Arrivés');

  const MesPagesFilter(this.label);
  final String label;
}

// Capture 10 : vignettes 108 × 146, trois colonnes (x = 18, 141, 264), une
// ligne tous les 196, date sous la vignette.
const _thumbW = 108.0;
const _thumbH = 146.0;
const _thumbScale = _thumbW / kPageWidth;
const _colStep = 123.0;
const _rowStep = 196.0;
const _gridTop = 140.0;

/// « Mes pages » (capture 10) : toutes les pages, la plus récente en
/// premier.
class MesPagesScreen extends StatefulWidget {
  const MesPagesScreen({
    super.key,
    required this.look,
    required this.pages,
    required this.numberOf,
    required this.onOpen,
    required this.onBack,
    this.seal,
  });

  final CarnetLook look;

  /// La plus récente en premier.
  final List<CarnetPage> pages;
  final int Function(CarnetPage) numberOf;
  final ValueChanged<CarnetPage> onOpen;
  final VoidCallback onBack;

  /// Sceau d'un rêve arrivé, posé sur la vignette.
  final Widget Function(double size)? seal;

  @override
  State<MesPagesScreen> createState() => _MesPagesScreenState();
}

class _MesPagesScreenState extends State<MesPagesScreen> {
  MesPagesFilter _filter = MesPagesFilter.toutes;

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final f = CarnetFrame.of(context);
    final pages = switch (_filter) {
      MesPagesFilter.toutes => widget.pages,
      MesPagesFilter.marquePages => widget.pages.where((p) => p.favorite),
      MesPagesFilter.arrives => widget.pages.where((p) => p.arrivedAt != null),
    }
        .toList();
    final rows = (pages.length + 2) ~/ 3;
    return Stack(
      children: [
        Positioned.fill(child: CarnetBackdrop(look: look)),
        Positioned(
          left: f.left,
          top: f.top,
          width: 390.0,
          bottom: 0.0,
          child: Transform.scale(
            scale: f.k,
            alignment: Alignment.topLeft,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: 390.0,
              maxWidth: 390.0,
              minHeight: 0.0,
              maxHeight: (f.size.height - f.top) / f.k,
              child: SizedBox(
                width: 390.0,
                height: (f.size.height - f.top) / f.k,
                child: Stack(
                  children: [
                    // Grille, sous l'en-tête.
                    Positioned.fill(
                      top: _gridTop - 12.0,
                      child: pages.isEmpty
                          // Rien à montrer : Phil' écrit, en attendant.
                          ? Padding(
                              padding: const EdgeInsets.only(top: 60.0),
                              child: Column(
                                children: [
                                  Image.asset('assets/images/capy/p_ecrit.webp',
                                      width: 150.0),
                                  const SizedBox(height: 14.0),
                                  Text(
                                    'Rien ici pour l’instant.',
                                    textAlign: TextAlign.center,
                                    style: homeV2Text(
                                        15.5, FontWeight.w600, look.fond.texte),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: EdgeInsets.only(
                                  top: 12.0,
                                  bottom: 78.0 + f.bottom / f.k + 20.0),
                              itemCount: rows,
                              itemExtent: _rowStep,
                              itemBuilder: (context, row) => Stack(
                                children: [
                                  for (var col = 0; col < 3; col++)
                                    if (row * 3 + col < pages.length)
                                      Positioned(
                                        left: 18.0 + col * _colStep,
                                        top: 0.0,
                                        width: _thumbW,
                                        height: _rowStep,
                                        child: _ThumbCell(
                                          page: pages[row * 3 + col],
                                          look: look,
                                          number: widget
                                              .numberOf(pages[row * 3 + col]),
                                          seal: widget.seal,
                                          onTap: () => widget
                                              .onOpen(pages[row * 3 + col]),
                                        ),
                                      ),
                                ],
                              ),
                            ),
                    ),
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: CarnetFont.rubik.top(51.5, 21.0),
                      child: Text('Mes pages',
                          textAlign: TextAlign.center,
                          style: homeV2Text(
                              21.0, FontWeight.w700, look.fond.texte)),
                    ),
                    Positioned(
                      left: 14.0,
                      top: 20.0,
                      child: CarnetRoundButton(
                        icon: CarnetIcon.back,
                        label: 'Retour au carnet',
                        paper: look.catalog.page,
                        onTap: widget.onBack,
                      ),
                    ),
                    Positioned(
                      left: 18.0,
                      top: 84.0,
                      height: 34.0,
                      child: Row(
                        children: [
                          for (final m in MesPagesFilter.values) ...[
                            _FilterChip(
                              label: m.label,
                              selected: m == _filter,
                              look: look,
                              onTap: () {
                                PhilHaptics.selectionClick();
                                setState(() => _filter = m);
                              },
                            ),
                            const SizedBox(width: 8.0),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.look,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final CarnetLook look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 34.0,
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? look.carnet.toile : look.catalog.page,
              borderRadius: BorderRadius.circular(17.0),
            ),
            child: Text(label,
                style: homeV2Text(14.0, FontWeight.w600,
                    selected ? Colors.white : look.fond.texte)),
          ),
        ),
      );
}

class _ThumbCell extends StatelessWidget {
  const _ThumbCell({
    required this.page,
    required this.look,
    required this.number,
    required this.onTap,
    this.seal,
  });

  final CarnetPage page;
  final CarnetLook look;
  final int number;
  final VoidCallback onTap;
  final Widget Function(double size)? seal;

  @override
  Widget build(BuildContext context) {
    final date = page.createdAt;
    return Semantics(
      button: true,
      label: '${page.kind.title}, ${date == null ? '' : carnetDate(date)}. '
          '${page.text}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilHaptics.selectionClick();
          onTap();
        },
        child: ExcludeSemantics(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0.0,
                top: 0.0,
                width: _thumbW,
                height: _thumbH,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(4.0)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 5,
                          offset: Offset(0, 2)),
                    ],
                    color: look.catalog.page,
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(4.0)),
                    child:
                        PageThumbnail(page: page, look: look, number: number),
                  ),
                ),
              ),
              // Marge gauche du carnet.
              Positioned(
                left: 0.0,
                top: 0.0,
                width: 4.0,
                height: _thumbH,
                child: ColoredBox(color: look.catalog.tranche2),
              ),
              if (page.favorite)
                Positioned(
                  left: 88.0,
                  top: -4.0,
                  width: 9.0,
                  height: 33.0,
                  child: CustomPaint(
                      painter: RibbonPainter(look.carnet.signetEtCire)),
                ),
              if (page.arrivedAt != null && seal != null)
                Positioned(
                  left: 71.0,
                  top: 109.0,
                  width: 37.0,
                  height: 37.0,
                  child: seal!(37.0),
                ),
              if (date != null)
                Positioned(
                  left: 2.0,
                  top: CarnetFont.rubik.top(165.0, 13.0),
                  child: Text(carnetDate(date),
                      style:
                          homeV2Text(13.0, FontWeight.w600, look.fond.texte)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ruban de marque-page à queue d'aronde.
class RibbonPainter extends CustomPainter {
  const RibbonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final notch = size.width * 0.55;
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width / 2, size.height - notch)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(RibbonPainter old) => old.color != color;
}

/// Vignette d'une page : le haut de la vraie page en petit, dessinée une
/// fois puis gardée en image (les 80 dernières).
class PageThumbnail extends StatefulWidget {
  const PageThumbnail({
    super.key,
    required this.page,
    required this.look,
    required this.number,
  });

  final CarnetPage page;
  final CarnetLook look;
  final int number;

  @override
  State<PageThumbnail> createState() => _PageThumbnailState();
}

final _cache = LinkedHashMap<String, ui.Image>();
const _cacheSize = 80;

class _PageThumbnailState extends State<PageThumbnail> {
  final _boundary = GlobalKey();

  String get _key {
    final p = widget.page;
    return [
      p.id,
      p.toData().toString().hashCode,
      widget.look.carnet.id,
      widget.number,
    ].join('|');
  }

  @override
  Widget build(BuildContext context) {
    final key = _key;
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return RawImage(
          image: cached, fit: BoxFit.cover, alignment: Alignment.topLeft);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _capture(key));
    return OverflowBox(
      alignment: Alignment.topLeft,
      minWidth: 0,
      minHeight: 0,
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: RepaintBoundary(
        key: _boundary,
        child: SizedBox(
          width: _thumbW,
          height: _thumbH,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: 0,
              minHeight: 0,
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: Transform.scale(
                scale: _thumbScale,
                alignment: Alignment.topLeft,
                child: CarnetPageCanvas(
                  page: widget.page,
                  look: widget.look,
                  number: widget.number,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _capture(String key) async {
    // Laisse le temps aux images (photos, stickers) de s'afficher.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted || _cache.containsKey(key)) return;
    final boundary =
        _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    try {
      final ratio = MediaQuery.devicePixelRatioOf(context) * 1.0;
      final image = await boundary.toImage(pixelRatio: ratio);
      _cache[key] = image;
      while (_cache.length > _cacheSize) {
        // Pas de dispose : l'image peut encore être affichée ailleurs.
        _cache.remove(_cache.keys.first);
      }
    } catch (_) {}
  }
}
