import 'package:flutter/services.dart';

/// Vibrations de l'exercice de respiration, calées sur le cercle qui grandit
/// (inspiration) ; l'expiration est silencieuse.
///
/// Le moteur natif joue une vibration continue qui enfle, avec de petits
/// chocs par-dessus (`BreathHaptics` : ios/Runner/AppDelegate.swift sur
/// iPhone, android/.../BreathHaptics.kt sur Android). Sans ce moteur (vieux
/// téléphones), une suite de petits chocs de plus en plus forts prend le
/// relais.
const _channel = MethodChannel('philo/breath_haptics');

const kInhaleDuration = Duration(seconds: 4);
const kExhaleDuration = Duration(seconds: 6);

/// Joue les cycles inspiration / expiration tant que [active] le permet,
/// en commençant par une inspiration.
Future<void> playBreathingHaptics({required bool Function() active}) async {
  try {
    while (active()) {
      if (!await _phase('inhale', kInhaleDuration, active) ||
          !await _phase('exhale', kExhaleDuration, active)) {
        break;
      }
    }
  } finally {
    await stopBreathingHaptics();
  }
}

/// Une seule phase ('inhale' ou 'exhale') de [duration], jouée sans
/// attendre la suivante : pour un exercice qui gère lui-même son rythme
/// (pauses, rétentions). [active] arrête la variante sans moteur haptique.
Future<void> playBreathingPhase(
  String name,
  Duration duration, {
  required bool Function() active,
}) =>
    _phase(name, duration, active);

Future<void> stopBreathingHaptics() async {
  try {
    await _channel.invokeMethod<void>('stop');
  } catch (_) {}
}

/// Une phase ; `false` si l'exercice s'est arrêté entre-temps.
Future<bool> _phase(
  String name,
  Duration duration,
  bool Function() active,
) async {
  // Expiration : aucune vibration, on relâche.
  if (name != 'inhale') {
    await stopBreathingHaptics();
    return _wait(duration, active);
  }
  var native = false;
  try {
    native = await _channel.invokeMethod<bool>(
          name,
          {'seconds': duration.inMilliseconds / 1000.0},
        ) ??
        false;
  } catch (_) {}

  if (native) {
    return _wait(duration, active);
  }
  return _fallbackInhale(duration, active);
}

/// Attend [duration] en vérifiant régulièrement que l'exercice continue.
Future<bool> _wait(Duration duration, bool Function() active) async {
  const step = Duration(milliseconds: 200);
  var waited = Duration.zero;
  while (waited < duration) {
    if (!active()) {
      return false;
    }
    final next = duration - waited < step ? duration - waited : step;
    await Future.delayed(next);
    waited += next;
  }
  return active();
}

/// Sans moteur haptique : des chocs de plus en plus rapprochés et forts.
Future<bool> _fallbackInhale(Duration duration, bool Function() active) async {
  const ticks = 14;
  final total = duration.inMilliseconds;
  var elapsed = 0;
  for (var i = 0; i < ticks; i++) {
    if (!active()) {
      return false;
    }
    final progress = i / (ticks - 1);
    if (progress < 0.4) {
      HapticFeedback.lightImpact();
    } else if (progress < 0.85) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
    // Intervalles décroissants : le souffle s'accélère vers la fin.
    final gap = (total * 2 * (1 - progress) / ticks).round().clamp(60, total);
    await Future.delayed(Duration(milliseconds: gap));
    elapsed += gap;
  }
  return _wait(
      Duration(milliseconds: (total - elapsed).clamp(0, total)), active);
}
