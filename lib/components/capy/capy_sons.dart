import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/carnet/carnet_sounds.dart';
import '/custom_code/phil_haptics.dart';

/// Sons et vibrations de l'app capybara (`son()` et `vib()` du prototype,
/// `docs/phil/app/prototype/core.js`). Les fichiers sont dans
/// `assets/audios/phil/`. Discrets : ils respectent le mode silencieux et ne
/// coupent pas la musique en cours.
abstract final class PhilSons {
  static final _lecteurs = <String, AudioPlayer>{};
  static Future<void>? _session;

  /// Réglages « Sons » et « Vibrations » (gardés sur le téléphone).
  static final sons = ValueNotifier(true);
  static final vibrations = ValueNotifier(true);

  static const _cleSons = 'capy_sons';
  static const _cleVibrations = 'capy_vibrations';

  static Future<void> charge() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      sons.value = prefs.getBool(_cleSons) ?? true;
      vibrations.value = prefs.getBool(_cleVibrations) ?? true;
    } catch (_) {}
  }

  static Future<void> regle({bool? son, bool? vibration}) async {
    if (son != null) sons.value = son;
    if (vibration != null) vibrations.value = vibration;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_cleSons, sons.value);
      await prefs.setBool(_cleVibrations, vibrations.value);
    } catch (_) {}
  }

  static Future<void> _prepare() => _session ??= () async {
        try {
          final session = await AudioSession.instance;
          await session.configure(const AudioSessionConfiguration(
            avAudioSessionCategory: AVAudioSessionCategory.ambient,
            avAudioSessionCategoryOptions:
                AVAudioSessionCategoryOptions.mixWithOthers,
            androidAudioAttributes: AndroidAudioAttributes(
              contentType: AndroidAudioContentType.sonification,
              usage: AndroidAudioUsage.assistanceSonification,
            ),
            androidAudioFocusGainType:
                AndroidAudioFocusGainType.gainTransientMayDuck,
            androidWillPauseWhenDucked: false,
          ));
        } catch (_) {}
      }();

  /// Charge à l'avance les sons d'un écran, pour qu'ils partent sans délai.
  static void prepare(Iterable<String> noms) {
    if (!CarnetSounds.enabled) return;
    for (final n in noms) {
      unawaited(_lecteur(n));
    }
  }

  static Future<AudioPlayer?> _lecteur(String nom) async {
    final deja = _lecteurs[nom];
    if (deja != null) return deja;
    try {
      await _prepare();
      final p = AudioPlayer(handleAudioSessionActivation: false);
      _lecteurs[nom] = p;
      await p.setAsset('assets/audios/phil/$nom.wav');
      return p;
    } catch (_) {
      return null;
    }
  }

  /// Joue [nom] au [volume] (0 à 1) et à la [vitesse] donnés.
  static void joue(String nom, [double volume = 0.5, double vitesse = 1.0]) {
    if (!sons.value || !CarnetSounds.enabled) return;
    unawaited(() async {
      try {
        final p = await _lecteur(nom);
        if (p == null) return;
        await p.setVolume(volume.clamp(0.0, 1.0));
        if ((p.speed - vitesse).abs() > 0.01) await p.setSpeed(vitesse);
        await p.seek(Duration.zero);
        await p.play();
      } catch (_) {}
    }());
  }

  /// Vibration : un motif en millisecondes (vibre, pause, vibre…).
  static void vib(List<int> motif) {
    if (!vibrations.value) return;
    unawaited(PhilHaptics.motif(motif));
  }

  /// Toucher d'un bouton.
  static void tap() {
    joue('toucher', 0.35);
    vib(const [8]);
  }
}
