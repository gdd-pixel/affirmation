import 'dart:async';
import 'dart:math' as math;

import '/custom_code/breath_haptics.dart';
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';

/// Séance de respiration guidée, commune à la « Pratique du jour » et à
/// l'onboarding, simple et apaisante : fond rose pâle, Phil' immobile au
/// centre de deux anneaux blancs (l'anneau intérieur grandit à
/// l'inspiration, reste ouvert ou fermé pendant les rétentions, se referme à
/// l'expiration), consigne au-dessus de l'affirmation, vibrations de
/// respiration. Pas de compteur : on suit simplement l'anneau.
///
/// Commence par un décompte de 3 s si [countdown] est vrai. Avec [onClose],
/// une croix, un bouton pause et un bouton vibrations s'affichent.

enum BreathPhase {
  inhale('Inspire'),

  /// Petite inspiration en plus, poumons presque pleins (soupir
  /// physiologique).
  inhaleMore('Inspire encore'),
  holdIn('Retiens'),
  exhale('Expire'),
  holdOut('Retiens');

  const BreathPhase(this.label);

  final String label;
}

/// Un rythme de respiration : ce à quoi il sert ([title]), la technique de
/// référence ([technique]), ses phases et leur durée en secondes.
class BreathingRhythm {
  const BreathingRhythm(
      this.id, this.title, this.technique, this.about, this.steps, this.image);

  final String id;

  /// « Se calmer ».
  final String title;

  /// « Cohérence cardiaque ».
  final String technique;

  /// Une phrase sur l'exercice et son origine.
  final String about;
  final List<(BreathPhase, int)> steps;
  final String image;

  int get cycleSeconds => steps.fold(0, (sum, step) => sum + step.$2);

  /// « 4 s inspire · 7 s retiens · 8 s expire ».
  String get pattern => steps
      .map((step) => '${step.$2} s ${step.$1.label.toLowerCase()}')
      .join(' · ');

  /// « 4 - 7 - 8 ».
  String get counts => steps.map((step) => '${step.$2}').join(' - ');
}

/// Exercices reconnus, nommés par ce à quoi ils servent. Le premier sert
/// aussi à l'onboarding.
const kBreathingRhythms = [
  BreathingRhythm(
    'coherence',
    'Se calmer',
    'Cohérence cardiaque',
    '6 respirations par minute pour ralentir le cœur et retrouver '
        'son calme.',
    [(BreathPhase.inhale, 5), (BreathPhase.exhale, 5)],
    'assets/images/deco_coeur.png',
  ),
  BreathingRhythm(
    'relax',
    'S\'endormir',
    'Respiration 4-7-8',
    'La méthode du Dr Andrew Weil : l\'expiration longue détend le corps '
        'et prépare au sommeil.',
    [
      (BreathPhase.inhale, 4),
      (BreathPhase.holdIn, 7),
      (BreathPhase.exhale, 8),
    ],
    'assets/images/deco_arc_en_ciel.png',
  ),
  BreathingRhythm(
    'sigh',
    'Apaiser l\'anxiété',
    'Soupir physiologique',
    'Deux inspirations par le nez puis une longue expiration : étudié à '
        'Stanford pour faire baisser le stress rapidement.',
    [
      (BreathPhase.inhale, 2),
      (BreathPhase.inhaleMore, 1),
      (BreathPhase.exhale, 6),
    ],
    'assets/images/deco_vent.png',
  ),
  BreathingRhythm(
    'bellows',
    'S\'énergiser',
    'Respiration du soufflet',
    'Inspirée du Bhastrika, en yoga : des respirations rapides et '
        'profondes qui réveillent le corps. Arrête-toi si la tête tourne.',
    [(BreathPhase.inhale, 1), (BreathPhase.exhale, 1)],
    'assets/images/deco_etoile.png',
  ),
  BreathingRhythm(
    'square',
    'Se réveiller',
    'Respiration carrée',
    'Utilisée par les Navy SEALs pour rester calme et bien alerte.',
    [
      (BreathPhase.inhale, 4),
      (BreathPhase.holdIn, 4),
      (BreathPhase.exhale, 4),
      (BreathPhase.holdOut, 4),
    ],
    'assets/images/deco_cible.png',
  ),
];

