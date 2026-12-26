import 'dart:async';

import '/components/breathing_session.dart';
import '/custom_code/breath_haptics.dart';
import '/custom_code/phil_haptics.dart';
import 'respiration_catalog.dart';
import 'respiration_session.dart';

/// Vibrations et sons de la séance. Les réglages sont retenus pour la
/// suite tant que l'app est ouverte.
class RespFeedback implements BreathFeedback {
  static bool _sounds = true;
  static bool _vibrations = true;

  int _run = 0;

  @override
  bool get sounds => _sounds;
  @override
  set sounds(bool on) => _sounds = on;

  @override
  bool get vibrations => _vibrations;
  @override
  set vibrations(bool on) {
    _vibrations = on;
    if (!on) stop();
  }

  @override
  void count(int n) {
    if (_vibrations) PhilHaptics.selectionClick();
  }

  @override
  void phase(BreathMoment moment, RespExercise exercise) {
    final run = ++_run;
    if (!_vibrations) return;
    final left = Duration(
        milliseconds: ((moment.duration - moment.inPhase) * 1000).round());
    switch (moment.phase) {
      case BreathPhase.inhale || BreathPhase.inhaleMore:
        unawaited(playBreathingPhase('inhale', left,
            active: () => run == _run && _vibrations));
      default:
        unawaited(stopBreathingHaptics());
    }
  }

  @override
  void stop() {
    _run++;
    unawaited(stopBreathingHaptics());
  }
}
