import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '/components/accueil_v2/home_v2_style.dart';
import '/components/breathing_session.dart';
import 'respiration_behaviours.dart';
import 'respiration_catalog.dart';
import 'respiration_phil.dart';
import 'respiration_scene.dart';

/// Cadre des captures (390 × 844, barre de navigation comprise) posé sous
/// la barre d'état et réduit pour tenir sur l'écran.
class RespFrame {
  const RespFrame(this.left, this.top, this.k);

  final double left;
  final double top;
  final double k;

  static RespFrame of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.viewPaddingOf(context);
    final avail = size.height - pad.top - pad.bottom;
    final k = math.min(size.width / kRespirationScreen.width,
        avail / kRespirationScreen.height);
    return RespFrame(
        (size.width - kRespirationScreen.width * k) / 2, pad.top, k);
  }

  Offset get origin => Offset(left, top);
}

/// Courbe du changement d'exercice : (.35, .05, .2, 1).
const kRespSwapCurve = Cubic(0.35, 0.05, 0.2, 1.0);

/// Le rythme de l'app qui correspond à un exercice du fichier.
BreathingRhythm rhythmOf(String id) => kBreathingRhythms
    .firstWhere((r) => r.id == id, orElse: () => kBreathingRhythms.first);

/// « Cohérence cardiaque, 5-5 » ; « Respiration 4-7-8 » quand le nom
/// porte déjà les chiffres.
String techniqueLabel(BreathingRhythm rhythm) {
  final counts = rhythm.counts.replaceAll(' ', '');
  return rhythm.technique.contains(counts)
      ? rhythm.technique
      : '${rhythm.technique}, $counts';
}

/// Écran 1 : choisir (captures 01 à 07). Phil' en situation dans le décor
/// de l'exercice, « Commencer », la durée, les cinq vignettes en boucle.
class RespirationChoice extends StatefulWidget {
  const RespirationChoice({
    super.key,
    required this.catalog,
    required this.exercise,
    required this.minutes,
    required this.onExercise,
    required this.onMinutes,
    required this.onStart,
    required this.navBar,
    this.onTap,
  });

  final RespirationCatalog catalog;
  final String exercise;
  final int minutes;
  final ValueChanged<String> onExercise;
  final VoidCallback onMinutes;
  final VoidCallback onStart;

  /// Barre de navigation de l'app (fond sombre transparent sur la scène).
  final Widget navBar;

  /// Son et vibration d'un toucher.
  final VoidCallback? onTap;

  /// Aperçu : glissement figé (fraction de la largeur).
  static double? debugDrag;

  @override
  State<RespirationChoice> createState() => _RespirationChoiceState();
}

class _RespirationChoiceState extends State<RespirationChoice>
    with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _time = ValueNotifier(0.0);

  /// Changement d'exercice : 750 ms pour les calques.
  late final _swap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 750))
    ..addListener(() => setState(() {}));
  String? _from;
  int _dir = 1;

  /// Glissement du doigt, en fraction de la largeur (négatif : suivant).
  double _drag = 0.0;

  List<RespExercise> get _all => widget.catalog.ordered;
  int get _index =>
      math.max(0, _all.indexWhere((e) => e.id == widget.exercise));

  @override
  void initState() {
    super.initState();
    _drag = RespirationChoice.debugDrag ?? 0.0;
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _swap.dispose();
    _time.dispose();
    super.dispose();
  }

  void _tick(Duration d) => _time.value = d.inMicroseconds / 1e6;

  RespExercise _at(int i) =>
      _all[(i % _all.length + _all.length) % _all.length];

  void _go(int step) {
    if (step == 0) return;
    widget.onTap?.call();
    final from = widget.exercise;
    widget.onExercise(_at(_index + step).id);
    setState(() {
      _from = from;
      _dir = step.sign;
      _drag = 0.0;
    });
    _swap.forward(from: 0.0);
  }

  void _dragUpdate(DragUpdateDetails d, double width) {
    setState(() => _drag = (_drag + d.delta.dx / width).clamp(-1.0, 1.0));
  }

  void _dragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0.0;
    if (_drag.abs() > 0.25 || v.abs() > 500) {
      final step = (_drag != 0 ? -_drag.sign : -v.sign).toInt();
      final from = widget.exercise;
      final start = _drag.abs();
      widget.onTap?.call();
      widget.onExercise(_at(_index + step).id);
      setState(() {
        _from = from;
        _dir = step;
        _drag = 0.0;
      });
      _swap.forward(from: start);
    } else {
      setState(() => _drag = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = RespFrame.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final current = _at(_index);
    final swapping = _swap.isAnimating && _from != null;
    final dragging = _drag != 0.0;

    // Avancement du changement (0 → 1) et sens.
    double p = 1.0;
    int dir = _dir;
    RespExercise? from;
    RespExercise to = current;
    if (dragging) {
      p = _drag.abs();
      dir = _drag < 0 ? 1 : -1;
      from = current;
      to = _at(_index + dir);
    } else if (swapping) {
      p = kRespSwapCurve.transform(_swap.value);
      from = widget.catalog.exercises[_from];
    }
    final fade = dragging
        ? _drag.abs()
        : swapping
            ? (_swap.value * 750 / 450).clamp(0.0, 1.0)
            : 1.0;

    Widget scene(RespExercise e, double slide, double opacity) =>
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: RespScenePainter(
                catalog: widget.catalog,
                exercise: e,
                state: () => sceneStateAt(e, _time.value, still: reduce),
                origin: f.origin,
                scale: f.k,
                slide: reduce ? 0.0 : slide,
                opacity: opacity,
                repaint: _time,
              ),
            ),
          ),
        );

    final shown = dragging ? current : to;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) => _dragUpdate(d, width),
      onHorizontalDragEnd: _dragEnd,
      child: Stack(
        children: [
          if (from == null)
            scene(current, 0.0, 1.0)
          else ...[
            // Le nouvel exercice arrive par-dessous, l'ancien s'efface.
            scene(to, dir * (1.0 - p), 1.0),
            scene(from, -dir * p, 1.0 - fade),
          ],
          Positioned(
            left: f.left,
            top: f.top,
            width: kRespirationScreen.width,
            height: kRespirationScreen.height,
            child: Transform.scale(
              scale: f.k,
              alignment: Alignment.topLeft,
              child: _ChoiceOverlay(
                catalog: widget.catalog,
                exercise: shown,
                index: _index,
                all: _all,
                carousel: dragging
                    ? _drag
                    : swapping
                        ? dir * (1.0 - p)
                        : 0.0,
                minutes: widget.minutes,
                onStart: widget.onStart,
                onMinutes: widget.onMinutes,
                onPick: _go,
              ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: widget.navBar),
        ],
      ),
    );
  }
}