/// Phil' qui médite : image fixe pendant l'exercice, animée ailleurs.
const kBreathingPhil = 'assets/images/Untitled_design_(58).png';
const kBreathingPhilAnimated = 'assets/images/mascotte_meditation.webp';

/// Fond de la séance (haut et bas) : rose pâle.
const kBreathingNightTop = Color(0xFFFFE7EC);
const kBreathingNightBottom = Color(0xFFFFD6DE);

/// Les vibrations restent coupées pour la suite si l'utilisateur les coupe.
bool _vibrationsOn = true;

class BreathingSession extends StatefulWidget {
  const BreathingSession({
    super.key,
    required this.rhythm,
    required this.cycles,
    required this.affirmations,
    required this.onFinished,
    this.countdown = true,
    this.onClose,
    this.padding = EdgeInsets.zero,
  });

  final BreathingRhythm rhythm;
  final int cycles;
  final List<String> affirmations;
  final VoidCallback onFinished;
  final bool countdown;

  /// Croix : la séance se met en pause, puis s'arrête si la fonction renvoie
  /// true (sinon elle reprend). Sans [onClose], ni croix ni boutons.
  final Future<bool> Function()? onClose;

  /// Marges du contenu (zones sûres de l'écran).
  final EdgeInsets padding;

  @override
  State<BreathingSession> createState() => _BreathingSessionState();
}

