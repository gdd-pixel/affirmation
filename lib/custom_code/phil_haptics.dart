import 'package:flutter/services.dart';

/// Vibrations de l'app : de courtes vibrations continues (plus longues et
/// plus douces que les chocs standard), jouées par le moteur natif
/// (`pattern` dans `BreathHaptics` : ios/Runner/AppDelegate.swift sur
/// iPhone, android/.../BreathHaptics.kt sur Android). Sans ce moteur (vieux
/// téléphones), les chocs standard prennent le relais.
///
/// À utiliser à la place de `HapticFeedback` partout dans l'app.
abstract final class PhilHaptics {
  static const _channel = MethodChannel('philo/breath_haptics');

  /// Changement de sélection (onglet, filtre, case cochée).
  static Future<void> selectionClick() => _buzz(
        ms: 45,
        intensity: 0.45,
        sharpness: 0.4,
        fallback: HapticFeedback.selectionClick,
      );

  /// Toucher léger (bouton secondaire, like).
  static Future<void> lightImpact() => _buzz(
        ms: 70,
        intensity: 0.55,
        sharpness: 0.35,
        fallback: HapticFeedback.lightImpact,
      );

  /// Toucher d'une réponse ou d'un bouton.
  static Future<void> mediumImpact() => _buzz(
        ms: 100,
        intensity: 0.72,
        sharpness: 0.35,
        fallback: HapticFeedback.mediumImpact,
      );

  /// Action importante (valider, enregistrer).
  static Future<void> heavyImpact() => _buzz(
        ms: 150,
        intensity: 0.95,
        sharpness: 0.3,
        fallback: HapticFeedback.heavyImpact,
      );

  /// Vibration marquée (ouverture de l'app).
  static Future<void> vibrate() => _buzz(
        ms: 260,
        intensity: 1.0,
        sharpness: 0.25,
        fallback: HapticFeedback.vibrate,
      );

  /// Motif du prototype (`vib([18, 40, 18, 40, 60])`) : vibre, pause, vibre…
  /// en millisecondes. Un seul nombre : une vibration de cette durée.
  static Future<void> motif(List<int> ms, {double intensity = 0.6}) async {
    final events = <Map<String, double>>[];
    var t = 0;
    for (var i = 0; i < ms.length; i++) {
      if (i.isEven) {
        events.add(_event(
            time: t / 1000.0,
            ms: ms[i] < 30 ? ms[i] + 25 : ms[i],
            intensity: ms[i] < 12 ? intensity * 0.75 : intensity,
            sharpness: 0.4));
      }
      t += ms[i];
    }
    if (events.isEmpty) return;
    if (!await _play(events)) {
      await (ms.length > 2
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.selectionClick());
    }
  }

  /// Une syllabe quand Phil' parle.
  static Future<void> talk() => _buzz(
        ms: 80,
        intensity: 0.6,
        sharpness: 0.3,
        fallback: HapticFeedback.lightImpact,
      );

  /// Célébration (mission accomplie) : une vibration qui monte, puis trois
  /// petits chocs de fête.
  static Future<void> celebrate() async {
    final events = <Map<String, double>>[
      for (var i = 0; i < 5; i++)
        _event(
            time: i * 0.07, ms: 70, intensity: 0.4 + i * 0.13, sharpness: 0.2),
      _event(time: 0.42, intensity: 1.0, sharpness: 0.8),
      _event(time: 0.56, intensity: 0.85, sharpness: 0.8),
      _event(time: 0.70, intensity: 1.0, sharpness: 0.9),
      _event(time: 0.78, ms: 220, intensity: 0.7, sharpness: 0.15),
    ];
    if (!await _play(events)) {
      HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 150));
      HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 150));
      HapticFeedback.heavyImpact();
    }
  }

  /// Jauge qui se remplit pendant [duration] : petites vibrations de plus en
  /// plus fortes, puis un choc final.
  static Future<void> progress(
      {Duration duration = const Duration(milliseconds: 900)}) async {
    final seconds = duration.inMilliseconds / 1000.0;
    const steps = 9;
    final events = <Map<String, double>>[
      for (var i = 0; i < steps; i++)
        _event(
          time: seconds * i / steps,
          ms: 55,
          intensity: 0.3 + 0.6 * i / (steps - 1),
          sharpness: 0.35,
        ),
      _event(time: seconds, intensity: 1.0, sharpness: 0.7),
    ];
    if (!await _play(events)) {
      for (var i = 0; i < 5; i++) {
        i < 3 ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact();
        await Future.delayed(duration ~/ 5);
      }
      HapticFeedback.heavyImpact();
    }
  }

  static Map<String, double> _event({
    required double time,
    int ms = 0,
    required double intensity,
    required double sharpness,
  }) =>
      {
        'time': time,
        'duration': ms / 1000.0,
        'intensity': intensity.clamp(0.0, 1.0),
        'sharpness': sharpness,
      };

  static Future<void> _buzz({
    required int ms,
    required double intensity,
    required double sharpness,
    required Future<void> Function() fallback,
  }) async {
    final played = await _play([
      _event(time: 0, ms: ms, intensity: intensity, sharpness: sharpness),
    ]);
    if (!played) {
      await fallback();
    }
  }

  static Future<bool> _play(List<Map<String, double>> events) async {
    try {
      return await _channel.invokeMethod<bool>('pattern', {'events': events}) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
