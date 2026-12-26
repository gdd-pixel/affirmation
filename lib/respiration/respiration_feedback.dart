import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '/carnet/carnet_sounds.dart';
import '/components/breathing_session.dart';
import '/custom_code/phil_haptics.dart';
import 'respiration_catalog.dart';
import 'respiration_haptics.dart';
import 'respiration_session.dart';

/// Sons de la respiration (fiche, point 6). Livrés : le léger bruit d'air
/// (`air_inspire`, `air_expire`, 4,6 s), étiré ou coupé à la durée de la
/// phase, fondu de 200 ms, volume bas.
///
/// Pas encore livrés (voir le journal, « Pour Studio ») : `toucher`,
/// `onglet`, `decompte`, `respire_inspire`, `respire_retiens`,
/// `respire_expire`, `respire_fin`, `piece_1` à `piece_4`, `pieces_fin`.
abstract final class RespSoundTuning {
  /// Volume du bruit d'air (0 à 1).
  static const airVolume = 0.35;
  static const fadeMs = 200;

  /// Durée des fichiers d'air.
  static const airSeconds = 4.6;

  /// Étirement possible : vitesse de lecture de 0,5 à 2.
  static const minSpeed = 0.5;
  static const maxSpeed = 2.0;
}

/// Vibrations et sons de la séance. Les réglages Sons et Vibrations sont
/// retenus tant que l'app est ouverte.
class RespFeedback implements BreathFeedback {
  static bool _sounds = true;
  static bool _vibrations = true;

  static final _air = <String, AudioPlayer>{};
  static Future<void>? _ready;

  int _run = 0;

  @override
  bool get sounds => _sounds;
  @override
  set sounds(bool on) {
    _sounds = on;
    if (!on) unawaited(_stopAir());
  }

  @override
  bool get vibrations => _vibrations;
  @override
  set vibrations(bool on) {
    _vibrations = on;
    if (!on) unawaited(BreathHaptics.stop());
  }

  static Future<void> _prepare() => _ready ??= () async {
        if (!CarnetSounds.enabled) return;
        try {
          // Même réglage que les bruitages : mode silencieux respecté,
          // musique de l'utilisateur jamais coupée.
          await CarnetSounds.prepare();
          for (final name in ['air_inspire', 'air_expire']) {
            final p = AudioPlayer(handleAudioSessionActivation: false);
            await p.setAsset('assets/audios/phil/$name.wav');
            _air[name] = p;
          }
        } catch (_) {}
      }();

  /// À appeler en arrivant sur l'écran : les sons partent sans délai.
  static void prepare() => unawaited(_prepare());

  @override
  void count(int n) {
    if (_vibrations) PhilHaptics.selectionClick();
  }

  @override
  void phase(BreathMoment moment, RespExercise exercise) {
    final run = ++_run;
    bool active() => run == _run;
    final d = moment.duration;
    final from = moment.inPhase;
    if (_vibrations) {
      final pulses = switch (moment.phase) {
        BreathPhase.inhale ||
        BreathPhase.inhaleMore =>
          inhalePattern(d, from: from),
        BreathPhase.exhale => exhalePattern(d, from: from),
        BreathPhase.holdIn || BreathPhase.holdOut => holdPattern(from: from),
      };
      if (pulses.isEmpty) {
        unawaited(BreathHaptics.stop());
      } else {
        unawaited(BreathHaptics.play(pulses, active: active));
      }
    }
    if (_sounds) {
      switch (moment.phase) {
        case BreathPhase.inhale || BreathPhase.inhaleMore:
          unawaited(_playAir('air_inspire', d - from, d, active));
        case BreathPhase.exhale:
          unawaited(_playAir('air_expire', d - from, d, active));
        case BreathPhase.holdIn || BreathPhase.holdOut:
          unawaited(_stopAir());
      }
    }
  }

  /// Bruit d'air sur [left] secondes (phase de [duration] s).
  Future<void> _playAir(
      String name, double left, double duration, bool Function() active) async {
    try {
      await _prepare();
      await _stopAir();
      final p = _air[name];
      if (p == null || !active()) return;
      final speed = (RespSoundTuning.airSeconds / duration)
          .clamp(RespSoundTuning.minSpeed, RespSoundTuning.maxSpeed);
      // Reprise au milieu de la phase : on part du même endroit du son.
      final offset = (duration - left) * speed;
      await p.setSpeed(speed);
      await p.setVolume(0.0);
      await p.seek(Duration(milliseconds: (offset * 1000).round()));
      unawaited(p.play());
      await _fade(p, 0.0, RespSoundTuning.airVolume, active);
      final hold = left * 1000 - 2 * RespSoundTuning.fadeMs;
      if (hold > 0) {
        await Future<void>.delayed(Duration(milliseconds: hold.round()));
      }
      if (!active()) return;
      await _fade(p, RespSoundTuning.airVolume, 0.0, active);
      await p.pause();
    } catch (_) {}
  }

  static Future<void> _fade(
      AudioPlayer p, double a, double b, bool Function() active) async {
    const steps = 8;
    for (var i = 1; i <= steps; i++) {
      if (!active()) return;
      await p.setVolume(a + (b - a) * i / steps);
      await Future<void>.delayed(
          const Duration(milliseconds: RespSoundTuning.fadeMs ~/ steps));
    }
  }

  static Future<void> _stopAir() async {
    for (final p in _air.values) {
      try {
        await p.pause();
      } catch (_) {}
    }
  }

  /// Fin de la séance : la fête.
  void celebrate() {
    _run++;
    unawaited(_stopAir());
    unawaited(BreathHaptics.stop());
    if (_vibrations) PhilHaptics.celebrate();
  }

  @override
  void stop() {
    _run++;
    unawaited(BreathHaptics.stop());
    unawaited(_stopAir());
  }
}
