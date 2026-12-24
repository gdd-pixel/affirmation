import '/backend/phil_shop.dart';
import '/components/accueil_v2/home_v2_style.dart';
import 'package:flutter/material.dart';

/// Cabane composée avec ses meubles (boutique/FICHE.md, point 5) :
/// `cabane_vide` posée à y = −70, puis plafond, mur, coin, lit, tapis.
/// Repère du décor de l'accueil : 390 de large, multiplié par [k].
///
/// Avec le mobilier de base, le rendu est celui de `cabane_haut.png`.
class PhilRoom extends StatelessWidget {
  const PhilRoom({
    super.key,
    required this.pieces,
    required this.k,
    this.wrap,
  });

  final List<RoomPiece> pieces;
  final double k;

  /// Pour animer un meuble (arrivée dans l'essayage).
  final Widget Function(RoomPiece piece, Widget child)? wrap;

  static const emptyRoom = '$kHomeV2Dir/decors/cabane_vide.png';

  /// Hauteur du décor (914), à partir de y = −70.
  static const height = 914.0;
  static const top = -70.0;

  @override
  Widget build(BuildContext context) {
    final width = kHomeV2Width * k;
    return SizedBox(
      width: width,
      height: height * k,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset(emptyRoom,
                fit: BoxFit.fill,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium),
          ),
          for (final piece in pieces)
            Positioned(
              key: ValueKey(piece.slot),
              left: piece.rect.left * k,
              top: (piece.rect.top - top) * k,
              width: piece.rect.width * k,
              height: piece.rect.height * k,
              child: () {
                final image = Image.asset(piece.image,
                    key: ValueKey(piece.image),
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium);
                return wrap?.call(piece, image) ?? image;
              }(),
            ),
        ],
      ),
    );
  }
}