/// Textes, boutons et vignettes, dans le repère 390 × 844.
class _ChoiceOverlay extends StatelessWidget {
  const _ChoiceOverlay({
    required this.catalog,
    required this.exercise,
    required this.index,
    required this.all,
    required this.carousel,
    required this.minutes,
    required this.onStart,
    required this.onMinutes,
    required this.onPick,
  });

  final RespirationCatalog catalog;
  final RespExercise exercise;
  final int index;
  final List<RespExercise> all;

  /// Décalage des vignettes pendant un changement, en nombre de places.
  final double carousel;
  final int minutes;
  final VoidCallback onStart;
  final VoidCallback onMinutes;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final c = exercise.colors;
    final rhythm = rhythmOf(exercise.id);
    final shadow = BoxShadow(
        color: Colors.black.withValues(alpha: 0.18),
        offset: const Offset(0, 4));
    Widget button(String label, VoidCallback onTap, String semantics) =>
        Semantics(
          button: true,
          label: semantics,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(29.0),
                boxShadow: [shadow],
              ),
              alignment: Alignment.center,
              child: Text(label,
                  style: homeV2Text(18.0, FontWeight.w700, c.buttonText)),
            ),
          ),
        );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 16,
            right: 16,
            top: 22,
            child: Text(exercise.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: homeV2Text(28.0, FontWeight.w700, c.title)),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 64,
            child: Text(exercise.phrase,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: homeV2Text(15.5, FontWeight.w500, c.title)),
          ),
          Positioned(
            left: 24,
            top: 562,
            width: 248,
            height: 58,
            child: button('Commencer', onStart, 'Commencer ${exercise.title}'),
          ),
          Positioned(
            left: 282,
            top: 562,
            width: 84,
            height: 58,
            child: button('$minutes min', onMinutes,
                'Durée : $minutes minute${minutes > 1 ? 's' : ''}. Toucher pour changer'),
          ),
          for (final offset in const [-3, 3, -2, 2, -1, 1, 0]) _thumb(offset),
          Positioned(
            left: 16,
            right: 16,
            top: 732,
            child: Text(techniqueLabel(rhythm),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: homeV2Text(14.0, FontWeight.w600, Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Place d'une vignette à [slot] places du centre (fiche, point 2).
  static (double, double, double, double) _slot(double slot) {
    final a = slot.abs();
    double lerp(List<double> v) {
      if (a >= 2) return v[2];
      final i = a.floor();
      return v[i] + (v[i + 1] - v[i]) * (a - i);
    }

    final x = slot.sign * lerp(const [0, 82, 146]);
    final scale = lerp(const [1, 0.72, 0.6]);
    final dy = lerp(const [0, 6, 6]);
    final opacity = lerp(const [1, 0.95, 0.75]);
    return (x, scale, dy, opacity);
  }

  Widget _thumb(int offset) {
    final e = all[((index + offset) % all.length + all.length) % all.length];
    final slot = offset + carousel;
    final (x, scale, dy, opacity) = _slot(slot.clamp(-2.4, 2.4));
    final border = (1.0 - slot.abs()).clamp(0.0, 1.0);
    return Positioned(
      left: 195 + x - 41,
      top: 681 + dy - 41,
      width: 82,
      height: 82,
      child: Opacity(
        opacity: slot.abs() > 2.2 ? 0.0 : opacity,
        child: Transform.scale(
          scale: scale,
          child: Semantics(
            button: true,
            selected: offset == 0,
            label: e.title,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onPick(offset),
              child: Container(
                decoration: BoxDecoration(
                  color: e.thumbBackground,
                  borderRadius: BorderRadius.circular(28),
                  border: border > 0
                      ? Border.all(
                          color: Colors.white.withValues(alpha: border),
                          width: 4,
                          strokeAlign: BorderSide.strokeAlignOutside)
                      : null,
                  boxShadow: offset == 0
                      ? [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              offset: const Offset(0, 4))
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: CustomPaint(painter: _ThumbPainter(e.thumb)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tête de la vignette, cadrée dans le repère de Phil' : un carré de 900
/// unités centré sur la tête, son menton près du bas.
class _ThumbPainter extends CustomPainter {
  const _ThumbPainter(this.image);

  final RespImage image;

  static const side = 900.0;

  @override
  void paint(Canvas canvas, Size size) {
    final r = image.rect;
    final left = r.center.dx - side / 2;
    final top = r.bottom + 20.0 - side;
    canvas.scale(size.width / side);
    canvas.translate(-left, -top);
    drawRespImage(canvas, image);
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.image != image;
}
