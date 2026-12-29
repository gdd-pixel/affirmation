import 'package:flutter/material.dart';

import '/components/capy/capy_ui.dart';

/// Rose du fond de l'ancienne animation de démarrage (l'ourson).
const kSplashColor = Color(0xFFF9CBC7);

/// Vert du démarrage du capybara, repris par les écrans de lancement natifs
/// (ios/Runner/Base.lproj/LaunchScreen.storyboard,
/// android/app/src/main/res/values/colors.xml) pour éviter un flash, et par
/// le premier écran de l'onboarding.
const kSplashCapy = Color(0xFF43A566);

/// Écran de démarrage du prototype (`demarre` dans onboarding.js) : la tête
/// de Phil' et « Phil'O » sur le vert du jardin. Aussi affiché pendant les
/// chargements qui suivent le démarrage.
class SplashImage extends StatelessWidget {
  const SplashImage({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: kSplashCapy,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(capyImg('visage_content'), width: 150.0),
              const SizedBox(height: 8.0),
              Text(
                'Phil’O',
                textDirection: TextDirection.ltr,
                style: capyTexte(42.0, FontWeight.w700, Colors.white).copyWith(
                    letterSpacing: -0.5, decoration: TextDecoration.none),
              ),
            ],
          ),
        ),
      );
}

/// L'ancien écran de démarrage (l'ourson animé, boucle de 5 s). Plus
/// affiché ; gardé jusqu'à la validation d'Antoine.
class SplashImageOurson extends StatelessWidget {
  const SplashImageOurson({super.key});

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
