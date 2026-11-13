import 'package:flutter/material.dart';

/// Rose du fond de l'animation de démarrage, repris par les écrans de
/// lancement natifs (ios/Runner/Base.lproj/LaunchScreen.storyboard,
/// android/app/src/main/res/values/colors.xml) pour éviter un flash.
const kSplashColor = Color(0xFFF9CBC7);

/// Écran de démarrage : Phil' animé (boucle de 5 s), plein écran. Aussi
/// affiché pendant les chargements qui suivent le démarrage, pour que
/// l'animation continue sans coupure.
class SplashImage extends StatelessWidget {
  const SplashImage({super.key});

  @override
  Widget build(BuildContext context) => Container(
        color: kSplashColor,
        child: Image.asset(
          'assets/images/splash_phil.gif',
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
        ),
      );
}
