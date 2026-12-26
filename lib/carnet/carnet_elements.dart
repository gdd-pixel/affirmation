import 'dart:math' as math;

import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';

import 'carnet_model.dart';
import 'carnet_motion.dart';
import 'carnet_sounds.dart';
import 'carnet_store.dart';
import 'carnet_theme.dart';

/// Échelle des images livrées sur la page (taille du JSON → unités de page),
/// mesurée sur les captures 06, 11, 12 et 13.
const _kStickerScale = 0.4;
const _kStampScale = 0.36;
const _kRibbonScale = 0.5;
const _kPaperScale = 0.62;

/// Tirage photo : largeur et bord blanc (fiche : bord de 7).
const kPhotoWidth = 140.0;
const kPhotoBorder = 7.0;

/// Texte d'un mot à coller.
TextStyle wordStyle(Color color) =>
    CarnetFonts.printed(18.0, color, italic: true, weight: FontWeight.w500);

/// Taille d'un élément avant rotation et agrandissement.
Size elementBaseSize(CarnetElement e, CarnetCatalog c) {
  Size scaled(double k) {
    final img = c.images[e.ref];
    if (img == null) return const Size(80.0, 80.0);
    return Size(img.size.width * k, img.size.height * k);
  }

  switch (e.type) {
    case CarnetElementType.sticker:
      return scaled(_kStickerScale);
    case CarnetElementType.timbre:
      return scaled(_kStampScale);
    case CarnetElementType.ruban:
      return scaled(_kRibbonScale);
    case CarnetElementType.papier:
      return scaled(_kPaperScale);
    case CarnetElementType.mot:
      final tp = TextPainter(
        text: TextSpan(text: e.ref, style: wordStyle(Colors.black)),
        textDirection: TextDirection.ltr,
      )..layout();
      return Size(tp.width + 24.0, tp.height + 10.0);
    case CarnetElementType.photo:
      final ratio = photoRatio(e.ref);
      const inner = kPhotoWidth - 2 * kPhotoBorder;
      return Size(kPhotoWidth, inner / ratio + 2 * kPhotoBorder);
  }
}

/// Rapport largeur / hauteur d'une photo, gardé dans son nom
/// (`abc_1200x1600.jpg`). Limité pour qu'un panorama reste un tirage.
double photoRatio(String name) {
  final m = RegExp(r'_(\d+)x(\d+)\.').firstMatch(name);
  if (m == null) return 0.8;
  final r = int.parse(m.group(1)!) / int.parse(m.group(2)!);
  return r.clamp(0.6, 1.6);
}

/// Couleur d'un mot (`fond` / `couleur` du JSON, `toile` = couleur du
/// carnet).
CarnetWord? wordOf(CarnetCatalog c, String text) =>
    c.words.where((w) => w.texte == text).firstOrNull;

/// Un élément dessiné à sa taille de base (sans rotation ni agrandissement).
class CarnetElementView extends StatelessWidget {
  const CarnetElementView(
      {super.key,
      required this.element,
      required this.look,
      this.fresh = false});

  final CarnetElement element;
  final CarnetLook look;

  /// Tout juste posé : le ruban d'une photo se déroule.
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final e = element;
    final size = elementBaseSize(e, c);
    Widget child;
    switch (e.type) {
      case CarnetElementType.sticker:
      case CarnetElementType.timbre:
        final img = c.images[e.ref];
        child = img == null
            ? const SizedBox.shrink()
            : Image.asset(img.path,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true);
        if (e.type == CarnetElementType.timbre) {
          child = DecoratedBox(
            decoration: const BoxDecoration(boxShadow: [
              BoxShadow(
                  color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))
            ]),
            child: child,
          );
        }
      case CarnetElementType.ruban:
        final img = c.images[e.ref];
        child = img == null
            ? const SizedBox.shrink()
            : Opacity(
                opacity: 0.88,
                child: TintedImage(img.path,
                    color: Color(e.color ?? c.ribbonColors.first.toARGB32())),
              );
      case CarnetElementType.papier:
        final img = c.images[e.ref];
        final paper = Color(e.color ?? c.tornPaperColors.first.toARGB32());
        child = Stack(
          children: [
            if (img != null)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(boxShadow: [
                    BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 4,
                        offset: Offset(0, 2))
                  ]),
                  child: TintedImage(img.path, color: paper),
                ),
              ),
            if ((e.text ?? '').isNotEmpty)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      20.0, size.height * 0.1, 16.0, size.height * 0.12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: size.width - 36.0),
                        child: Text(
                          e.text!,
                          style: CarnetFonts.hand(28.0, c.encre, height: 1.3),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      case CarnetElementType.mot:
        final w = wordOf(c, e.ref);
        final bg = w?.background(look.carnet) ?? Colors.white;
        final ink = w?.ink(look.carnet) ?? look.carnet.toile;
        child = DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            boxShadow: const [
              BoxShadow(
                  color: Color(0x24000000),
                  blurRadius: 3,
                  offset: Offset(0, 1.5))
            ],
          ),
          child: Center(
            child: Text(e.ref, maxLines: 1, style: wordStyle(ink)),
          ),
        );
      case CarnetElementType.photo:
        child = PhotoPrint(
          name: e.ref,
          ribbon: e.ribbon == null ? null : Color(e.ribbon!),
          look: look,
          unroll: fresh,
        );
    }
    return SizedBox(width: size.width, height: size.height, child: child);
  }
}

