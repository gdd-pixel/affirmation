import '/components/accueil_v2/home_v2_style.dart';
import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_model.dart';
import 'carnet_theme.dart';

/// Le sceau de cire d'un rêve arrivé : `sceau_1_cire`, `sceau_2_creux` et
/// `sceau_3_relief` posés dans un carré de 240 (leurs origines du JSON),
/// teintés `signet_et_cire`, `cire_creux` et `cire_relief`.
class CarnetSeal extends StatelessWidget {
  const CarnetSeal({super.key, required this.look, required this.size});

  final CarnetLook look;

  /// Côté du carré de 240.
  final double size;

  static const canvas = 240.0;

  /// Place du sceau dans la page (fiche : posé à (214, 372), carré de 111).
  static const pageLeft = 211.0;
  static const pageTop = 369.0;
  static const pageSize = 111.0;

  /// Inclinaison du sceau posé dans la page (−8°).
  static const pageAngle = -8 * 3.141592653589793 / 180;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final k = size / canvas;
    Widget layer(String key, Color color) {
      final img = c.image(key);
      return Positioned(
        left: img.origin.dx * k,
        top: img.origin.dy * k,
        width: img.size.width * k,
        height: img.size.height * k,
        child: TintedImage(img.path, color: color),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          // Ombre portée de la cire.
          Positioned(
            left: size * 0.08,
            top: size * 0.1,
            width: size * 0.86,
            height: size * 0.86,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: Color(0x30000000),
                      blurRadius: 6,
                      offset: Offset(0, 3)),
                ],
              ),
            ),
          ),
          layer('sceau_1_cire', look.carnet.signetEtCire),
          layer('sceau_2_creux', look.carnet.cireCreux),
          layer('sceau_3_relief', look.carnet.cireRelief),
        ],
      ),
    );
  }
}

/// Feuille « C'est arrivé. » (capture 07).
class ArrivedSheet extends StatelessWidget {
  const ArrivedSheet({
    super.key,
    required this.look,
    required this.page,
    required this.stamp,
    required this.onClose,
  });

  final CarnetLook look;
  final CarnetPage page;

  /// Timbre gagné (`timbre_…`), ou `null` s'il n'y en a plus à gagner.
  final String? stamp;
  final VoidCallback onClose;

  /// Phrase de la feuille : le nombre de jours depuis la date de la page.
  static String message(CarnetPage page, {required bool stamp, DateTime? now}) {
    final created = page.createdAt;
    final today = now ?? DateTime.now();
    final days = created == null
        ? 0
        : DateTime(today.year, today.month, today.day)
            .difference(DateTime(created.year, created.month, created.day))
            .inDays;
    final when = days < 2
        ? 'Tu l’avais écrit il y a peu.'
        : 'Tu l’avais écrit il y a $days jours.';
    return stamp
        ? '$when Le sceau marque la page, et tu gagnes un nouveau timbre.'
        : '$when Le sceau marque la page.';
  }

  @override
  Widget build(BuildContext context) {
    final f = CarnetFrame.of(context, chrome: 88.0);
    final c = look.catalog;
    // Haut de la feuille à y = 596 dans le cadre de la capture.
    final height = f.size.height - f.y(596.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.page,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0 * f.k)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x26000000), blurRadius: 18, offset: Offset(0, -4)),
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
                Positioned(
                  left: 24.0,
                  top: CarnetFont.newsreader.top(52.0, 29.0),
                  child: Text('C’est arrivé.',
                      style: CarnetFonts.printed(29.0, look.carnet.toile)),
                ),
                Positioned(
                  left: 24.0,
                  width: stamp == null ? 342.0 : 222.0,
                  top: CarnetFont.rubik.top(88.0, 15.0, height: 20.0 / 15.0),
                  child: Text(
                    message(page, stamp: stamp != null),
                    style: homeV2Text(15.0, FontWeight.w400, c.texteImprime)
                        .copyWith(height: 20.0 / 15.0),
                  ),
                ),
                if (stamp != null)
                  Positioned(
                    left: 283.0,
                    top: 33.0,
                    child: _StampLanding(
                      child: Transform.rotate(
                        angle: 0.04,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(boxShadow: [
                            BoxShadow(
                                color: Color(0x24000000),
                                blurRadius: 4,
                                offset: Offset(0, 2))
                          ]),
                          child: Image.asset(c.image(stamp!).path,
                              width: 84.0, height: 84.0 * 220 / 180),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 24.0,
                  right: 24.0,
                  top: 172.0,
                  height: 52.0,
                  child: CarnetFilledButton(
                    label: 'Bravo à moi',
                    color: look.carnet.toile,
                    ombre: look.carnet.trancheEtBarre,
                    onTap: onClose,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le timbre se pose sur la feuille, 400 ms après qu'elle commence à
/// monter (1350 ms après le toucher).
class _StampLanding extends StatelessWidget {
  const _StampLanding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      builder: (context, v, child) {
        final p = ((v * 750 - 400) / 350).clamp(0.0, 1.0);
        if (reduce) return Opacity(opacity: p, child: child);
        final scale = p < 0.6
            ? 1.6 - 0.7 * Curves.easeIn.transform(p / 0.6)
            : 0.9 + 0.1 * Curves.easeOut.transform((p - 0.6) / 0.4);
        return Opacity(
          opacity: (p * 3).clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: child,
    );
  }
}
