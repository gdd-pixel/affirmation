import 'package:flutter/material.dart';

/// Mascotte animée qui fait coucou (WebP animé en boucle de 10 s).
///
/// La vidéo a un fond gris clair uni (244, 246, 250) : une correction de
/// couleur le ramène exactement au rose de l'app (255, 241, 239), et les
/// bords sont estompés pour qu'aucun cadre ne se voie.
class WavingMascot extends StatelessWidget {
  const WavingMascot({super.key, this.width = 240.0});

  final double width;

  static const _asset = 'assets/images/mascotte_coucou.webp';

  /// Gris du fond de la vidéo → rose de l'app, canal par canal.
  static const _toAppPink = ColorFilter.matrix([
    255 / 244, 0, 0, 0, 0, //
    0, 241 / 246, 0, 0, 0, //
    0, 0, 239 / 250, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    Widget fade(Axis axis, Widget child) => ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: axis == Axis.horizontal
                ? Alignment.centerLeft
                : Alignment.topCenter,
            end: axis == Axis.horizontal
                ? Alignment.centerRight
                : Alignment.bottomCenter,
            colors: const [
              Colors.transparent,
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            stops: const [0.0, 0.08, 0.92, 1.0],
          ).createShader(bounds),
          child: child,
        );

    return SizedBox(
      width: width,
      height: width * 720 / 1280,
      child: fade(
        Axis.vertical,
        fade(
          Axis.horizontal,
          ColorFiltered(
            colorFilter: _toAppPink,
            child: Image.asset(
              _asset,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              // Version fixe si l'image ne peut pas être lue.
              errorBuilder: (context, error, stack) => Image.asset(
                'assets/images/Untitled_design_(64).png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
