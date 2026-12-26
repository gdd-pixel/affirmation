import 'dart:math' as math;

import '/components/accueil_v2/home_v2_style.dart';
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_elements.dart';
import 'carnet_model.dart';
import 'carnet_page.dart';
import 'carnet_store.dart';
import 'carnet_theme.dart';

/// Feuille ouverte depuis la barre d'outils.
enum CarnetSheet { pochette, rubans, papier }

/// Onglets de la pochette (capture 04).
enum PochetteTab {
  tout('Tout'),
  photos('Photos'),
  herbier('Herbier'),
  mots('Mots'),
  timbres('Timbres');

  const PochetteTab(this.label);
  final String label;
}

/// Hauteur de la feuille dans la capture (fiche : 488).
const kSheetHeight = 488.0;

/// Feuille du bas : pochette, rubans ou papier. Contenu dessiné dans le
/// cadre de 390 de la capture, puis mis à l'échelle.
class CarnetSheetView extends StatefulWidget {
  const CarnetSheetView({
    super.key,
    required this.sheet,
    required this.look,
    required this.onElement,
    required this.onAddPhoto,
    required this.onPaper,
    required this.paper,
    this.initialTab = PochetteTab.tout,
    this.photoSelected = false,
  });

  final CarnetSheet sheet;
  final CarnetLook look;
  final PochetteTab initialTab;

  /// Élément choisi (position décidée par le carnet).
  final ValueChanged<CarnetElement> onElement;
  final VoidCallback onAddPhoto;
  final ValueChanged<String> onPaper;

  /// Papier actuel de la page.
  final String paper;

  /// Une photo est choisie sur la page : le ruban se pose dessus.
  final bool photoSelected;

  @override
  State<CarnetSheetView> createState() => _CarnetSheetViewState();
}

class _CarnetSheetViewState extends State<CarnetSheetView> {
  late PochetteTab _tab = widget.initialTab;
  List<String> _photos = const [];

  @override
  void initState() {
    super.initState();
    CarnetPhotos.all().then((p) {
      if (mounted) setState(() => _photos = p);
    });
  }

  CarnetCatalog get c => widget.look.catalog;

  CarnetElement _element(CarnetElementType type, String ref,
          {int? color, String? text}) =>
      CarnetElement(
        id: newCarnetId(),
        type: type,
        ref: ref,
        x: kPageWidth / 2,
        y: kPageHeight / 2,
        color: color,
        text: text,
      );

  void _pick(CarnetElement e) {
    PhilHaptics.lightImpact();
    widget.onElement(e);
  }

