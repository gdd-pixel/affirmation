import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '/components/accueil_v2/home_v2_style.dart';
import '/components/breathing_session.dart';
import 'respiration_behaviours.dart';
import 'respiration_catalog.dart';
import 'respiration_choice.dart';
import 'respiration_phil.dart';
import 'respiration_scene.dart';

/// Remplissage en fin d'inspiration quand « Inspire encore » suit.
const kSighPeak = 0.72;

/// Un instant de la séance : phase, avancement, remplissage des poumons.
class BreathMoment {
  const BreathMoment({
    required this.phase,
    required this.duration,
    required this.inPhase,
    required this.peak,
    required this.cycle,
    required this.step,
  });

  final BreathPhase phase;
  final double duration;
  final double inPhase;
  final double peak;
  final int cycle;
  final int step;

  /// Repère unique de la phase (pour savoir quand elle change).
  int get key => cycle * 10 + step;

  double get progress => (inPhase / duration).clamp(0.0, 1.0);

  /// Secondes restantes, arrondies au-dessus.
  int get secondsLeft => math.max(1, (duration - inPhase).ceil());

  /// Remplissage : 0 vides, 1 pleins (`_BreathState.fill`, même calcul).
  double get fill => switch (phase) {
        BreathPhase.inhale => peak * Curves.easeInOutSine.transform(progress),
        BreathPhase.inhaleMore => kSighPeak +
            (1.0 - kSighPeak) * Curves.easeOutSine.transform(progress),
        BreathPhase.holdIn => 1.0,
        BreathPhase.exhale => 1.0 - Curves.easeInOutSine.transform(progress),
        BreathPhase.holdOut => 0.0,
      };

  /// Le mot affiché : Inspire, Inspire encore, Retiens, Expire, Pause.
  String get word => phase == BreathPhase.holdOut ? 'Pause' : phase.label;

  static BreathMoment at(BreathingRhythm rhythm, double elapsed) {
    final steps = rhythm.steps;
    final length = rhythm.cycleSeconds;
    final cycle = elapsed ~/ length;
    var t = elapsed - cycle * length;
    for (final (i, (phase, seconds)) in steps.indexed) {
      if (t < seconds || i == steps.length - 1) {
        return BreathMoment(
          phase: phase,
          duration: seconds.toDouble(),
          inPhase: math.min(t, seconds.toDouble()),
          peak:
              i + 1 < steps.length && steps[i + 1].$1 == BreathPhase.inhaleMore
                  ? kSighPeak
                  : 1.0,
          cycle: cycle,
          step: i,
        );
      }
      t -= seconds;
    }
    throw StateError('rythme vide');
  }
}

/// Ce que la séance demande au téléphone (vibrations, sons) : branché par
/// l'écran, pour que tout se règle au même endroit.
abstract class BreathFeedback {
  /// Début d'une phase, ou reprise au milieu d'une phase.
  void phase(BreathMoment moment, RespExercise exercise);

  /// 3, 2, 1.
  void count(int n);

  /// Pause, arrière-plan, croix : tout s'arrête tout de suite.
  void stop();

  bool get sounds;
  set sounds(bool on);
  bool get vibrations;
  set vibrations(bool on);
}

enum _Stage { entry, count, run, done }

/// Écran 2 : la séance (captures 08 à 20). La tête de Phil', le cercle et
/// le mot : rien d'autre.
class RespirationSession extends StatefulWidget {
  const RespirationSession({
    super.key,
    required this.catalog,
    required this.exercise,
    required this.cycles,
    required this.onFinished,
    required this.onStop,
    required this.feedback,
  });

  final RespirationCatalog catalog;
  final RespExercise exercise;
  final int cycles;
  final VoidCallback onFinished;

  /// La croix : arrête tout de suite et revient au choix.
  final VoidCallback onStop;
  final BreathFeedback feedback;

  /// Aperçu : séance figée à cet instant (secondes de respiration).
  static double? debugElapsed;

