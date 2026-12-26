import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/home_v2_style.dart';
import 'respiration_behaviours.dart';
import 'respiration_catalog.dart';
import 'respiration_choice.dart';
import 'respiration_phil.dart';
import 'respiration_scene.dart';

/// Écran 3 : la fin (captures 12 et 13). La scène revient, apaisée. Phil'
/// rit et saute. « Bravo ! Tu te sens mieux ? », trois réponses, puis la
/// suite. La réponse n'est pas enregistrée comme un suivi d'humeur.
class RespirationEnd extends StatefulWidget {
  const RespirationEnd({
    super.key,
    required this.catalog,
    required this.exercise,
    required this.onWrite,
    required this.onAgain,
    required this.onFinish,
    this.onTap,
  });

  final RespirationCatalog catalog;
  final RespExercise exercise;

  /// « Écrire dans mon carnet » : une nouvelle page « Aujourd'hui ».
  final VoidCallback onWrite;
  final VoidCallback onAgain;
  final VoidCallback onFinish;

  /// Son et vibration d'un toucher.
  final VoidCallback? onTap;

  /// Aperçu : réponse déjà donnée (0, 1 ou 2).
  static int? debugAnswer;

  @override
  State<RespirationEnd> createState() => _RespirationEndState();
}

class _RespirationEndState extends State<RespirationEnd>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _time = ValueNotifier(0.0);
  int? _answer = RespirationEnd.debugAnswer;

  static const _answers = ['Oui, bien mieux', 'Un petit peu', 'Pas encore'];

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  void _tick(Duration d) => _time.value = d.inMicroseconds / 1e6;

  SceneState _state(bool reduce) {
    final t = _time.value;
    final base = sceneStateAt(widget.exercise, t, still: reduce, calm: true);
    final p = base.pose;
    if (_answer != null) {
      // Après la réponse : yeux fermés, sourire tranquille.
      return SceneState(
        time: base.time,
        storm: base.storm,
        duvetDy: base.duvetDy,
        trampolineDy: base.trampolineDy,
        raysTurn: base.raysTurn,
        curtainDeg: base.curtainDeg,
        alarmDeg: base.alarmDeg,
        pose: ScenePhilPose(
          dx: p.dx,
          dy: p.dy,
          rotation: p.rotation,
          headRotation: p.headRotation,
          arm: p.arm,
          eyes: SceneEyes.clos,
          mouth: SceneMouth.sourire,
        ),
      );
    }
    // Avant la réponse : il rit, et saute deux fois (26, 10 pour `relax`).
    final height = widget.exercise.id == 'relax' ? 10.0 : 26.0;
    final hop = reduce || t > 1.2
        ? 0.0
        : height * math.sin(math.pi * ((t % 0.6) / 0.6)).abs();
    return SceneState(
      time: base.time,
      storm: base.storm,
      duvetDy: base.duvetDy,
      trampolineDy: base.trampolineDy,
      raysTurn: base.raysTurn,
      curtainDeg: base.curtainDeg,
      alarmDeg: base.alarmDeg,
      pose: ScenePhilPose(
        dx: p.dx,
        dy: p.dy - hop,
        rotation: p.rotation,
        headRotation: p.headRotation,
        arm: math.max(p.arm, 30.0),
        eyes: SceneEyes.rire,
        mouth: SceneMouth.rire,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = RespFrame.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final c = widget.exercise.colors;
    final answered = _answer != null;
    final bubble = !answered
        ? 'Bravo ! Tu te sens mieux ?'
        : _answer == 2
            ? 'C’est normal. On peut recommencer, ou juste souffler.'
            : 'Garde cette sensation avec toi aujourd’hui.';

    Widget button(String label, VoidCallback onTap, {bool main = false}) =>
        Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () {
              widget.onTap?.call();
              onTap();
            },
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: main ? const Color(0xFFFFD25A) : Colors.white,
                borderRadius: BorderRadius.circular(27),
                boxShadow: [
                  BoxShadow(
                    color: main
                        ? const Color(0xFFE0A93A)
                        : Colors.black.withValues(alpha: 0.18),
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(label,
                  maxLines: 1,
                  style: homeV2Text(17.0, FontWeight.w700,
                      main ? const Color(0xFF3B2A12) : c.buttonText)),
            ),
          ),
        );

    final buttons = answered
        ? [
            button('Écrire dans mon carnet', widget.onWrite),
            button('Encore une fois', widget.onAgain),
            button('Terminer', widget.onFinish, main: true),
          ]
        : [
            for (final (i, a) in _answers.indexed)
              button(a, () => setState(() => _answer = i)),
          ];

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: RespScenePainter(
                catalog: widget.catalog,
                exercise: widget.exercise,
                state: () => _state(reduce),
                origin: f.origin,
                scale: f.k,
                repaint: _time,
              ),
            ),
          ),
        ),
        Positioned(
          left: f.left,
          top: f.top,
          width: kRespirationScreen.width,
          height: kRespirationScreen.height,
          child: Transform.scale(
            scale: f.k,
            alignment: Alignment.topLeft,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned(right: 16, top: 24, child: HomeCoinPill()),
                  Positioned(
                    left: 40,
                    top: 78,
                    width: 310,
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: reduce ? 0 : 250),
                      child: Container(
                        key: ValueKey(bubble),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 54, vertical: 13),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Text(bubble,
                            textAlign: TextAlign.center,
                            style: homeV2Text(
                                16.0, FontWeight.w500, const Color(0xFF2B2440),
                                lineHeight: 22.0)),
                      ),
                    ),
                  ),
                  for (final (i, b) in buttons.indexed)
                    Positioned(
                      left: 24,
                      top: 588.0 + 68.0 * i,
                      width: 342,
                      child: b,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
