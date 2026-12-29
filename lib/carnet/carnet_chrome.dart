import 'dart:math' as math;

import '/components/accueil_v2/home_v2_style.dart';
import '/components/capy/capy_ui.dart';
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';

import 'carnet_theme.dart';

/// Les captures de Studio sont en 390 × 844, sans zone sûre. On y place
/// tout en « unités de capture » : `y` part du haut de la zone sûre, et
/// l'ensemble est réduit si l'écran est plus petit (ou la barre plus haute).
@immutable
class CarnetFrame {
  const CarnetFrame._(this.k, this.top, this.bottom, this.size, this.left);

  /// [chrome] : hauteur de la barre du bas dans la capture (barre de
  /// navigation 78, barre d'outils 88), posée sous le cadre.
  factory CarnetFrame.of(BuildContext context, {double chrome = 78.0}) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    // viewPadding : ne change pas quand le clavier s'ouvre.
    final top = mq.viewPadding.top;
    final bottom = mq.viewPadding.bottom;
    final k = math.min(
      size.width / 390.0,
      (size.height - top - bottom - chrome) / (844.0 - chrome),
    );
    return CarnetFrame._(k, top, bottom, size, (size.width - 390.0 * k) / 2);
  }

  /// Échelle des unités de capture.
  final double k;

  /// Marges de l'appareil.
  final double top;
  final double bottom;
  final Size size;

  /// Décalage horizontal pour centrer le cadre de 390.
  final double left;

  double y(double v) => top + v * k;
  double x(double v) => left + v * k;
}

/// Fond uni du carnet et feuillage teinté par-dessus (`bureau_feuillage`,
/// 390 × 914 posé à y = −70, sous la barre d'état).
class CarnetBackdrop extends StatelessWidget {
  const CarnetBackdrop({super.key, required this.look});

  final CarnetLook look;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final image = look.catalog.image('bureau_feuillage');
    final s = w / image.size.width;
    return ColoredBox(
      color: look.fond.fond,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: image.origin.dx * s,
            top: image.origin.dy * s,
            width: image.size.width * s,
            height: image.size.height * s,
            child: TintedImage(image.path, color: look.fond.feuillage),
          ),
        ],
      ),
    );
  }
}

/// Fondu de 350 ms entre deux couleurs de carnet ou de fond.
class AnimatedCarnetLook extends StatelessWidget {
  const AnimatedCarnetLook({
    super.key,
    required this.look,
    required this.builder,
  });

  final CarnetLook look;
  final Widget Function(BuildContext, CarnetLook) builder;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return TweenAnimationBuilder<CarnetLook>(
      tween: _LookTween(end: look),
      duration: Duration(milliseconds: reduce ? 200 : 350),
      curve: Curves.easeOut,
      builder: (context, value, _) => builder(context, value),
    );
  }
}

class _LookTween extends Tween<CarnetLook> {
  _LookTween({required CarnetLook end}) : super(begin: end, end: end);

  @override
  CarnetLook lerp(double t) => CarnetLook.lerp(begin!, end!, t);
}

enum CarnetIcon { back, check, grid, close }

