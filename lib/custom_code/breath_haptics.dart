import 'package:flutter/services.dart';

/// Vibrations de l'exercice de respiration, calées sur le cercle qui grandit
/// (inspiration) puis rétrécit (expiration).
///
/// Sur iPhone, le moteur haptique joue une vibration continue qui enfle
/// puis s'éteint (ios/Runner/AppDelegate.swift, `BreathHaptics`). Sans ce
/// moteur (Android, vieux iPhone), une suite de petits chocs de plus en plus
/// forts puis de plus en plus faibles prend le relais.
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
  return name == 'inhale'
      ? _fallbackInhale(duration, active)
      : _fallbackExhale(duration, active);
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

/// Sans moteur haptique : des chocs de plus en plus espacés et doux.
Future<bool> _fallbackExhale(Duration duration, bool Function() active) async {
  const ticks = 8;
  final total = duration.inMilliseconds;
  var elapsed = 0;
  for (var i = 0; i < ticks; i++) {
    if (!active()) {
      return false;
    }
    final progress = i / (ticks - 1);
    if (progress < 0.25) {
      HapticFeedback.mediumImpact();
    } else if (progress < 0.6) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    final gap = (total * 2 * (0.3 + progress) / (ticks * 1.6))
        .round()
        .clamp(120, total);
    await Future.delayed(Duration(milliseconds: gap));
    elapsed += gap;
    if (elapsed >= total) {
      break;
    }
  }
  return _wait(
      Duration(milliseconds: (total - elapsed).clamp(0, total)), active);
}
