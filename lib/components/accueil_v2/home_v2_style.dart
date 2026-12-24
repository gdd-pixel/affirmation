import 'dart:async';

import '/backend/daily_missions.dart';
import '/components/accueil_v2/phil_rig.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Accueil v2 : décors, humeurs de Phil', stickers et police, d'après
/// `docs/phil/accueil/FICHE.md`. Les mesures sont celles de la maquette, en
/// points pour un écran de 390 × 844.

const kHomeV2Dir = 'assets/images/accueil_v2';

/// Largeur de la maquette : sur un autre écran, le décor, Phil' et sa bulle
/// sont multipliés par `largeur / 390`.
const kHomeV2Width = 390.0;

/// Début de la zone qui défile (bloc Humeur), sous le décor.
const kHomeV2ScrollTop = 446.0;

/// Les stickers PNG débordent de leur taille de maquette (bande blanche et
/// ombre) : affichés à `taille × 1,19`, centrés au même point.
const kStickerOverflow = 1.19;

/// Décor de l'accueil (fiche, section 3).
enum HomeDecor {
  cabane(Color(0xFF3F8F70), Color(0xFF2F7258), Color(0xFF4A9A7A),
      Color(0xFFFFFFFF)),
  lac(Color(0xFF4A9550), Color(0xFF367639), Color(0xFF569F5C),
      Color(0xFFFFFFFF)),
  foret(Color(0xFF46775A), Color(0xFF335C44), Color(0xFF528467),
      Color(0xFFFFFFFF)),
  plage(Color(0xFFECC587), Color(0xFFD2A15A), Color(0xFFA8713D),
      Color(0xFF5C3A17)),
  camp(Color(0xFF33594F), Color(0xFF23423B), Color(0xFF42695E),
      Color(0xFFFFFFFF));

  const HomeDecor(this.ground, this.plus, this.nav, this.text);

  /// Sol : couleur unie derrière l'interface.
  final Color ground;

  /// Bouton plus du titre des missions.
  final Color plus;

  /// Barre de navigation.
  final Color nav;

  /// « Humeur de Phil' », titre des missions et signe plus.
  final Color text;

  /// Décor de 390 × 914, posé à y = −70 : il couvre la barre d'état.
  String get image => '$kHomeV2Dir/decors/${name}_haut.png';

  /// Barre d'état claire sur les décors sombres.
  bool get darkTop => this == foret || this == camp;
}

/// Décor affiché, gardé sur le téléphone. `cabane` par défaut ; en version
/// de test, un appui long sur les réglages passe au suivant.
final homeDecor = ValueNotifier(HomeDecor.cabane);

const _decorKey = 'home_v2_decor';

Future<void> loadHomeDecor() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_decorKey);
    homeDecor.value =
        HomeDecor.values.where((d) => d.name == saved).firstOrNull ??
            HomeDecor.cabane;
  } catch (_) {}
}

void nextHomeDecor() {
  final next =
      HomeDecor.values[(homeDecor.value.index + 1) % HomeDecor.values.length];
  homeDecor.value = next;
  unawaited(SharedPreferences.getInstance()
      .then((prefs) => prefs.setString(_decorKey, next.name))
      .catchError((_) => true));
}

/// Humeur de Phil' selon le nombre de missions faites aujourd'hui
/// (fiche, section 7).
enum PhilMood {
  triste('Pas la forme…', PhilFace.triste, PhilPose(dy: 16.0, r: -4.0)),
  ronchon('Mouais…', PhilFace.ronchon, PhilPose(dy: 6.0)),
  content('Ça va mieux !', PhilFace.joie, PhilPose()),
  joyeux('Je suis content !', PhilFace.joyeux, PhilPose()),
  auxAnges('Trop heureux !', PhilFace.rire, PhilPose());

  const PhilMood(this.bubble, this.face, this.pose);

  final String bubble;
  final PhilFace face;
  final PhilPose pose;

  /// Sticker de la jauge.
  String get sticker => '$kHomeV2Dir/stickers/humeur_${switch (this) {
        triste => 'triste',
        ronchon => 'ronchon',
        content => 'content',
        joyeux => 'joyeux',
        auxAnges => 'aux_anges',
      }}.png';

  /// Triste ou ronchon : pas de saut ni de coucou.
  bool get low => this == triste || this == ronchon;

  /// Humeur pour [done] missions faites sur [total] : triste à zéro, aux
  /// anges quand tout est fait, et les étapes entre les deux.
  static PhilMood of(int done, int total) {
    if (done <= 0) return triste;
    if (total > 0 && done >= total) return auxAnges;
    // 4 missions par jour : 1 ronchon, 2 content, 3 joyeux.
    return PhilMood.values[done.clamp(1, 3)];
  }
}

/// Sticker d'une mission (fiche, section 6).
String missionSticker(DailyMission mission) =>
    '$kHomeV2Dir/stickers/mission_${mission.name}.png';

/// Taille de maquette du sticker dans le carré d'une carte.
double missionStickerSize(DailyMission mission) => switch (mission) {
      DailyMission.breathing => 36.0,
      DailyMission.categories => 33.0,
      _ => 35.0,
    };

String homeSticker(String name) => '$kHomeV2Dir/stickers/$name.png';

/// Sticker affiché à sa taille de maquette [size], centré dans une boîte de
/// cette taille, en débordant (bande blanche et ombre comprises).
class HomeSticker extends StatelessWidget {
  const HomeSticker(this.asset, {super.key, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shown = size * kStickerOverflow;
    return SizedBox.square(
      dimension: size,
      child: OverflowBox(
        minWidth: shown,
        maxWidth: shown,
        minHeight: shown,
        maxHeight: shown,
        child: Image.asset(asset,
            width: shown,
            height: shown,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium),
      ),
    );
  }
}

/// Police de l'accueil et de la barre de navigation : Rubik.
TextStyle homeV2Text(double size, FontWeight weight, Color color,
        {double? lineHeight}) =>
    GoogleFonts.rubik(
      fontSize: size,
      fontWeight: weight,
      color: color,
      // La maquette rend Rubik un peu plus serrée (≈ 1,5 % sur un titre,
      // mesuré sur les captures de référence).
      letterSpacing: -0.008 * size,
      height: lineHeight == null ? null : lineHeight / size,
    );

const kHomeV2Ink = Color(0xFF43301F);