/// Bouton rond couleur papier (44 de diamètre) en haut des écrans du carnet.
class CarnetRoundButton extends StatelessWidget {
  const CarnetRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.label,
    this.ink = const Color(0xFF3A3A34),
    this.paper = const Color(0xFFFBF9F3),
  });

  final CarnetIcon icon;
  final VoidCallback onTap;
  final String label;
  final Color ink;
  final Color paper;

  @override
  Widget build(BuildContext context) {
    // Le rond du capybara (48, en relief, trait épais), centré sur la
    // place de 44 des captures du carnet.
    final trait = switch (icon) {
      CarnetIcon.back => CapyTrait.retour,
      CarnetIcon.check => CapyTrait.coche,
      CarnetIcon.close => CapyTrait.ferme,
      CarnetIcon.grid => null,
    };
    return SizedBox(
      width: 44.0,
      height: 44.0,
      child: OverflowBox(
        minWidth: 48.0,
        maxWidth: 48.0,
        minHeight: 48.0,
        maxHeight: 48.0,
        child: CapyRelief(
          onTap: onTap,
          label: label,
          couleur: paper,
          width: 48.0,
          height: 48.0,
          rayon: 24.0,
          creux: 4.0,
          alignment: Alignment.center,
          child: trait != null
              ? CapyPicto(trait)
              : CustomPaint(
                  size: const Size.square(44.0),
                  painter: _IconPainter(icon, ink)),
        ),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.icon, this.color);

  final CarnetIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (icon) {
      case CarnetIcon.back:
        canvas.drawPath(
            Path()
              ..moveTo(c.dx + 3, c.dy - 7)
              ..lineTo(c.dx - 4, c.dy)
              ..lineTo(c.dx + 3, c.dy + 7),
            p);
      case CarnetIcon.check:
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - 6.5, c.dy + 0.5)
              ..lineTo(c.dx - 2, c.dy + 5)
              ..lineTo(c.dx + 7, c.dy - 5),
            p);
      case CarnetIcon.close:
        canvas.drawLine(c + const Offset(-6, -6), c + const Offset(6, 6), p);
        canvas.drawLine(c + const Offset(6, -6), c + const Offset(-6, 6), p);
      case CarnetIcon.grid:
        p.strokeWidth = 1.8;
        for (final dx in [-5.0, 2.5]) {
          for (final dy in [-5.0, 2.5]) {
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    Rect.fromLTWH(c.dx + dx - 1.25, c.dy + dy - 1.25, 5.0, 5.0),
                    const Radius.circular(1.0)),
                p);
          }
        }
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon || old.color != color;
}

/// Bouton couleur papier en pilule (« Changer la couverture »).
class CarnetPillButton extends StatelessWidget {
  const CarnetPillButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.ink,
    this.paper = const Color(0xFFFBF9F3),
  });

  final String label;
  final VoidCallback onTap;
  final Color ink;
  final Color paper;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilHaptics.selectionClick();
          onTap();
        },
        child: Container(
          height: 45.0,
          padding: const EdgeInsets.fromLTRB(22.0, 13.0, 22.0, 0.0),
          decoration: BoxDecoration(
            color: paper,
            borderRadius: BorderRadius.circular(23.0),
            // Relief du prototype : 0 3px 0 rgba(60,20,40,.14).
            boxShadow: const [
              BoxShadow(color: Color(0x243C1428), offset: Offset(0, 3)),
            ],
          ),
          child: Text(label,
              maxLines: 1, style: homeV2Text(14.5, FontWeight.w600, ink)),
        ),
      ),
    );
  }
}

/// Bouton plein couleur de la toile (« Refermer le carnet », « Écrire ma
/// phrase »).
class CarnetFilledButton extends StatelessWidget {
  const CarnetFilledButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.color,
    this.ombre,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;

  /// Couleur du relief sous le bouton (le dos du carnet).
  final Color? ombre;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilHaptics.mediumImpact();
          onTap();
        },
        child: Container(
          height: 50.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(25.0),
            boxShadow: [
              BoxShadow(
                  color: ombre ?? Color.lerp(color, Colors.black, 0.28)!,
                  offset: const Offset(0.0, 5.0)),
            ],
          ),
          child: Text(label,
              maxLines: 1,
              style: homeV2Text(16.0, FontWeight.w600, Colors.white)),
        ),
      ),
    );
  }
}

/// Hauts et bas des polices (hhea), pour placer un texte par sa ligne de
/// base comme sur les captures.
enum CarnetFont {
  rubik(0.935, 0.25),
  newsreader(0.735, 0.265),
  hand(1.0771, 0.7754);

  const CarnetFont(this.ascent, this.descent);

  final double ascent;
  final double descent;

  /// Haut de la boîte d'un texte dont la première ligne de base est à
  /// [baseline]. [height] : interligne relatif (null : celui de la police).
  double top(double baseline, double size, {double? height}) {
    if (height == null) return baseline - ascent * size;
    return baseline - ascent / (ascent + descent) * height * size;
  }
}

/// Hauteur réelle du clavier (le Scaffold de la page principale la retire
/// de son contenu en le réduisant).
double carnetKeyboard(BuildContext context) =>
    MediaQueryData.fromView(View.of(context)).viewInsets.bottom;