  /// Aperçu : décompte figé sur ce chiffre.
  static int? debugCount;

  /// Aperçu : pause ouverte.
  static bool debugPaused = false;

  @override
  State<RespirationSession> createState() => _RespirationSessionState();
}

class _RespirationSessionState extends State<RespirationSession>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  /// Temps depuis l'arrivée sur l'écran (entrée, décompte).
  double _clock = 0.0;

  /// Temps de respiration écoulé.
  double _elapsed = 0.0;
  _Stage _stage = _Stage.entry;
  int _count = 3;
  bool _paused = false;
  int _phaseKey = -1;

  RespExercise get _ex => widget.exercise;
  BreathingRhythm get _rhythm => rhythmOf(_ex.id);
  double get _total => (widget.cycles * _rhythm.cycleSeconds).toDouble();

  /// Entrée : 450 ms pour les calques, 700 ms pour la tête.
  static const _entry = 0.7;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(WakelockPlus.enable().catchError((_) {}));
    final debug = RespirationSession.debugElapsed;
    if (debug != null) {
      _stage = _Stage.run;
      _elapsed = debug;
      _clock = 10.0;
      _paused = RespirationSession.debugPaused;
    } else if (RespirationSession.debugCount != null) {
      _stage = _Stage.count;
      _count = RespirationSession.debugCount!;
      _clock = 10.0;
    }
    _ticker.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    widget.feedback.stop();
    unawaited(WakelockPlus.disable().catchError((_) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Appel ou arrière-plan : tout s'arrête, la pause s'ouvre.
    if (state != AppLifecycleState.resumed) _setPaused(true);
  }

  void _tick(Duration now) {
    final dt = math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    final frozen = RespirationSession.debugElapsed != null ||
        RespirationSession.debugCount != null;
    if (_paused || _stage == _Stage.done || frozen) {
      if (frozen) setState(() {});
      return;
    }
    _clock += dt;
    switch (_stage) {
      case _Stage.entry:
        if (_clock >= _entry) {
          _stage = _Stage.count;
          _count = 3;
          widget.feedback.count(3);
          _clock = 0.0;
        }
      case _Stage.count:
        final n = 3 - _clock.floor();
        if (n <= 0) {
          _stage = _Stage.run;
        } else if (n != _count) {
          _count = n;
          widget.feedback.count(n);
        }
      case _Stage.run:
        _elapsed += dt;
        if (_elapsed >= _total) {
          _stage = _Stage.done;
          widget.feedback.stop();
          setState(() {});
          widget.onFinished();
          return;
        }
        final m = BreathMoment.at(_rhythm, _elapsed);
        if (m.key != _phaseKey) {
          _phaseKey = m.key;
          widget.feedback.phase(m, _ex);
        }
      case _Stage.done:
        break;
    }
    setState(() {});
  }

  void _setPaused(bool paused) {
    if (paused == _paused || _stage == _Stage.done) return;
    setState(() => _paused = paused);
    if (paused) {
      widget.feedback.stop();
    } else if (_stage == _Stage.run) {
      // Reprise au bon endroit de la phase.
      widget.feedback.phase(BreathMoment.at(_rhythm, _elapsed), _ex);
    }
  }

  void _stop() {
    widget.feedback.stop();
    widget.onStop();
  }

  @override
  Widget build(BuildContext context) {
    final f = RespFrame.of(context);
    final c = _ex.colors;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final running = _stage == _Stage.run || _stage == _Stage.done;
    final moment = running ? BreathMoment.at(_rhythm, _elapsed) : null;
    final entry = _stage == _Stage.entry ? (_clock / _entry) : 1.0;
    final remaining = math.max(
        1, widget.cycles - (moment?.cycle ?? 0)); // respirations restantes
    final warning = _ex.id == 'bellows';
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: c.sessionBackground)),
        Positioned.fill(
          child: CustomPaint(
            painter: _SessionPainter(
              catalog: widget.catalog,
              exercise: _ex,
              moment: moment,
              time: _clock + _elapsed,
              entry: entry,
              progress: _total == 0 ? 0 : _elapsed / _total,
              ring: running ? 1.0 : 0.0,
              reduce: reduce,
              frame: f,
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
                  if (running) ...[
                    Positioned(
                      left: 16,
                      top: 22,
                      child: _RoundButton(
                        icon: Icons.close_rounded,
                        color: c.buttonText,
                        label: 'Arrêter la séance',
                        onTap: _stop,
                      ),
                    ),
                    Positioned(
                      left: 330,
                      top: 22,
                      child: _RoundButton(
                        icon: Icons.pause_rounded,
                        color: c.buttonText,
                        label: _paused ? 'Reprendre' : 'Pause',
                        onTap: () => _setPaused(!_paused),
                      ),
                    ),
                  ],
                  if (running && !_paused)
                    Positioned(
                      left: 70,
                      right: 70,
                      top: 32,
                      child: Text(
                        'Encore $remaining respiration${remaining > 1 ? 's' : ''}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: homeV2Text(16.0, FontWeight.w600, c.sessionText),
                      ),
                    ),
                  if (_stage == _Stage.count) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 96,
                      child: Text('$_count',
                          textAlign: TextAlign.center,
                          style:
                              homeV2Text(60.0, FontWeight.w700, c.sessionText)),
                    ),
                    Positioned(
                      left: 30,
                      right: 30,
                      top: warning ? 583 : 586,
                      child: Text(
                        warning
                            ? 'Respire vite et fort.\nArrête-toi si la tête tourne.'
                            : 'Installe-toi, et suis-moi…',
                        textAlign: TextAlign.center,
                        style: homeV2Text(18.0, FontWeight.w500, c.sessionText,
                            lineHeight: 24.0),
                      ),
                    ),
                  ],
                  if (moment != null && !_paused) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 566,
                      child: Text(moment.word,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style:
                              homeV2Text(38.0, FontWeight.w700, c.sessionText)),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 614,
                      child: Text('${moment.secondsLeft} s',
                          textAlign: TextAlign.center,
                          style:
                              homeV2Text(20.0, FontWeight.w600, c.sessionText)),
                    ),
                  ],
                  if (_paused)
                    Positioned(
                      left: 24,
                      top: kRespirationScreen.height - 28 - 226,
                      width: 342,
                      height: 226,
                      child: _PauseCard(
                        feedback: widget.feedback,
                        onResume: () => _setPaused(false),
                        onChanged: () => setState(() {}),
                      ),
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

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: Icon(icon, size: 24, color: color),
          ),
        ),
      );
}

