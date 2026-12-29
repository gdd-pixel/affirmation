import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/breathing_session.dart';
import 'package:phil_o/components/capy/capy_donnees.dart';
import 'package:phil_o/components/capy/capy_sons.dart';
import 'package:phil_o/components/capy/respirer.dart';
import 'package:phil_o/respiration/respiration_catalog.dart';
import 'package:phil_o/respiration/respiration_choice.dart' show rhythmOf;
import 'package:phil_o/respiration/respiration_session.dart' show BreathMoment;

void main() {
  final app = jsonDecode(File('assets/jsons/phil_app.json').readAsStringSync())
      as Map<String, dynamic>;
  final catalogue = RespirationCatalog.parse(
      jsonDecode(File('assets/jsons/phil_respiration.json').readAsStringSync())
          as Map<String, dynamic>);

  setUp(() => PhilApp.j = app);

  test('les rythmes de l’app sont ceux du fichier de Studio', () {
    const phases = {
      'in': BreathPhase.inhale,
      'in2': BreathPhase.inhaleMore,
      'tp': BreathPhase.holdIn,
      'ex': BreathPhase.exhale,
      'tv': BreathPhase.holdOut,
    };
    final respiration = (app['respiration'] as Map).cast<String, dynamic>();
    expect(respiration.keys.toSet(), catalogue.order.toSet());
    for (final id in catalogue.order) {
      final ph = (respiration[id] as Map)['ph'] as List;
      expect(
        rhythmOf(id).steps,
        [for (final p in ph) (phases[p[0]], p[1] as int)],
        reason: id,
      );
    }
  });

  test('chaque exercice a sa tête, sa technique et ses images', () {
    expect(accessoireResp('coherence'), 'serviette');
    expect(accessoireResp('relax'), 'nuit');
    expect(accessoireResp('sigh'), 'feuille');
    expect(accessoireResp('bellows'), 'bandeau');
    expect(accessoireResp('square'), 'jaunes');
    expect(techniqueResp('coherence'), 'Cohérence cardiaque, 5-5');
    expect(techniqueResp('sigh'), 'Soupir physiologique');
    for (final e in catalogue.exercises.values) {
      expect(
          File('assets/images/capy/tete_${accessoireResp(e.id)}.webp')
              .existsSync(),
          isTrue,
          reason: e.id);
      expect(File(e.sessionGround.path).existsSync(), isTrue, reason: e.id);
      for (final l in e.layers) {
        if (l.image != null) {
          expect(File(l.image!.path).existsSync(), isTrue,
              reason: l.image!.path);
        }
      }
    }
    // Sans le fichier, les mêmes réponses.
    PhilApp.j = const {};
    expect(accessoireResp('relax'), 'nuit');
    expect(techniqueResp('coherence'), 'Cohérence cardiaque, 5-5');
  });

  test('le décor remonte sur un écran court, jamais sur un grand', () {
    expect(remonteeScene('coherence', 844), 0);
    expect(remonteeScene('coherence', 900), 0);
    expect(remonteeScene('coherence', 763), -34);
    expect(remonteeScene('square', 647), -16);
  });

  test('le cercle se remplit à l’inspiration et se vide à l’expiration', () {
    double f(String id, double t) => CapySeanceState.remplissage(
        BreathMoment.at(rhythmOf(id), t),
        soupir: id == 'sigh');
    // Cohérence : 5 s pour remplir, 5 s pour vider.
    expect(f('coherence', 0), 0);
    expect(f('coherence', 2.5), closeTo(0.5, 1e-9));
    expect(f('coherence', 4.999), closeTo(1, 1e-3));
    expect(f('coherence', 7.5), closeTo(0.5, 1e-9));
    // 4-7-8 : plein pendant qu'on retient.
    expect(f('relax', 6), 1);
    // Soupir : 78 % après la première inspiration, le reste à la seconde.
    expect(f('sigh', 1.999), closeTo(0.78, 1e-3));
    expect(f('sigh', 2.5), closeTo(0.89, 1e-9));
    expect(f('sigh', 2.999), closeTo(1, 1e-3));
    // Carrée : vide pendant la pause.
    expect(f('square', 14), 0);
  });

  testWidgets('après la séance : « Terminer » attend une réponse',
      (tester) async {
    PhilSons.sons.value = false;
    PhilSons.vibrations.value = false;
    int? reponse;
    await tester.pumpWidget(MaterialApp(
      home: CapyBravoResp(
        titre: 'Se calmer',
        minutes: 3,
        respirations: 18,
        onTermine: (r) => reponse = r,
      ),
    ));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('3 minutes rien que pour toi'), findsOneWidget);
    expect(find.text('18 respirations, se calmer'), findsOneWidget);
    await tester.tap(find.text('Terminer'));
    await tester.pump();
    expect(reponse, isNull);
    await tester.tap(find.text('Un peu mieux'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Terminer'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(reponse, 1);
    await tester.pump(const Duration(seconds: 6));
  });
}
