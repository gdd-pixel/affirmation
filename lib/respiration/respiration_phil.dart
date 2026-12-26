import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'respiration_catalog.dart';

/// Phil' en situation dans les scènes de respiration : les calques du rig
/// de l'accueil (toile 700 × 766 étirée sur le repère 1199 × 1312), les
/// nouvelles pièces de `respirer_v2/rig/` et l'accessoire de l'exercice.
///
/// Un pantin simple, piloté image par image par [ScenePhilPose] : la scène
/// dit où il est, comment il penche et quel visage il fait.
const _accueil = 'assets/images/accueil_v2/phil';
const _rig = '$kRespirationDir/rig';

/// Repère du dessin de Phil'.
const kPhilRepere = Size(1199.0, 1312.0);

/// Articulations (repère 1199 × 1312), celles de `phil_animations.json`.
const _pivotHead = Offset(600.0, 650.0);
const _pivotArmLeft = Offset(422.0, 810.0);
const _pivotArmRight = Offset(778.0, 810.0);

/// Pieds : point fixe quand il s'écrase en atterrissant.
const _pivotFeet = Offset(594.0, 1290.0);

/// Joues ajoutées (`rig/joue_*`) : centre de chacune.
const _cheekLeft = Offset(438.0, 500.0);
const _cheekRight = Offset(762.0, 500.0);

enum SceneEyes {
  ouverts,
  clos,
  rire,
  tristes,
  grands,
  serres,
  baisses;

  /// Calques à dessiner (les yeux ouverts : deux yeux et leurs reflets).
  List<String> get layers => switch (this) {
        ouverts => const [
            '$_accueil/yeux_ouverts_gauche.png',
            '$_accueil/yeux_ouverts_droit.png',
            '$_accueil/reflets_gauche.png',
            '$_accueil/reflets_droit.png',
          ],
        clos => const ['$_accueil/yeux_tendres.png'],
        rire => const ['$_accueil/yeux_rire.png'],
        tristes => const ['$_accueil/yeux_tristes.png'],
        grands => const ['$_rig/yeux_grands.png'],
        serres => const ['$_rig/yeux_serres.png'],
        baisses => const ['$_rig/yeux_baisses.png'],
      };
}

enum SceneMouth {
  contente('$_accueil/bouche_contente.png'),
  sourire('$_accueil/bouche_sourire.png'),
  rire('$_accueil/bouche_rire.png'),
  souffle('$_accueil/bouche_souffle.png'),
  fermee('$_accueil/bouche_fermee.png'),
  nez('$_rig/bouche_nez.png'),
  retient('$_rig/bouche_retient.png'),
  baille('$_rig/bouche_baille.png'),
  inquiet('$_rig/bouche_inquiet.png');

  const SceneMouth(this.path);

  final String path;
}

/// Pose de Phil' à un instant (unités : points de l'écran 390 × 844 pour
/// les déplacements, degrés pour les rotations).
class ScenePhilPose {
  const ScenePhilPose({
    this.dx = 0.0,
    this.dy = 0.0,
    this.rotation = 0.0,
    this.squashX = 1.0,
    this.squashY = 1.0,
    this.headRotation = 0.0,
    this.headDy = 0.0,
    this.arm = 0.0,
    this.eyes = SceneEyes.clos,
    this.mouth = SceneMouth.contente,
    this.cheeks = 0.0,
  });

  final double dx;
  final double dy;

  /// Rotation de tout Phil' (et de sa barque) autour de ses pieds.
  final double rotation;
  final double squashX;
  final double squashY;
  final double headRotation;
  final double headDy;

  /// Bras levés de [arm] degrés (les deux, en miroir).
  final double arm;
  final SceneEyes eyes;
  final SceneMouth mouth;

  /// Joues gonflées : 0 rien, 1 pleines.
  final double cheeks;
}

/// Toutes les images dont le pantin a besoin.
Iterable<String> scenePhilImages(RespirationCatalog catalog) sync* {
  for (final n in [
    'ear_left',
    'ear_right',
    'leg_left',
    'leg_right',
    'body',
    'arm_left',
    'arm_right',
    'head',
  ]) {
    yield '$_accueil/$n.png';
  }
  for (final e in SceneEyes.values) {
    yield* e.layers;
  }
  for (final m in SceneMouth.values) {
    yield m.path;
  }
  yield '$_rig/joue_gauche.png';
  yield '$_rig/joue_droite.png';
}