  @override
  Widget build(BuildContext context) {
    final f = CarnetFrame.of(context, chrome: 88.0);
    final look = widget.look;
    final title = switch (widget.sheet) {
      CarnetSheet.pochette => 'Ma pochette',
      CarnetSheet.rubans => 'Rubans',
      CarnetSheet.papier => 'Papier',
    };
    // Haut de la feuille à y = 844 − 488 dans le cadre de la capture,
    // jusqu'en bas de l'écran.
    final height = f.size.height - f.y(844.0 - kSheetHeight);
    final pochette = widget.sheet == CarnetSheet.pochette;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.pochette,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0 * f.k)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x22000000), blurRadius: 18, offset: Offset(0, -4)),
        ],
      ),
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: 0,
        minHeight: 0,
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: Transform.scale(
          scale: f.k,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 390.0,
            height: height / f.k,
            child: Stack(
              children: [
                // Poignée.
                Positioned(
                  left: 177.0,
                  top: 9.0,
                  width: 36.0,
                  height: 3.5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.points,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
                Positioned(
                  left: 24.0,
                  top: CarnetFont.newsreader.top(41.0, 25.0),
                  child: Text(title,
                      style: CarnetFonts.printed(25.0, look.carnet.toile)),
                ),
                if (pochette)
                  Positioned(left: 0.0, right: 0.0, top: 52.0, child: _tabs()),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: pochette ? 96.0 : 66.0,
                  bottom: 0.0,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                        14.5, 0.5, 14.5, f.bottom / f.k + 20.0),
                    child: switch (widget.sheet) {
                      CarnetSheet.pochette => _pochette(),
                      CarnetSheet.rubans => _rubans(),
                      CarnetSheet.papier => _papier(),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs() {
    final toile = widget.look.carnet.toile;
    return SizedBox(
      height: 46.0,
      child: Stack(
        children: [
          for (final (i, t) in PochetteTab.values.indexed)
            Positioned(
              left: const [24.0, 87.0, 166.0, 247.0, 310.0][i],
              top: CarnetFont.rubik.top(75.5 - 52.0, 15.0) - 1,
              child: Semantics(
                button: true,
                selected: t == _tab,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    PhilHaptics.selectionClick();
                    setState(() => _tab = t);
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: IntrinsicWidth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t.label,
                            style: homeV2Text(
                                15.0,
                                t == _tab ? FontWeight.w600 : FontWeight.w400,
                                t == _tab ? toile : c.texteSecondaire),
                          ),
                          const SizedBox(height: 5.0),
                          Container(
                            height: 2.5,
                            color: t == _tab ? toile : Colors.transparent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Grille de quatre colonnes (une case tous les 88,5).
  Widget _grid(List<Widget> cells,
          {double height = 96.0, double width = 88.5}) =>
      Wrap(
        children: [
          for (final cell in cells)
            SizedBox(width: width, height: height, child: Center(child: cell)),
        ],
      );

  Widget _pochette() {
    final store = CarnetStore.instance;
    final stamps = store.stamps(c);
    final left = store.stampsLeft(c);
    final all = _tab == PochetteTab.tout;
    List<T> few<T>(List<T> l, int n) => all ? l.take(n).toList() : l;
    final cells = <Widget>[];
    if (all || _tab == PochetteTab.photos) {
      cells.add(_AddPhotoTile(
          color: c.texteSecondaire,
          ink: c.texteImprime,
          onTap: widget.onAddPhoto));
      for (final (i, p) in few(_photos, 3).indexed) {
        cells.add(_tile(
          'Photo',
          () => _pick(_element(CarnetElementType.photo, p)),
          Transform.rotate(
            angle: (i.isEven ? -1 : 1) * 0.035,
            child: SizedBox(
              width: 64.0,
              height: 64.0 / photoRatio(p) * 0.85 + 10.0,
              child: PhotoPrint(name: p, look: widget.look, cacheWidth: 200),
            ),
          ),
        ));
      }
      if (all) _fillRow(cells);
    }
    if (all || _tab == PochetteTab.herbier) {
      // « Tout » : une ligne, les trois premières plantes et la dernière
      // (capture 04).
      final herbier = all && c.herbier.length > 4
          ? [...c.herbier.take(3), c.herbier.last]
          : c.herbier;
      for (final h in herbier) {
        cells.add(_tile(
          'Plante',
          () => _pick(_element(CarnetElementType.sticker, h)),
          SizedBox(
            width: 70.0,
            height: 86.0,
            child: Image.asset(c.image(h).path, fit: BoxFit.contain),
          ),
        ));
      }
      if (all) _fillRow(cells);
    }
    if (all || _tab == PochetteTab.mots) {
      for (final (i, w) in c.words.indexed) {
        final e = _element(CarnetElementType.mot, w.texte);
        final size = elementBaseSize(e, c);
        cells.add(_tile(
          'Mot « ${w.texte} »',
          () => _pick(e),
          Transform.rotate(
            angle: const [-0.03, 0.02, 0.025, -0.02][i % 4],
            child: FittedBox(
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: CarnetElementView(element: e, look: widget.look),
              ),
            ),
          ),
        ));
      }
      if (all) _fillRow(cells);
    }
    if (all || _tab == PochetteTab.timbres) {
      for (final (i, s) in few(stamps, 4).indexed) {
        cells.add(_tile(
          'Timbre',
          () => _pick(_element(CarnetElementType.timbre, 'timbre_$s')),
          _Stamp(path: c.image('timbre_$s').path, angle: _angle(i)),
        ));
      }
      if (!all) {
        // Timbres à gagner : en gris, avec leur condition.
        final next = store.pagesBeforeNextStamp();
        for (final (i, s) in left.indexed) {
          final pages = next + i * 3;
          cells.add(Semantics(
            label: 'Timbre à gagner, encore $pages pages',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: 0.45,
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      0.33, 0.33, 0.33, 0, 0, //
                      0.33, 0.33, 0.33, 0, 0,
                      0.33, 0.33, 0.33, 0, 0,
                      0, 0, 0, 1, 0,
                    ]),
                    child: _Stamp(
                        path: c.image('timbre_$s').path,
                        angle: _angle(i + 1),
                        width: 52.0),
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  pages == 1 ? 'encore 1 page' : 'encore $pages pages',
                  style: homeV2Text(10.5, FontWeight.w500, c.texteSecondaire),
                ),
              ],
            ),
          ));
        }
      }
    }
    return _grid(cells);
  }

  double _angle(int i) => const [-0.04, 0.03, -0.02, 0.035][i % 4];

  void _fillRow(List<Widget> cells) {
    while (cells.length % 4 != 0) {
      cells.add(const SizedBox.shrink());
    }
  }

  Widget _tile(String label, VoidCallback onTap, Widget child) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child:
              SizedBox(width: 84.0, height: 92.0, child: Center(child: child)),
        ),
      );

  Widget _section(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(9.0, 4.0, 0.0, 6.0),
        child: Text(text,
            style: CarnetFonts.printed(16.0, c.texteSecondaire, italic: true)),
      );

  Widget _rubans() {
    final cells = <Widget>[];
    for (final color in c.ribbonColors) {
      for (final r in const ['ruban_1', 'ruban_2', 'ruban_3']) {
        final img = c.image(r);
        cells.add(_tile(
          'Ruban',
          () => _pick(
              _element(CarnetElementType.ruban, r, color: color.toARGB32())),
          Transform.rotate(
            angle: -0.12,
            child: TintedImage(img.path,
                color: color,
                width: math.min(78.0, img.size.width * 0.42),
                height: 14.0),
          ),
        ));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section(widget.photoSelected
            ? 'Touche un ruban pour le poser sur la photo'
            : 'Touche un ruban pour le coller'),
        _grid(cells, height: 70.0, width: 118.0),
      ],
    );
  }

  Widget _papier() {
    final toile = widget.look.carnet.toile;
    final torn = [
      for (final k in c.images.keys)
        if (k.startsWith('papier_dechire_')) k,
    ];
    final cells = <Widget>[];
    for (final color in c.tornPaperColors) {
      for (final t in torn) {
        final img = c.image(t);
        final w = 70.0;
        final h = math.min(80.0, w * img.size.height / img.size.width);
        cells.add(_tile(
          'Papier déchiré',
          () => _pick(
              _element(CarnetElementType.papier, t, color: color.toARGB32())),
          SizedBox(
            width: w,
            height: h,
            child: DecoratedBox(
              decoration: const BoxDecoration(boxShadow: [
                BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 3,
                    offset: Offset(0, 1))
              ]),
              child: TintedImage(img.path, color: color),
            ),
          ),
        ));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('La page'),
        Row(
          children: [
            for (final p in c.papers)
              Padding(
                padding: const EdgeInsets.only(left: 9.0, right: 12.0),
                child: Semantics(
                  button: true,
                  selected: p.id == widget.paper,
                  label: switch (p.id) {
                    'points' => 'Papier à points',
                    'lignes' => 'Papier ligné',
                    _ => 'Papier uni',
                  },
                  child: GestureDetector(
                    onTap: () {
                      PhilHaptics.selectionClick();
                      widget.onPaper(p.id);
                    },
                    child: Container(
                      width: 62.0,
                      height: 84.0,
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: p.id == widget.paper ? toile : c.filet,
                            width: p.id == widget.paper ? 2.5 : 1.0),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: CustomPaint(
                        painter: PaperPainter(p, c.page, c.points),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14.0),
        _section('Papiers déchirés, pour écrire dessus'),
        _grid(cells, height: 88.0),
      ],
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.path, required this.angle, this.width = 64.0});

  final String path;
  final double angle;
  final double width;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle,
        child: DecoratedBox(
          decoration: const BoxDecoration(boxShadow: [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))
          ]),
          child: Image.asset(path, width: width, height: width * 220 / 180),
        ),
      );
}

/// Case « + » : choisir une photo dans le sélecteur du système.
class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile(
      {required this.color, required this.ink, required this.onTap});

  final Color color;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Ajouter une photo',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 84.0,
            height: 92.0,
            child: Center(
              child: CustomPaint(
                painter: _DashedRect(color),
                child: SizedBox(
                  width: 62.0,
                  height: 73.0,
                  child: Icon(Icons.add, size: 24.0, color: ink),
                ),
              ),
            ),
          ),
        ),
      );
}

class _DashedRect extends CustomPainter {
  const _DashedRect(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.0;
    const dash = 3.0;
    const gap = 2.5;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      final e = math.min(x + dash, size.width);
      canvas.drawLine(Offset(x, 0.5), Offset(e, 0.5), p);
      canvas.drawLine(
          Offset(x, size.height - 0.5), Offset(e, size.height - 0.5), p);
    }
    for (var y = 0.0; y < size.height; y += dash + gap) {
      final e = math.min(y + dash, size.height);
      canvas.drawLine(Offset(0.5, y), Offset(0.5, e), p);
      canvas.drawLine(
          Offset(size.width - 0.5, y), Offset(size.width - 0.5, e), p);
    }
  }

  @override
  bool shouldRepaint(_DashedRect old) => old.color != color;
}
