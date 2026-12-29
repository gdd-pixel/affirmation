import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'carnet_theme.dart';

/// Taille de la couverture fermée, en points (fiche, point 3).
const kCoverSize = Size(280.0, 416.0);

/// Couverture du carnet, dessinée à 280 × 416 (à agrandir par le parent).
/// Toile et trame, dos, cadre doré, titre, dorure, prénom, élastique,
/// tranche des pages. [behind] : photo et eucalyptus de la couverture
/// fermée (pas pendant l'ouverture).
class CarnetCover extends StatelessWidget {
  const CarnetCover({
    super.key,
    required this.look,
    required this.dorure,
    required this.title,
    required this.prenom,
    this.decorations = true,
    this.pages = true,
  });

  final CarnetLook look;
  final String dorure;
  final String title;
  final String prenom;

  /// Photo derrière et eucalyptus sous l'élastique.
  final bool decorations;

  /// Tranche des pages qui dépasse à droite et en bas.
  final bool pages;

  @override
  Widget build(BuildContext context) {
    final c = look.carnet;
    final catalog = look.catalog;
    return SizedBox.fromSize(
      size: kCoverSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (decorations) ...[
            // Photo qui dépasse derrière (provisoire : aucune image livrée,
            // voir « Pour Studio »).
            Positioned(
              left: 176.0,
              top: -4.0,
              child: Transform.rotate(
                angle: 9 * math.pi / 180,
                child: Container(
                  width: 92.0,
                  height: 112.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE3D3),
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 188.0,
              top: -12.0,
              child: Transform.rotate(
                angle: 3 * math.pi / 180,
                child: Container(
                  width: 98.0,
                  height: 118.0,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2.0),
                    boxShadow: const [
                      BoxShadow(color: Color(0x14000000), blurRadius: 3.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (pages)
            // Tranche des pages, sous la couverture.
            Positioned(
              left: 8.0,
              top: 5.0,
              right: -4.0,
              bottom: -5.0,
              child: CustomPaint(
                painter: _PagesEdgePainter(catalog.tranche1, catalog.tranche2),
              ),
            ),
          Positioned.fill(
            child: CoverBoard(look: look),
          ),
          // Cadre doré.
          Positioned(
            left: 42.0,
            top: 17.5,
            right: 19.0,
            bottom: 18.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: c.dorure, width: 1.2),
              ),
            ),
          ),
          // Titre.
          Positioned(
            left: 85.0,
            right: 65.0,
            // Ligne de base de « Carnet » à 115.
            top: 115.0 - 0.735 * 1.11 * 35.0,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 3,
              style: CarnetFonts.printed(35.0, c.dorure, height: 1.11),
            ),
          ),
          // Dorure : centrée sous le titre, le haut à 216 (prototype).
          Positioned(
            left: 150.0 - CarnetDorure.taille(dorure).width / 2,
            top: 216.0,
            child: CarnetDorure(id: dorure, color: c.dorure),
          ),
          // Prénom.
          Positioned(
            left: 42.0,
            right: 19.0,
            // Ligne de base à 364.
            top: 364.0 - 0.735 * 17.0,
            child: Text(
              prenom,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CarnetFonts.printed(17.0, c.dorure, italic: true),
            ),
          ),
          if (decorations)
            // Eucalyptus glissé sous l'élastique.
            Positioned(
              left: 247.0 - 26.0,
              top: 286.0 - 90.5,
              child: Transform.rotate(
                angle: 13 * math.pi / 180,
                child: Image.asset(
                  catalog.image('herbier_eucalyptus').path,
                  width: 52.0,
                  height: 181.0,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          // Élastique, de 22 à 31 du bord droit.
          Positioned(
            right: 22.0,
            top: 0.0,
            bottom: 0.0,
            width: 9.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.elastique,
                border: Border.symmetric(
                  vertical: BorderSide(
                      color: Color.lerp(c.elastique, Colors.black, 0.12)!,
                      width: 0.6),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Toile de la couverture (sans titre) : coins 5 à gauche et 9 à droite,
/// trame répétée tous les 5 points, dos de 25.
class CoverBoard extends StatelessWidget {
  const CoverBoard({super.key, required this.look, this.spine = true});

  final CarnetLook look;
  final bool spine;

  static const radius = BorderRadius.only(
    topLeft: Radius.circular(5.0),
    bottomLeft: Radius.circular(5.0),
    topRight: Radius.circular(9.0),
    bottomRight: Radius.circular(9.0),
  );

  @override
  Widget build(BuildContext context) {
    final c = look.carnet;
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: Color(0x30000000), blurRadius: 14.0, offset: Offset(0, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: c.toile),
            Image.asset(
              '$kCarnetDir/toile_trame.png',
              repeat: ImageRepeat.repeat,
              // 60 px = 4 mailles : une maille tous les 5 points.
              scale: 3.0,
              color: c.trame,
              colorBlendMode: BlendMode.modulate,
              alignment: Alignment.topLeft,
            ),
            if (spine)
              Positioned(
                left: 0.0,
                top: 0.0,
                bottom: 0.0,
                width: 25.0,
                child: ColoredBox(color: c.trancheEtBarre),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dorure (Phil', eucalyptus, cosmos, lune, ginkgo), teinte au choix, dans
/// un carré : la taille du dessin suit celle de l'image livrée.
class CarnetDorure extends StatelessWidget {
  const CarnetDorure({super.key, required this.id, required this.color});

  final String id;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final catalog = CarnetPrefs.instance.catalog ?? CarnetCatalog.loaded;
    final image = catalog?.images['dorure_$id'];
    if (image == null) return const SizedBox.shrink();
    final t = taille(id);
    return TintedImage(
      image.path,
      color: color,
      width: t.width,
      height: t.height,
    );
  }

  /// Tailles sur une couverture de 280 de large (`DOR` du prototype).
  static const _tailles = <String, Size>{
    'phil': Size(62.0, 53.0),
    'eucalyptus': Size(24.0, 84.0),
    'cosmos': Size(36.0, 82.0),
    'lune': Size(52.0, 54.0),
    'ginkgo': Size(42.0, 66.0),
  };

  static Size taille(String id) => _tailles[id] ?? const Size(52.0, 54.0);
}

class _PagesEdgePainter extends CustomPainter {
  const _PagesEdgePainter(this.fill, this.line);

  final Color fill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndCorners(
      Offset.zero & size,
      topRight: const Radius.circular(7.0),
      bottomRight: const Radius.circular(7.0),
      bottomLeft: const Radius.circular(4.0),
    );
    canvas.drawRRect(
        r.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x22000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawRRect(r, Paint()..color = fill);
    final p = Paint()
      ..color = line
      ..strokeWidth = 0.7;
    for (final d in [1.6, 3.0]) {
      canvas.drawLine(Offset(size.width - d, 6),
          Offset(size.width - d, size.height - 6), p);
      canvas.drawLine(Offset(6, size.height - d),
          Offset(size.width - 6, size.height - d), p);
    }
  }

  @override
  bool shouldRepaint(_PagesEdgePainter old) =>
      old.fill != fill || old.line != line;
}

/// Stylo posé à côté du carnet fermé : largeur 190, à (232, 452), −66°.
class CarnetPen extends StatelessWidget {
  const CarnetPen({super.key});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -66 * math.pi / 180,
      child: Image.asset(
        '$kCarnetDir/stylo.webp',
        width: 190.0,
        height: 15.4,
        fit: BoxFit.fill,
      ),
    );
  }
}