final _paint = Paint()..filterQuality = FilterQuality.medium;

void _full(Canvas canvas, String path) {
  final img = RespImages.of(path);
  if (img == null) return;
  canvas.drawImageRect(
    img,
    Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
    Offset.zero & kPhilRepere,
    _paint,
  );
}

/// Image posée par son rectangle dans le repère.
void drawRespImage(Canvas canvas, RespImage? image, {double opacity = 1.0}) {
  if (image == null || opacity <= 0.0) return;
  final img = RespImages.of(image.path);
  if (img == null) return;
  final paint = opacity >= 1.0
      ? _paint
      : (Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity));
  canvas.drawImageRect(
    img,
    Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
    image.rect,
    paint,
  );
}

void _rotateAround(Canvas canvas, Offset p, double degrees) {
  if (degrees == 0.0) return;
  canvas.translate(p.dx, p.dy);
  canvas.rotate(degrees * math.pi / 180.0);
  canvas.translate(-p.dx, -p.dy);
}

/// Dessine Phil' dans sa scène. [place] : où il est (toile du rig).
void paintScenePhil(
  Canvas canvas,
  RespirationCatalog catalog,
  RespExercise exercise,
  ScenePhilPose pose,
) {
  final place = exercise.phil;
  final k = place.width / kPhilRepere.width;
  canvas.save();
  canvas.translate(place.x + pose.dx, place.y + pose.dy);
  canvas.scale(k);
  // Tout Phil' : rotation et écrasement autour des pieds.
  _rotateAround(canvas, _pivotFeet, pose.rotation);
  if (pose.squashX != 1.0 || pose.squashY != 1.0) {
    canvas.translate(_pivotFeet.dx, _pivotFeet.dy);
    canvas.scale(pose.squashX, pose.squashY);
    canvas.translate(-_pivotFeet.dx, -_pivotFeet.dy);
  }

  void head(void Function() draw) {
    canvas.save();
    canvas.translate(0.0, pose.headDy / k);
    _rotateAround(canvas, _pivotHead, pose.headRotation);
    draw();
    canvas.restore();
  }

  void arm(String name, Offset pivot, double degrees) {
    canvas.save();
    _rotateAround(canvas, pivot, degrees);
    _full(canvas, '$_accueil/$name.png');
    canvas.restore();
  }

  head(() {
    _full(canvas, '$_accueil/ear_left.png');
    _full(canvas, '$_accueil/ear_right.png');
  });
  if (place.legs) {
    _full(canvas, '$_accueil/leg_left.png');
    _full(canvas, '$_accueil/leg_right.png');
  }
  _full(canvas, '$_accueil/body.png');
  if (place.arms) {
    arm('arm_left', _pivotArmLeft, pose.arm);
    arm('arm_right', _pivotArmRight, -pose.arm);
  }
  head(() {
    _full(canvas, '$_accueil/head.png');
    for (final l in pose.eyes.layers) {
      _full(canvas, l);
    }
    _full(canvas, pose.mouth.path);
    if (pose.cheeks > 0.0) {
      final s = 0.72 + 0.5 * pose.cheeks;
      for (final (path, c) in [
        ('$_rig/joue_gauche.png', _cheekLeft),
        ('$_rig/joue_droite.png', _cheekRight),
      ]) {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.scale(s);
        canvas.translate(-c.dx, -c.dy);
        _full(canvas, path);
        canvas.restore();
      }
    }
    // L'accessoire suit la tête, au-dessus d'elle.
    final acc = exercise.accessory;
    if (acc != null) drawRespImage(canvas, catalog.head[acc]);
  });
  // La barque passe devant lui et suit tous ses mouvements.
  if (exercise.id == 'sigh') drawRespImage(canvas, catalog.extra('barque'));
  canvas.restore();
}

/// Décode les images du pantin et des scènes.
Future<void> loadRespirationImages(RespirationCatalog catalog) =>
    RespImages.loadAll([...catalog.allImages, ...scenePhilImages(catalog)]);

/// Pour les tests : toutes les images existent-elles ?
ui.Image? debugRespImage(String path) => RespImages.of(path);