/// Carte « On fait une pause » (capture 20).
class _PauseCard extends StatelessWidget {
  const _PauseCard({
    required this.feedback,
    required this.onResume,
    required this.onChanged,
  });

  final BreathFeedback feedback;
  final VoidCallback onResume;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2B2440);
    Widget toggle(String label, IconData icon, bool on, VoidCallback tap) =>
        Expanded(
          child: Semantics(
            toggled: on,
            label: label,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: tap,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: on ? const Color(0xFFEDEBF3) : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                      color: const Color(0xFFE2DFEA), width: on ? 0 : 2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon,
                        size: 20, color: on ? ink : ink.withValues(alpha: .35)),
                    const SizedBox(width: 6),
                    Text(label,
                        style: homeV2Text(15.0, FontWeight.w600,
                            on ? ink : ink.withValues(alpha: .35))),
                  ],
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
      ),
      child: Column(
        children: [
          Text('On fait une pause',
              style: homeV2Text(19.0, FontWeight.w700, ink)),
          const SizedBox(height: 18),
          Row(
            children: [
              toggle(
                  'Sons',
                  feedback.sounds
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  feedback.sounds, () {
                feedback.sounds = !feedback.sounds;
                onChanged();
              }),
              const SizedBox(width: 10),
              toggle('Vibrations', Icons.vibration_rounded, feedback.vibrations,
                  () {
                feedback.vibrations = !feedback.vibrations;
                onChanged();
              }),
            ],
          ),
          const Spacer(),
          Semantics(
            button: true,
            label: 'Reprendre',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onResume,
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD43B),
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFE0A800), offset: Offset(0, 4)),
                  ],
                ),
                alignment: Alignment.center,
                child: Text('Reprendre',
                    style: homeV2Text(18.0, FontWeight.w700, ink)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fond, scène qui s'en va, sol, disque, cercle, tête et bouffées.
class _SessionPainter extends CustomPainter {
  _SessionPainter({
    required this.catalog,
    required this.exercise,
    required this.moment,
    required this.time,
    required this.entry,
    required this.progress,
    required this.ring,
    required this.reduce,
    required this.frame,
  });

  final RespirationCatalog catalog;
  final RespExercise exercise;
  final BreathMoment? moment;
  final double time;

  /// Entrée de 0 à 1 (700 ms).
  final double entry;

  /// Avancement de la séance (soleil du réveil).
  final double progress;
  final double ring;
  final bool reduce;
  final RespFrame frame;

  static const center = Offset(195.0, 372.0);

  @override
  void paint(Canvas canvas, Size size) {
    final c = exercise.colors;
    canvas.save();
    canvas.translate(frame.left, frame.top);
    canvas.scale(frame.k);

    // Soleil du réveil, derrière le sol : de +140 à +20.
    if (exercise.id == 'square') {
      final (sc, r, color) = catalog.wakeSun;
      canvas.drawCircle(
          sc.translate(0, 140.0 - 120.0 * progress), r, Paint()..color = color);
    }
    // Sol, et sous lui la couleur du sol jusqu'en bas de l'écran.
    final ground = exercise.sessionGround;
    canvas.drawRect(Rect.fromLTRB(-200, ground.rect.bottom - 2, 600, 2000),
        Paint()..color = c.sessionGround);
    drawRespImage(canvas, ground);

    // Entrée : les calques avancent et disparaissent en 450 ms.
    final layers = (entry * 0.7 / 0.45).clamp(0.0, 1.0);
    if (layers < 1.0 && !reduce) {
      canvas.saveLayer(
          null, Paint()..color = Color.fromRGBO(0, 0, 0, 1.0 - layers));
      canvas.save();
      canvas.translate(-frame.left / frame.k, -frame.top / frame.k);
      canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width / frame.k, size.height / frame.k),
          Paint()..color = exercise.background);
      canvas.restore();
      paintRespScene(
          canvas, catalog, exercise, sceneStateAt(exercise, 0.0, still: true),
          advance: Curves.easeIn.transform(layers));
      canvas.restore();
    }

    final fill = moment?.fill ?? 0.0;
    // Disque et cercle.
    if (ring > 0) {
      canvas.drawCircle(center, 146.0,
          Paint()..color = Colors.white.withValues(alpha: 0.22 + 0.20 * fill));
      final track = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16.0;
      canvas.drawCircle(center, 158.0, track);
      if (fill > 0.001) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: 158.0),
          -math.pi / 2,
          2 * math.pi * fill,
          false,
          Paint()
            ..color = c.ring
            ..style = PaintingStyle.stroke
            ..strokeWidth = 16.0
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // La tête : grandit de 0,5 à 1 pendant l'entrée, ne dépasse jamais du
    // cercle.
    final grow = 0.5 + 0.5 * Curves.easeOutBack.transform(entry.clamp(0, 1));
    canvas.save();
    canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: 150.0)));
    paintBreathHead(canvas, catalog, exercise, moment, time,
        grow: reduce ? 1.0 : grow);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SessionPainter old) => true;
}

