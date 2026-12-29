import 'dart:async';

import '/backend/daily_missions.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/phil_rig.dart';
import 'package:flutter/material.dart';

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

/// Lieu de l'accueil. Couleurs de `phil_app.json` (`lieux`) : sol, bloc de
/// l'humeur et bouton plus, barre de navigation. Le texte est blanc partout.
enum HomeDecor {
  cabane('La cabane', Color(0xFF3F9270), Color(0xFF34795D), Color(0xFF34795D)),
  jardin('Le jardin', Color(0xFF43A566), Color(0xFF348A53), Color(0xFF348A53),
      Color(0xFFAEE6F8)),
  salon('Le salon', Color(0xFF2F8F86), Color(0xFF267A72), Color(0xFF267A72),
      Color(0xFFFEE9C5)),
  plage('La plage', Color(0xFFEDC687), Color(0xFFC98F4D), Color(0xFFB97C3C)),
  lac('Le lac', Color(0xFF4C9650), Color(0xFF3C7D41), Color(0xFF3C7D41)),
  bain('Le bain chaud', Color(0xFF3B8FC4), Color(0xFF2F7BAE), Color(0xFF2F79AB),
      Color(0xFFD2F1E9)),
  foret('La forêt', Color(0xFF467858), Color(0xFF386349), Color(0xFF386349)),
  camp('Le camp', Color(0xFF315A4D), Color(0xFF264A3F), Color(0xFF264A3F));

  const HomeDecor(this.nom, this.ground, this.plus, this.nav, [this.haut]);

  final String nom;

  /// Sol : couleur unie derrière l'interface.
  final Color ground;

  /// Bloc de l'humeur et bouton plus du titre des missions.
  final Color plus;

  /// Barre de navigation.
  final Color nav;

  /// Décors de 390 × 844 (jardin, salon, bain) : couleur du haut de
  /// l'image, prolongée sous la barre d'état. Provisoire : voir le journal,
  /// « Pour Studio » (une image de 914 de haut comme les autres lieux).
  final Color? haut;

  /// « Humeur de Phil' », titre des missions et signe plus.
  Color get text => Colors.white;

  /// Décor plein cadre (390 × 844, posé à y = 0). Les autres font 390 × 914
  /// et sont posés à y = −70 : ils couvrent la barre d'état.
  bool get plein => haut != null;

  String get image => switch (this) {
        jardin ||
        salon ||
        bain =>
          'assets/images/capy/decors/${name}_arriere.webp',
        plage || lac || camp => '$kHomeV2Dir/decors/${name}_haut_fixe.png',
        cabane || foret => '$kHomeV2Dir/decors/${name}_haut.png',
      };

  /// Calque posé devant Phil' (le bord du bain).
  String? get devant =>
      this == bain ? 'assets/images/capy/decors/bain_devant.webp' : null;

  /// Morceaux animés de `phil_decor_vivant.json`.
  bool get vivant =>
      this == cabane || this == plage || this == lac || this == camp;

  /// Barre d'état claire sur les décors sombres.
  bool get darkTop => this == foret || this == camp;
}

/// La nuit (22 h à 6 h), quel que soit le lieu.
const kHomeNightGround = Color(0xFF39489A);
const kHomeNightBlock = Color(0xFF2E3B82);

/// Lieu affiché sur l'accueil : celui où vit Phil' (`PhilShop.state.lieu`,
/// choisi dans la boutique), la cabane au départ. En version de test, un
/// appui long sur les réglages montre le lieu suivant, sans l'acheter.
final homeDecor = ValueNotifier(HomeDecor.cabane);

bool _suitLeLieu = false;
String? _lieuVu;

/// Suit le lieu de la boutique (à appeler une fois l'utilisateur connu).
Future<void> loadHomeDecor() async {
  if (!_suitLeLieu) {
    _suitLeLieu = true;
    PhilShop.instance.addListener(_lieuChange);
  }
  try {
    await PhilShop.instance.load();
  } catch (_) {}
  _lieuChange();
}

void _lieuChange() {
  final lieu = PhilShop.instance.state.lieu;
  if (lieu == _lieuVu) return;
  _lieuVu = lieu;
  homeDecor.value = HomeDecor.values.where((d) => d.name == lieu).firstOrNull ??
      HomeDecor.cabane;
}

void nextHomeDecor() {
  homeDecor.value =
      HomeDecor.values[(homeDecor.value.index + 1) % HomeDecor.values.length];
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
    // Rubik embarquée (`assets/fonts/Rubik-VF.ttf`) : la même que celle des
    // écrans du capybara, sans rien télécharger.
    TextStyle(
      fontFamily: 'RubikCapy',
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      decoration: TextDecoration.none,
      fontSize: size,
      fontWeight: weight,
      color: color,
      // La maquette rend Rubik un peu plus serrée (≈ 1,5 % sur un titre,
      // mesuré sur les captures de référence).
      letterSpacing: -0.008 * size,
      height: lineHeight == null ? null : lineHeight / size,
    );

const kHomeV2Ink = Color(0xFF43301F);
