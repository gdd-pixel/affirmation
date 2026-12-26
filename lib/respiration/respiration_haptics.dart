import 'dart:async';

import 'package:flutter/services.dart';

/// Vibrations de la respiration (fiche, point 5) : **tous les réglages
/// sont ici**, pour les ajuster avec Antoine, téléphone en main.
///
/// Les yeux fermés, on doit sentir la différence :
/// - Inspire : ça se remplit. Des impulsions de plus en plus longues,
///   fortes et rapprochées.
/// - Retiens, Pause : presque rien. Deux petits chocs.
/// - Expire : une vague qui s'éloigne. Des impulsions longues et fortes
///   au début, puis courtes, faibles et espacées.
abstract final class RespHapticTuning {
  // Inspire, à l'avancement p (0 → 1) dans la phase.
  static const inhaleDurationMs = (from: 8.0, to: 42.0);
  static const inhaleGapMs = (from: 210.0, to: 45.0);
  static const inhaleIntensity = (from: 0.25, to: 0.85);
  static const inhaleSharpness = 0.35;

  // Retiens et Pause : deux petits chocs, à 0 et 0,1 s.
  static const holdTaps = [0.0, 0.1];
  static const holdIntensity = 0.25;
  static const holdSharpness = 0.3;

  // Expire, sur les 80 % de la phase.
  static const exhaleShare = 0.8;
  static const exhaleDurationMs = (from: 78.0, to: 8.0);
  static const exhaleGapMs = (from: 24.0, to: 174.0);
  static const exhaleIntensity = (from: 0.65, to: 0.10);
  static const exhaleSharpness = 0.1;

  // Sans contrôle d'intensité : seuils entre petit, moyen et fort choc.
  static const fallbackMedium = 0.4;
  static const fallbackHeavy = 0.7;
}

double _lerp(({double from, double to}) r, double p) =>
    r.from + (r.to - r.from) * p;

/// Une impulsion : début (s), durée (ms), intensité et netteté (0 à 1).
typedef BreathPulse = ({
  double time,
  double ms,
  double intensity,
  double sharpness
});

/// Motif d'une inspiration de [duration] secondes, à partir de [from] s
/// (reprise au milieu de la phase).
List<BreathPulse> inhalePattern(double duration, {double from = 0.0}) {
  const t = RespHapticTuning.inhaleDurationMs;
  final pulses = <BreathPulse>[];
  var at = from;
  while (at < duration) {
    final p = (at / duration).clamp(0.0, 1.0);
    final ms = _lerp(t, p);
    pulses.add((
      time: at - from,
      ms: ms,
      intensity: _lerp(RespHapticTuning.inhaleIntensity, p),
      sharpness: RespHapticTuning.inhaleSharpness,
    ));
    at += (ms + _lerp(RespHapticTuning.inhaleGapMs, p)) / 1000.0;
  }
  return pulses;
}

/// Motif d'une expiration de [duration] secondes.
List<BreathPulse> exhalePattern(double duration, {double from = 0.0}) {
  final window = duration * RespHapticTuning.exhaleShare;
  final pulses = <BreathPulse>[];
  var at = from;
  while (at < window) {
    final p = (at / window).clamp(0.0, 1.0);
    final ms = _lerp(RespHapticTuning.exhaleDurationMs, p);
    pulses.add((
      time: at - from,
      ms: ms,
      intensity: _lerp(RespHapticTuning.exhaleIntensity, p),
      sharpness: RespHapticTuning.exhaleSharpness,
    ));
    at += (ms + _lerp(RespHapticTuning.exhaleGapMs, p)) / 1000.0;
  }
  return pulses;
}

/// Retiens, Pause : deux petits chocs (seulement en début de phase).
List<BreathPulse> holdPattern({double from = 0.0}) => [
      for (final t in RespHapticTuning.holdTaps)
        if (t >= from)
          (
            time: t - from,
            ms: 0.0,
            intensity: RespHapticTuning.holdIntensity,
            sharpness: RespHapticTuning.holdSharpness,
          ),
    ];

/// Joue un motif d'un coup par le canal natif `philo/breath_haptics`
/// (méthode `pattern`, rien à changer côté natif). Sans moteur haptique,
/// des chocs simples prennent le relais tant que [active] le permet.
abstract final class BreathHaptics {
  static const _channel = MethodChannel('philo/breath_haptics');

  static Future<void> play(List<BreathPulse> pulses,
      {required bool Function() active}) async {
    if (pulses.isEmpty) return;
    var played = false;
    try {
      played = await _channel.invokeMethod<bool>('pattern', {
            'events': [
              for (final p in pulses)
                {
                  'time': p.time,
                  'duration': p.ms / 1000.0,
                  'intensity': p.intensity.clamp(0.0, 1.0),
                  'sharpness': p.sharpness,
                },
            ],
          }) ??
          false;
    } catch (_) {}
    if (!played) await _fallback(pulses, active);
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {}
  }

  /// Petit, moyen puis fort choc selon l'intensité de chaque impulsion
  /// (Inspire : de plus en plus fort ; Expire : l'inverse). Un choc au plus
  /// toutes les 90 ms.
  static Future<void> _fallback(
      List<BreathPulse> pulses, bool Function() active) async {
    var now = 0.0;
    var last = -1.0;
    for (final p in pulses) {
      if (p.time - last < 0.09) continue;
      final wait = p.time - now;
      if (wait > 0) {
        await Future<void>.delayed(
            Duration(microseconds: (wait * 1e6).round()));
      }
      if (!active()) return;
      now = p.time;
      last = p.time;
      if (p.intensity >= RespHapticTuning.fallbackHeavy) {
        unawaited(HapticFeedback.heavyImpact());
      } else if (p.intensity >= RespHapticTuning.fallbackMedium) {
        unawaited(HapticFeedback.mediumImpact());
      } else {
        unawaited(HapticFeedback.lightImpact());
      }
    }
  }
}