/// Visage de la tête selon la phase (fiche, point 3, « La tête »).
({String eyes, String mouth, double cheeks, double rotation}) headFace(
    BreathMoment? m, double time) {
  if (m == null) {
    return (
      eyes: 'yeux_ouverts',
      mouth: 'bouche_sourire',
      cheeks: 0,
      rotation: 0
    );
  }
  final p = m.progress;
  final fill = m.fill;
  switch (m.phase) {
    case BreathPhase.inhale:
    case BreathPhase.inhaleMore:
      return (
        eyes: m.phase == BreathPhase.inhale && p < 0.75
            ? 'yeux_grands'
            : 'yeux_clos',
        mouth: 'bouche_nez',
        cheeks: 0.9 * fill,
        rotation: -2.5 * fill,
      );
    case BreathPhase.holdIn:
      return (
        eyes: 'yeux_serres',
        mouth: 'bouche_retient',
        cheeks: 1.0,
        rotation: 0.6 * math.sin(time * 2 * math.pi * 6),
      );
    case BreathPhase.exhale:
      return (
        eyes: p < 0.1 ? 'yeux_serres' : 'yeux_baisses',
        mouth: p >= 0.94 ? 'bouche_sourire' : 'bouche_souffle',
        cheeks: 1.0 - (p / 0.6).clamp(0.0, 1.0),
        rotation: 0,
      );
    case BreathPhase.holdOut:
      return (
        eyes: 'yeux_clos',
        mouth: 'bouche_sourire',
        cheeks: 0,
        rotation: 0
      );
  }
}