class _BreathingSessionState extends State<BreathingSession>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  double _elapsed = 0.0;
  bool _paused = false;
  bool _finished = false;
  int? _count;
  Timer? _countdownTimer;

  /// Phase en cours (cycle × 10 + étape), pour repérer les changements.
  int _phaseKey = -1;

  /// Incrémenté à chaque phase, pause ou arrêt : coupe les vibrations
  /// précédentes.
  int _hapticRun = 0;

  double get _total => (widget.cycles * widget.rhythm.cycleSeconds).toDouble();

  @override
  void initState() {
    super.initState();
    if (widget.countdown) {
      _count = 3;
      PhilHaptics.selectionClick();
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          return;
        }
        if (_count! <= 1) {
          timer.cancel();
          setState(() => _count = null);
          _ticker.start();
          return;
        }
        PhilHaptics.selectionClick();
        setState(() => _count = _count! - 1);
      });
    } else {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _ticker.dispose();
    _hapticRun++;
    unawaited(stopBreathingHaptics());
    super.dispose();
  }

  void _onTick(Duration now) {
    final delta = (now - _lastTick).inMicroseconds / 1e6;
    _lastTick = now;
    if (_paused || _finished) {
      return;
    }
    _elapsed += delta;
    if (_elapsed >= _total) {
      _finished = true;
      _ticker.stop();
      _hapticRun++;
      unawaited(stopBreathingHaptics());
      setState(() {});
      widget.onFinished();
      return;
    }
    final state = _stateAt(_elapsed);
    if (state.key != _phaseKey) {
      _phaseKey = state.key;
      _onPhase(state);
    }
    setState(() {});
  }

  /// Vibrations de la phase qui commence (ou reprend après une pause).
  void _onPhase(_BreathState state) {
    final run = ++_hapticRun;
    if (!_vibrationsOn) {
      return;
    }
    final remaining = Duration(
        milliseconds: ((state.duration - state.inPhase) * 1000).round());
    bool active() => mounted && run == _hapticRun && !_paused && _vibrationsOn;
    switch (state.phase) {
      case BreathPhase.inhale:
      case BreathPhase.inhaleMore:
        unawaited(playBreathingPhase('inhale', remaining, active: active));
      case BreathPhase.exhale:
        // Expiration silencieuse : on relâche.
        unawaited(stopBreathingHaptics());
      case BreathPhase.holdIn:
      case BreathPhase.holdOut:
        // Immobile : un seul petit repère au début de la rétention.
        unawaited(stopBreathingHaptics());
        PhilHaptics.selectionClick();
    }
  }

  void _setPaused(bool paused) {
    if (paused == _paused || _finished) {
      return;
    }
    setState(() => _paused = paused);
    if (paused) {
      _hapticRun++;
      unawaited(stopBreathingHaptics());
    } else if (_count == null) {
      _onPhase(_stateAt(_elapsed));
    }
  }

  void _toggleVibrations() {
    setState(() => _vibrationsOn = !_vibrationsOn);
    if (_vibrationsOn) {
      PhilHaptics.selectionClick();
      if (_count == null && !_paused) {
        _onPhase(_stateAt(_elapsed));
      }
    } else {
      _hapticRun++;
      unawaited(stopBreathingHaptics());
    }
  }

  Future<void> _close() async {
    final wasPaused = _paused;
    _setPaused(true);
    final stop = await widget.onClose!();
    if (mounted && !stop && !wasPaused) {
      _setPaused(false);
    }
  }

  _BreathState _stateAt(double elapsed) {
    final steps = widget.rhythm.steps;
    final cycleLength = widget.rhythm.cycleSeconds;
    final cycle = elapsed ~/ cycleLength;
    var t = elapsed - cycle * cycleLength;
    for (final (i, (phase, seconds)) in steps.indexed) {
      if (t < seconds || i == steps.length - 1) {
        return _BreathState(
          phase: phase,
          duration: seconds.toDouble(),
          inPhase: math.min(t, seconds.toDouble()),
          peak:
              i + 1 < steps.length && steps[i + 1].$1 == BreathPhase.inhaleMore
                  ? _kSighPeak
                  : 1.0,
          cycle: cycle,
          key: cycle * 10 + i,
        );
      }
      t -= seconds;
    }
    throw StateError('rythme vide');
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final counting = _count != null;
    final state = counting || _finished ? null : _stateAt(_elapsed);
    final affirmation = widget.affirmations.isEmpty
        ? ''
        : widget.affirmations[
            ((state?.cycle ?? 0) ~/ 2) % widget.affirmations.length];
    final hasControls = widget.onClose != null;

    // Consigne au-dessus de l'affirmation.
    final label = counting
        ? 'Installe-toi'
        : _finished
            ? ''
            : _paused
                ? 'En pause'
                : state!.phase.label;

    return Stack(
      children: [
        const Positioned.fill(child: BreathingBackground()),
        // Toute la place de l'écran : sans boutons (onboarding), la colonne
        // ne prendrait que la largeur des cercles, collée à gauche.
        Positioned.fill(
          child: Padding(
            padding: widget.padding,
            child: Column(
              children: [
                // Croix. Sans boutons (onboarding), les cercles, la consigne
                // et l'affirmation sont centrés ensemble, comme sur l'écran
                // « Touche pour commencer ».
                if (hasControls) ...[
                  SizedBox(
                    height: 48.0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: BreathingRoundButton(
                        icon: Icons.close_rounded,
                        onTap: _close,
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                ] else
                  const Spacer(),
                BreathingCircles(fill: state?.fill ?? 0.0),
                if (hasControls)
                  const Spacer()
                else
                  const SizedBox(height: 28.0),
                SizedBox(
                  height: 48.0,
                  child: AnimatedSwitcher(
                    // Court : la respiration du soufflet change chaque seconde.
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      label,
                      key: ValueKey(label),
                      style: GoogleFonts.poppins(
                        color: theme.secondary,
                        fontSize: 30.0,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10.0),
                // Affirmation qui change tous les deux cycles.
                SizedBox(
                  height: 48.0,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 1000),
                    child: counting || _finished
                        ? const SizedBox.shrink()
                        : Padding(
                            key: ValueKey(affirmation),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 24.0),
                            child: Text(
                              affirmation,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: theme.secondary.withValues(alpha: 0.65),
                                fontSize: 15.0,
                                fontWeight: FontWeight.w500,
                                fontStyle: FontStyle.italic,
                                height: 1.4,
                              ),
                            ),
                          ),
                  ),
                ),
                if (hasControls) ...[
                  const SizedBox(height: 18.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      BreathingRoundButton(
                        icon: _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 56.0,
                        onTap: counting || _finished
                            ? null
                            : () {
                                PhilHaptics.selectionClick();
                                _setPaused(!_paused);
                              },
                      ),
                      BreathingRoundButton(
                        icon: _vibrationsOn
                            ? Icons.vibration_rounded
                            : Icons.mobile_off_rounded,
                        size: 56.0,
                        onTap: _toggleVibrations,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                ] else
                  const Spacer(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Remplissage après la première inspiration du soupir physiologique.
const _kSighPeak = 0.72;

/// Où en est la respiration à un instant de la séance.
class _BreathState {
  const _BreathState({
    required this.phase,
    required this.duration,
    required this.inPhase,
    required this.peak,
    required this.cycle,
    required this.key,
  });

  final BreathPhase phase;
  final double duration;
  final double inPhase;

  /// Remplissage en fin d'inspiration (moins de 1 si une petite
  /// inspiration suit).
  final double peak;
  final int cycle;
  final int key;

  double get phaseProgress => (inPhase / duration).clamp(0.0, 1.0);

  /// Remplissage des poumons : 0 vides, 1 pleins.
  double get fill => switch (phase) {
        BreathPhase.inhale =>
          peak * Curves.easeInOutSine.transform(phaseProgress),
        BreathPhase.inhaleMore => _kSighPeak +
            (1.0 - _kSighPeak) * Curves.easeOutSine.transform(phaseProgress),
        BreathPhase.holdIn => 1.0,
        BreathPhase.exhale =>
          1.0 - Curves.easeInOutSine.transform(phaseProgress),
        BreathPhase.holdOut => 0.0,
      };
}

/// Fond rose pâle de la séance.
class BreathingBackground extends StatelessWidget {
  const BreathingBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kBreathingNightTop, kBreathingNightBottom],
        ),
      ),
    );
  }
}

/// Deux anneaux blancs et Phil' (immobile) au centre : l'anneau extérieur
/// est fixe, l'anneau intérieur suit la respiration.
class BreathingCircles extends StatelessWidget {
  const BreathingCircles({super.key, required this.fill});

  /// 0 = poumons vides, 1 = pleins.
  final double fill;

  static const _size = 310.0;

  @override
  Widget build(BuildContext context) {
    // Poumons pleins : l'anneau intérieur touche l'anneau extérieur.
    final ring = 150.0 + (_size - 4.0 - 150.0) * fill;
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Anneau extérieur, fixe.
          Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4.0),
            ),
          ),
          // Anneau qui respire, avec un voile blanc qui s'éclaircit.
          Container(
            width: ring,
            height: ring,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.18 + 0.22 * fill),
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
          Image.asset(
            kBreathingPhil,
            width: 105.0,
            height: 105.0,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

/// Bouton rond blanc avec une icône rose (croix, pause, vibrations).
class BreathingRoundButton extends StatelessWidget {
  const BreathingRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44.0,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE9A2A6).withValues(alpha: 0.45),
              offset: const Offset(0.0, 3.0),
              blurRadius: 8.0,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: FlutterFlowTheme.of(context).action,
          size: size * 0.52,
        ),
      ),
    );
  }
}

