import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Bruitages du carnet (`assets/audios/phil/`, fiche, point 5).
enum CarnetSound {
  ouvre('carnet_ouvre'),
  ferme('carnet_ferme'),
  page('page_tourne'),
  decolle('sticker_decolle'),
  colle('sticker_colle'),
  ruban('ruban_adhesif'),
  sceau('sceau_cire');

  const CarnetSound(this.file);
  final String file;
}

/// Joue les bruitages : discrets (ils respectent le mode silencieux de
/// l'iPhone et ne coupent pas la musique en cours), préparés à l'avance
/// pour partir sans délai. Rien n'est joué en test.
abstract final class CarnetSounds {
  static final _players = <CarnetSound, AudioPlayer>{};
  static Future<void>? _ready;

  /// Volume (0 à 1) ; réglage commun des sons de l'app à venir.
  static double volume = 0.8;

  /// Coupe tous les sons (tests, réglage futur).
  static bool enabled = !kIsWeb;

  static Future<void> prepare() => _ready ??= _prepare();

  static Future<void> _prepare() async {
    if (!enabled) return;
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
      for (final s in CarnetSound.values) {
        final p = AudioPlayer(handleAudioSessionActivation: false);
        await p.setAsset('assets/audios/phil/${s.file}.wav');
        _players[s] = p;
      }
    } catch (_) {
      // Pas de son plutôt qu'une erreur.
    }
  }

  static void play(CarnetSound sound) {
    if (!enabled) return;
    unawaited(_play(sound));
  }

  static Future<void> _play(CarnetSound sound) async {
    try {
      await prepare();
      final p = _players[sound];
      if (p == null) return;
      await p.setVolume(volume);
      await p.seek(Duration.zero);
      await p.play();
    } catch (_) {}
  }
}
