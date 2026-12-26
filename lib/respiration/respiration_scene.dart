import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'respiration_catalog.dart';
import 'respiration_phil.dart';

/// État d'une scène à un instant : la pose de Phil' et ce qui bouge autour.
class SceneState {
  const SceneState({
    this.time = 0.0,
    this.pose = const ScenePhilPose(),
    this.storm = 0.0,
    this.duvetDy = 0.0,
    this.trampolineDy = 0.0,
    this.raysTurn = 0.0,
    this.curtainDeg = 0.0,
    this.alarmDeg = 0.0,
  });

  /// Temps écoulé (secondes), pour les vagues, gouttes et fumée.
  final double time;
  final ScenePhilPose pose;

  /// `sigh` : 1 tempête, 0 mer calme.
  final double storm;

  /// `relax` : la couette monte quand il inspire (négatif = vers le haut).
  final double duvetDy;

  /// `bellows` : la toile du trampoline descend à l'atterrissage.
  final double trampolineDy;

  /// `bellows` : tour des rayons, de 0 à 1.
  final double raysTurn;
  final double curtainDeg;
  final double alarmDeg;
}

/// Dessine une scène dans le repère 390 × 844.
///
/// [slide] : glissement pendant un changement d'exercice, en fraction de
/// la distance de chaque calque (`60 + 300 × prof` points) ; négatif vers
/// la gauche. [advance] : entrée dans la séance, de 0 à 1 (les calques
/// avancent, grossissent et disparaissent).
void paintRespScene(
  Canvas canvas,
  RespirationCatalog catalog,
  RespExercise exercise,
  SceneState state, {
  double slide = 0.0,
  double advance = 0.0,
}) {
  for (final layer in exercise.layers) {
    final dx = slide * (60.0 + 300.0 * layer.depth);
    canvas.save();
    canvas.translate(dx, 0.0);
    if (advance > 0.0) {
      // Fiche, point 3 : translateY(40 + 60 × prof), échelle 1 + 0,9 × prof.
      final s = 1.0 + 0.9 * layer.depth * advance;
      final ty = (40.0 + 60.0 * layer.depth) * advance;
      canvas.translate(195.0, 422.0 + ty);
      canvas.scale(s);
      canvas.translate(-195.0, -422.0);
    }
    _layer(canvas, catalog, exercise, layer, state);
    canvas.restore();
  }
}

void _layer(Canvas canvas, RespirationCatalog catalog, RespExercise exercise,
    RespLayer layer, SceneState state) {
  if (layer.phil) {
    paintScenePhil(canvas, catalog, exercise, state.pose);
    return;
  }
  final n = state.storm;
  switch (layer.id) {
    case 'voile_gris':
      if (n > 0.0) {
        canvas.drawRect(layer.rect!,
            Paint()..color = layer.color!.withValues(alpha: n.clamp(0, 1)));
      }
      return;
    case 'soleil' || 'arc_en_ciel':
      drawRespImage(canvas, layer.image, opacity: (1.0 - n).clamp(0.0, 1.0));
      return;
    case 'nuage':
      canvas.save();
      canvas.translate(330.0 * (1.0 - n), 0.0);
      drawRespImage(canvas, layer.image);
      _drops(canvas, catalog, state, n);
      canvas.restore();
      return;
    case 'couette':
      canvas.save();
      canvas.translate(0.0, state.duvetDy);
      drawRespImage(canvas, layer.image);
      canvas.restore();
      return;
    case 'toile':
      canvas.save();
      canvas.translate(0.0, state.trampolineDy);
      drawRespImage(canvas, layer.image);
      canvas.restore();
      return;
    case 'rideau_gauche':
      _curtain(canvas, layer.image!, state.curtainDeg, mirror: null);
      return;
    case 'rideau_droit':
      final source = exercise.layer(layer.mirrorOf ?? 'rideau_gauche');
      if (source?.image != null) {
        _curtain(canvas, source!.image!, state.curtainDeg,
            mirror: layer.mirrorAxis ?? 195.0);
      }
      return;
    case 'reveil':
      canvas.save();
      final p = layer.pivot ?? layer.image!.rect.center;
      canvas.translate(p.dx, p.dy);
      canvas.rotate(state.alarmDeg * math.pi / 180.0);
      canvas.translate(-p.dx, -p.dy);
      drawRespImage(canvas, layer.image);
      canvas.restore();
      return;
  }
  if (layer.wave != null) {
    _wave(canvas, layer.wave!, state.time, 0.22 + 0.78 * n);
    return;
  }
  if (layer.rays != null) {
    _rays(canvas, layer.rays!, state.raysTurn);
    return;
  }
  drawRespImage(canvas, layer.image);
  if (exercise.id == 'square' &&
      layer.image?.path.endsWith('reveil_tasse.webp') == true) {
    _smoke(canvas, catalog, state.time);
  }
}

