import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/breathing_session.dart';
import 'package:phil_o/respiration/respiration_catalog.dart';
import 'package:phil_o/respiration/respiration_choice.dart';
import 'package:phil_o/respiration/respiration_haptics.dart';
import 'package:phil_o/respiration/respiration_phil.dart';
import 'package:phil_o/respiration/respiration_session.dart';

void main() {
  final catalog = RespirationCatalog.parse(
      jsonDecode(File('assets/jsons/phil_respiration.json').readAsStringSync())
          as Map<String, dynamic>);

  test('respiration : 5 exercices, mêmes rythmes, toutes les images', () {
    expect(catalog.order, ['coherence', 'relax', 'sigh', 'bellows', 'square']);
    for (final e in catalog.ordered) {
      // Chaque exercice du fichier a son rythme dans l'app.
      expect(kBreathingRhythms.any((r) => r.id == e.id), isTrue, reason: e.id);
      expect(e.layers.where((l) => l.phil).length, 1, reason: e.id);
    }
    for (final path in [...catalog.allImages, ...scenePhilImages(catalog)]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('« S’endormir » remplace « Se relaxer »', () {
    expect(rhythmOf('relax').title, 'S\'endormir');
    expect(catalog.exercises['relax']!.title, 'S’endormir');
    expect(techniqueLabel(rhythmOf('relax')), 'Respiration 4-7-8');
    expect(techniqueLabel(rhythmOf('coherence')), 'Cohérence cardiaque, 5-5');
    // L'avertissement du soufflet reste.
    expect(rhythmOf('bellows').about, contains('Arrête-toi si la tête tourne'));
  });

  test('séance : phases, remplissage, mots et secondes', () {
    final sigh = rhythmOf('sigh'); // 2 inspire, 1 inspire encore, 6 expire
    var m = BreathMoment.at(sigh, 2.0);
    expect(m.word, 'Inspire encore');
    expect(m.fill, closeTo(kSighPeak, 1e-9));
    m = BreathMoment.at(sigh, 3.0);
    expect(m.word, 'Expire');
    expect(m.fill, closeTo(1.0, 1e-9));
    expect(m.secondsLeft, 6);
    // Deuxième respiration : le cycle suivant.
    expect(BreathMoment.at(sigh, 9.5).cycle, 1);
    final square = rhythmOf('square');
    expect(BreathMoment.at(square, 13.0).word, 'Pause');
    expect(BreathMoment.at(square, 13.0).fill, 0.0);
    expect(BreathMoment.at(square, 5.0).word, 'Retiens');
  });

  test('vibrations : inspirer et expirer se sentent différemment', () {
    final inhale = inhalePattern(5.0);
    final exhale = exhalePattern(5.0);
    // Inspire : de plus en plus long, fort et rapproché.
    expect(inhale.first.intensity, closeTo(0.25, 1e-9));
    expect(inhale.last.intensity, greaterThan(0.8));
    expect(inhale.last.ms, greaterThan(inhale.first.ms));
    for (var i = 1; i < inhale.length; i++) {
      expect(
          inhale[i].intensity, greaterThanOrEqualTo(inhale[i - 1].intensity));
    }
    // Expire : une vague qui s'éloigne, sur 80 % de la phase.
    expect(exhale.first.intensity, closeTo(0.65, 1e-9));
    expect(exhale.last.intensity, lessThan(0.2));
    expect(exhale.first.ms, greaterThan(exhale.last.ms));
    expect(exhale.last.time, lessThan(4.0));
    expect(exhale.first.sharpness, lessThan(inhale.first.sharpness));
    // Reprise au milieu : le motif repart du bon endroit.
    final resumed = inhalePattern(5.0, from: 2.5);
    expect(resumed.first.time, 0.0);
    expect(resumed.first.intensity, closeTo(0.25 + 0.6 * 0.5, 1e-9));
    // Retiens : deux petits chocs.
    expect(holdPattern().length, 2);
    expect(holdPattern(from: 1.0), isEmpty);
  });
}