/// La grosse tête : repère 1199 × 1312, 0,34 point par unité, le point
/// (600, 400) sur (195, 372).
void paintBreathHead(Canvas canvas, RespirationCatalog catalog,
    RespExercise exercise, BreathMoment? m, double time,
    {double grow = 1.0}) {
  final fill = m?.fill ?? 0.0;
  final relax = exercise.id == 'relax';
  final scale = (0.60 + 0.24 * fill) * (relax ? 0.92 : 1.0) * grow;
  final lift = 6.0 - 4.0 * fill + (relax ? 12.0 : 0.0);
  final face = headFace(m, time);
  final h = catalog.head;

  canvas.save();
  canvas.translate(195.0, 372.0 + lift);
  canvas.scale(0.34 * scale);
  canvas.rotate(face.rotation * math.pi / 180.0);
  canvas.translate(-600.0, -400.0);
  drawRespImage(canvas, h['ear_left']);
  drawRespImage(canvas, h['ear_right']);
  drawRespImage(canvas, h['tete']);
  drawRespImage(canvas, h[face.eyes]);
  drawRespImage(canvas, h[face.mouth]);
  if (face.cheeks > 0) {
    final s = 0.72 + 0.5 * face.cheeks;
    for (final k in ['joue_gauche', 'joue_droite']) {
      final img = h[k];
      if (img == null) continue;
      final cc = img.rect.center;
      canvas.save();
      canvas.translate(cc.dx, cc.dy);
      canvas.scale(s);
      canvas.translate(-cc.dx, -cc.dy);
      drawRespImage(canvas, img);
      canvas.restore();
    }
  }
  final acc = exercise.accessory;
  if (acc != null) drawRespImage(canvas, h[acc]);
  canvas.restore();

  // Expiration : trois bouffées blanches partent de la bouche vers le bas
  // (92 points), grandissent de 0,35 à 1,45 et s'effacent, toutes les 1,5 s.
  if (m != null && m.phase == BreathPhase.exhale) {
    final mouth = Offset(195.0, 372.0 + lift + (500.0 - 400.0) * 0.34 * scale);
    final elapsed = m.inPhase;
    for (var i = 0; i < 3; i++) {
      final u = ((elapsed - i * 0.25) % 1.5) / 1.5;
      if (elapsed - i * 0.25 < 0) continue;
      final s = 0.35 + 1.1 * u;
      final o = (1.0 - u).clamp(0.0, 1.0) * 0.9;
      canvas.drawCircle(
        mouth.translate((i - 1) * 9.0 * s, 92.0 * u),
        11.0 * s,
        Paint()..color = Colors.white.withValues(alpha: o),
      );
    }
  }
}