/// Tirage photo à bord blanc, avec un ruban en haut. Photo absente (autre
/// téléphone) : tirage vide avec un mot.
class PhotoPrint extends StatelessWidget {
  const PhotoPrint({
    super.key,
    required this.name,
    required this.look,
    this.ribbon,
    this.cacheWidth = 420,
    this.unroll = false,
  });

  /// Le ruban se déroule (photo tout juste posée).
  final bool unroll;

  final String name;
  final CarnetLook look;
  final Color? ribbon;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final file = CarnetPhotos.fileSync(name);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Color(0x2B000000),
                    blurRadius: 5,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(kPhotoBorder),
              child: file == null
                  ? ColoredBox(
                      color: c.margeGauche,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'Photo restée sur ton autre téléphone',
                            textAlign: TextAlign.center,
                            style: CarnetFonts.printed(12.0, c.texteSecondaire,
                                italic: true),
                          ),
                        ),
                      ),
                    )
                  : Image.file(
                      file,
                      fit: BoxFit.cover,
                      cacheWidth: cacheWidth,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) =>
                          ColoredBox(color: c.margeGauche),
                    ),
            ),
          ),
        ),
        if (ribbon != null)
          Positioned(
            top: -10.0,
            left: 0.0,
            right: 0.0,
            child: Center(
              child: Transform.rotate(
                angle: 0.03,
                child: RibbonUnroll(
                  delayed: unroll,
                  child: Opacity(
                    opacity: 0.9,
                    child: TintedImage(c.image('ruban_1').path,
                        color: ribbon!, width: 66.0, height: 21.0),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Éléments de la page. En lecture : simplement dessinés. En écriture :
/// toucher pour choisir, un doigt pour déplacer, deux pour tourner et
/// agrandir, poignées pour enlever, passer devant ou derrière, tourner.
class CarnetElementsLayer extends StatelessWidget {
  const CarnetElementsLayer({
    super.key,
    required this.elements,
    required this.look,
    this.selected,
    this.screenScale = 1.0,
    this.onSelect,
    this.onChange,
    this.onRemove,
    this.onReorder,
    this.onEditText,
    this.fresh,
  });

  /// Élément qui vient d'être posé : il arrive en animation.
  final String? fresh;

  final List<CarnetElement> elements;
  final CarnetLook look;
  final String? selected;

  /// Points d'écran par unité de page (pour convertir les gestes).
  final double screenScale;
  final ValueChanged<String?>? onSelect;
  final ValueChanged<CarnetElement>? onChange;
  final ValueChanged<String>? onRemove;
  final ValueChanged<String>? onReorder;
  final ValueChanged<CarnetElement>? onEditText;

  bool get _editing => onChange != null;

  @override
  Widget build(BuildContext context) {
    final sorted = [...elements]..sort((a, b) => a.order.compareTo(b.order));
    final layer = Stack(
      clipBehavior: Clip.none,
      children: [
        for (final e in sorted)
          _editing
              ? _EditableElement(
                  key: ValueKey(e.id),
                  element: e,
                  look: look,
                  selected: e.id == selected,
                  screenScale: screenScale,
                  onSelect: () => onSelect?.call(e.id),
                  onChange: onChange!,
                  onRemove: () => onRemove?.call(e.id),
                  onReorder: () => onReorder?.call(e.id),
                  onEditText: () => onEditText?.call(e),
                  fresh: e.id == fresh,
                )
              : _placed(e, look, CarnetElementView(element: e, look: look)),
      ],
    );
    return _editing ? layer : IgnorePointer(child: layer);
  }
}

Widget _placed(CarnetElement e, CarnetLook look, Widget child) {
  final size = elementBaseSize(e, look.catalog);
  return Positioned(
    left: e.x - size.width / 2,
    top: e.y - size.height / 2,
    width: size.width,
    height: size.height,
    child: Transform.rotate(
      angle: e.rotation,
      child: Transform.scale(scale: e.scale, child: child),
    ),
  );
}

/// Garde l'élément dans la page : son centre n'en sort pas, il en reste
/// donc au moins la moitié dans le sens où on le pousse.
CarnetElement keepInPage(CarnetElement e) => e.copyWith(
      x: e.x.clamp(0.0, kPageWidth).toDouble(),
      y: e.y.clamp(0.0, kPageHeight).toDouble(),
    );

class _EditableElement extends StatefulWidget {
  const _EditableElement({
    super.key,
    required this.element,
    required this.look,
    required this.selected,
    required this.screenScale,
    required this.onSelect,
    required this.onChange,
    required this.onRemove,
    required this.onReorder,
    required this.onEditText,
    this.fresh = false,
  });

  final bool fresh;
  final CarnetElement element;
  final CarnetLook look;
  final bool selected;
  final double screenScale;
  final VoidCallback onSelect;
  final ValueChanged<CarnetElement> onChange;
  final VoidCallback onRemove;
  final VoidCallback onReorder;
  final VoidCallback onEditText;

  @override
  State<_EditableElement> createState() => _EditableElementState();
}

class _EditableElementState extends State<_EditableElement> {
  CarnetElement? _start;
  bool _lifted = false;

  CarnetElement get e => widget.element;

  void _begin() {
    _start = e;
    if (!widget.selected) widget.onSelect();
    setState(() => _lifted = true);
    CarnetSounds.play(CarnetSound.decolle);
  }

  void _end() {
    if (_lifted) {
      // L'élément se repose : contact.
      CarnetSounds.play(CarnetSound.colle);
      PhilHaptics.lightImpact();
    }
    setState(() => _lifted = false);
    _start = null;
  }

  void _onScaleStart(ScaleStartDetails d) => _begin();

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final s = _start;
    if (s == null) return;
    final k = widget.screenScale;
    final moved = e.copyWith(
      x: e.x + d.focalPointDelta.dx / k,
      y: e.y + d.focalPointDelta.dy / k,
      rotation: d.pointerCount > 1 ? s.rotation + d.rotation : null,
      scale: d.pointerCount > 1 ? s.scale * d.scale : null,
    );
    widget.onChange(keepInPage(moved));
  }

  /// Poignée en bas à droite : tourner et agrandir autour du centre.
  Offset? _handleCenter;
  double _handleStartAngle = 0;
  double _handleStartDist = 1;

  void _handleStart(DragStartDetails d) {
    _start = e;
    final box = context.findRenderObject() as RenderBox;
    final size = elementBaseSize(e, widget.look.catalog);
    _handleCenter = box.localToGlobal(Offset(size.width / 2, size.height / 2));
    final v = d.globalPosition - _handleCenter!;
    _handleStartAngle = v.direction;
    _handleStartDist = math.max(v.distance, 1.0);
    setState(() => _lifted = true);
  }

  void _handleUpdate(DragUpdateDetails d) {
    final s = _start;
    final c = _handleCenter;
    if (s == null || c == null) return;
    final v = d.globalPosition - c;
    widget.onChange(e.copyWith(
      rotation: s.rotation + v.direction - _handleStartAngle,
      scale: s.scale * v.distance / _handleStartDist,
    ));
  }

  /// Animation d'arrivée d'un élément tout juste posé, puis le contact.
  bool _arrived = false;

  Widget _arrival(Widget child) {
    if (!widget.fresh || _arrived) return child;
    final photo = e.type == CarnetElementType.photo;
    return ElementArrival(
      photo: photo,
      onLanded: () {
        _arrived = true;
        CarnetSounds.play(CarnetSound.colle);
        PhilHaptics.lightImpact();
        if (photo && e.ribbon != null) {
          // Le ruban se déroule à 620 ms.
          Future<void>.delayed(const Duration(milliseconds: 20), () {
            CarnetSounds.play(CarnetSound.ruban);
            PhilHaptics.selectionClick();
          });
        }
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final toile = look.carnet.toile;
    final size = elementBaseSize(e, look.catalog);
    final scaled = size * e.scale;
    // Les poignées gardent leur taille à l'écran quel que soit l'agrandissement.
    const pad = 26.0;
    final boxW = scaled.width + pad * 2;
    final boxH = scaled.height + pad * 2;
    return Positioned(
      left: e.x - boxW / 2,
      top: e.y - boxH / 2,
      width: boxW,
      height: boxH,
      child: Transform.rotate(
        angle: e.rotation,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: pad,
              top: pad,
              width: scaled.width,
              height: scaled.height,
              child: Semantics(
                label: _label(e),
                selected: widget.selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (widget.selected && e.type == CarnetElementType.papier) {
                      widget.onEditText();
                    } else {
                      PhilHaptics.selectionClick();
                      widget.onSelect();
                    }
                  },
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: (_) => _end(),
                  child: AnimatedScale(
                    scale: _lifted ? 1.05 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    child: _arrival(FittedBox(
                      child: CarnetElementView(
                          element: e, look: look, fresh: widget.fresh),
                    )),
                  ),
                ),
              ),
            ),
            if (widget.selected) ...[
              Positioned(
                left: pad - 5,
                top: pad - 5,
                width: scaled.width + 10,
                height: scaled.height + 10,
                child: IgnorePointer(
                  child: CustomPaint(painter: _DashedBox(toile)),
                ),
              ),
              _Handle(
                left: pad - 20,
                top: pad - 20,
                color: toile,
                icon: Icons.close_rounded,
                label: 'Enlever',
                onTap: () {
                  PhilHaptics.lightImpact();
                  widget.onRemove();
                },
              ),
              _Handle(
                left: boxW - pad - 10,
                top: pad - 8,
                color: toile,
                icon: null,
                label: 'Devant ou derrière',
                onTap: () {
                  PhilHaptics.selectionClick();
                  widget.onReorder();
                },
              ),
              _Handle(
                left: boxW - pad - 20,
                top: boxH - pad - 10,
                color: toile,
                icon: Icons.refresh_rounded,
                label: 'Tourner et agrandir',
                onPanStart: _handleStart,
                onPanUpdate: _handleUpdate,
                onPanEnd: (_) => _end(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _label(CarnetElement e) => switch (e.type) {
      CarnetElementType.photo => 'Photo',
      CarnetElementType.sticker => 'Plante',
      CarnetElementType.timbre => 'Timbre',
      CarnetElementType.mot => 'Mot « ${e.ref} »',
      CarnetElementType.ruban => 'Ruban',
      CarnetElementType.papier =>
        (e.text ?? '').isEmpty ? 'Papier' : 'Papier : ${e.text}',
    };

class _Handle extends StatelessWidget {
  const _Handle({
    required this.left,
    required this.top,
    required this.color,
    required this.icon,
    required this.label,
    this.onTap,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
  });

  final double left;
  final double top;
  final Color color;

  /// `null` : flèche ↕ dessinée (capture 11).
  final IconData? icon;
  final String label;
  final VoidCallback? onTap;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;
  final GestureDragEndCallback? onPanEnd;

  @override
  Widget build(BuildContext context) => Positioned(
        left: left - 6,
        top: top - 6,
        width: 42.0,
        height: 42.0,
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            onPanStart: onPanStart,
            onPanUpdate: onPanUpdate,
            onPanEnd: onPanEnd,
            child: Center(
              child: Container(
                width: 30.0,
                height: 30.0,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 4,
                        offset: Offset(0, 1.5))
                  ],
                ),
                child: icon == null
                    ? const CustomPaint(painter: _UpDownArrow())
                    : Icon(icon, size: 17.0, color: Colors.white),
              ),
            ),
          ),
        ),
      );
}

class _DashedBox extends CustomPainter {
  const _DashedBox(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    const dash = 4.0;
    const gap = 3.0;
    void line(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      for (var t = 0.0; t < len; t += dash + gap) {
        canvas.drawLine(a + dir * t, a + dir * math.min(t + dash, len), p);
      }
    }

    final r = Offset.zero & size;
    line(r.topLeft, r.topRight);
    line(r.topRight, r.bottomRight);
    line(r.bottomRight, r.bottomLeft);
    line(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color;
}

/// Flèche ↕ de la poignée « devant ou derrière ».
class _UpDownArrow extends CustomPainter {
  const _UpDownArrow();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(c.translate(0, -7), c.translate(0, 7), p);
    canvas.drawPath(
        Path()
          ..moveTo(c.dx - 3.5, c.dy - 3.5)
          ..lineTo(c.dx, c.dy - 7)
          ..lineTo(c.dx + 3.5, c.dy - 3.5)
          ..moveTo(c.dx - 3.5, c.dy + 3.5)
          ..lineTo(c.dx, c.dy + 7)
          ..lineTo(c.dx + 3.5, c.dy + 3.5),
        p);
  }

  @override
  bool shouldRepaint(_UpDownArrow old) => false;
}