/// Rideau : balancé autour de la tringle (en haut), en miroir pour le droit.
void _curtain(Canvas canvas, RespImage image, double degrees,
    {required double? mirror}) {
  canvas.save();
  if (mirror != null) {
    canvas.translate(2 * mirror, 0.0);
    canvas.scale(-1.0, 1.0);
  }
  final top = Offset(image.rect.center.dx, image.rect.top);
  canvas.translate(top.dx, top.dy);
  canvas.rotate(degrees * math.pi / 180.0);
  canvas.translate(-top.dx, -top.dy);
  drawRespImage(canvas, image);
  canvas.restore();
}

/// Vague de la fiche : motif de 130 répété, qui défile de 130 en `duree_s`.
void _wave(Canvas canvas, RespWave w, double t, double height) {
  final trough = w.trough * height;
  final shift = ((t / w.seconds) % 1.0) * 130.0 * w.direction;
  final path = Path();
  final start = -260.0 + (shift % 130.0);
  path.moveTo(start, w.y);
  for (var x = start; x < 520.0; x += 130.0) {
    path.cubicTo(x + 45, w.y, x + 62, w.y - trough, x + 88, w.y - trough);
    path.cubicTo(x + 84, w.y - 0.45 * trough, x + 104, w.y, x + 130, w.y);
  }
  final fill = Path.from(path)
    ..lineTo(520.0, 1000.0)
    ..lineTo(start, 1000.0)
    ..close();
  canvas.drawPath(fill, Paint()..color = w.fill);
  canvas.drawPath(
    path,
    Paint()
      ..color = w.stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round,
  );
}

void _rays(Canvas canvas, RespRays r, double turn) {
  final paint = Paint()..color = r.color;
  final half = r.openingDeg / 2 * math.pi / 180.0;
  for (var i = 0; i < r.count; i++) {
    final a = (i / r.count + turn) * 2 * math.pi;
    final path = Path()
      ..moveTo(r.center.dx, r.center.dy)
      ..lineTo(r.center.dx + r.length * math.cos(a - half),
          r.center.dy + r.length * math.sin(a - half))
      ..lineTo(r.center.dx + r.length * math.cos(a + half),
          r.center.dy + r.length * math.sin(a + half))
      ..close();
    canvas.drawPath(path, paint);
  }
}

/// Gouttes sous le nuage : boucle de 0,8 s, descendent de 48, opacité 0 à
/// 25 %, 1 puis 0. Elles s'arrêtent avec la tempête.
void _drops(
    Canvas canvas, RespirationCatalog catalog, SceneState state, double n) {
  if (n <= 0.02) return;
  final drop = catalog.extra('goutte');
  for (final (p, delay) in catalog.extraPositions('goutte')) {
    final u = (((state.time - delay) / 0.8) % 1.0 + 1.0) % 1.0;
    final opacity = (u < 0.25 ? u / 0.25 : 1.0 - (u - 0.25) / 0.75) * n;
    canvas.save();
    canvas.translate(p.dx, p.dy + 48.0 * u);
    drawRespImage(canvas, drop, opacity: opacity.clamp(0.0, 1.0));
    canvas.restore();
  }
}

/// Fumée de la tasse (`square`) : monte et s'efface, en boucle de 1,8 s.
void _smoke(Canvas canvas, RespirationCatalog catalog, double t) {
  final smoke = catalog.extra('fumee');
  for (final (p, delay) in catalog.extraPositions('fumee')) {
    final u = (((t - delay) / 1.8) % 1.0 + 1.0) % 1.0;
    final opacity = u < 0.3 ? u / 0.3 : 1.0 - (u - 0.3) / 0.7;
    canvas.save();
    canvas.translate(p.dx + 3.0 * math.sin(u * 2 * math.pi), p.dy - 14.0 * u);
    drawRespImage(canvas, smoke, opacity: opacity.clamp(0.0, 1.0) * 0.9);
    canvas.restore();
  }
}

/// Peintre de scène, dans un cadre 390 × 844 mis à l'échelle [scale] et
/// décalé de [origin].
class RespScenePainter extends CustomPainter {
  RespScenePainter({
    required this.catalog,
    required this.exercise,
    required this.state,
    required this.origin,
    required this.scale,
    this.slide = 0.0,
    this.advance = 0.0,
    this.opacity = 1.0,
    super.repaint,
  });

  final RespirationCatalog catalog;
  final RespExercise exercise;

  /// État de la scène, demandé à chaque image.
  final SceneState Function() state;
  final Offset origin;
  final double scale;
  final double slide;
  final double advance;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.0) return;
    final layer = opacity < 1.0;
    if (layer) {
      canvas.saveLayer(Offset.zero & size,
          Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    }
    canvas.drawRect(Offset.zero & size, Paint()..color = exercise.background);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    paintRespScene(canvas, catalog, exercise, state(),
        slide: slide, advance: advance);
    canvas.restore();
    if (layer) canvas.restore();
  }

  @override
  bool shouldRepaint(RespScenePainter old) => true;
}