/// Écran d'attente sur le même fond : Phil' médite dans ses anneaux qui
/// respirent lentement, et « Touche pour commencer ». Même disposition que
/// la séance sans boutons (mêmes hauteurs, même [padding]) : les cercles ne
/// bougent pas quand l'exercice démarre.
class BreathingStartPrompt extends StatelessWidget {
  const BreathingStartPrompt({
    super.key,
    required this.onStart,
    this.padding = EdgeInsets.zero,
  });

  final VoidCallback onStart;

  /// Les mêmes marges que la séance qui suit.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onStart,
      child: Stack(
        children: [
          const Positioned.fill(child: BreathingBackground()),
          Positioned.fill(
            child: Padding(
              padding: padding,
              child: Column(
                children: [
                  const Spacer(),
                  const _IdleCircles(),
                  const SizedBox(height: 28.0),
                  // Mêmes hauteurs que la consigne et l'affirmation.
                  SizedBox(
                    height: 48.0,
                    child: Center(
                      child: Text(
                        'Touche pour commencer',
                        style: GoogleFonts.poppins(
                          color: theme.secondary,
                          fontSize: 22.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  SizedBox(
                    height: 48.0,
                    child: Text(
                      'Installe-toi confortablement',
                      style: GoogleFonts.poppins(
                        color: theme.secondary.withValues(alpha: 0.6),
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Anneaux qui respirent lentement, sans consigne.
class _IdleCircles extends StatefulWidget {
  const _IdleCircles();

  @override
  State<_IdleCircles> createState() => _IdleCirclesState();
}

class _IdleCirclesState extends State<_IdleCircles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _breath,
      builder: (context, _) => BreathingCircles(
        fill: 0.1 + 0.4 * Curves.easeInOutSine.transform(_breath.value),
      ),
    );
  }
}
