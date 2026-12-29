import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/capy/phil.dart';

void main() {
  final app = jsonDecode(File('assets/jsons/phil_app.json').readAsStringSync())
      as Map<String, dynamic>;

  test('Phil’ : les humeurs ont le rang du fichier Rive', () {
    final humeurs = (app['humeurs'] as Map).cast<String, dynamic>();
    expect(PhilHumeur.values.length, humeurs.length);
    for (final h in PhilHumeur.values) {
      expect(humeurs[h.cle], h.index, reason: h.cle);
      expect(PhilHumeur.deCle(h.cle), h);
    }
    expect(PhilHumeur.ecrit.deCote, isTrue);
    expect(PhilHumeur.marche.deCote, isTrue);
    expect(PhilHumeur.content.deCote, isFalse);
  });

  test('Phil’ : les vêtements ont le rang du fichier Rive', () {
    final tenues = (app['tenues_rive'] as Map).cast<String, dynamic>();
    expect(kPhilTenues.keys.toSet(), tenues.keys.toSet());
    for (final e in kPhilTenues.entries) {
      expect(e.value, (tenues[e.key] as List).cast<String>(), reason: e.key);
    }
    // Chaque article de la boutique existe dans le fichier Rive.
    final articles = (app['articles'] as Map).cast<String, dynamic>();
    for (final e in articles.entries) {
      for (final nom in (e.value as Map).keys) {
        expect(kPhilTenues[e.key], contains(nom), reason: '${e.key}:$nom');
      }
    }
  });

  test('Phil’ : une tenue se lit, se change et se compare', () {
    const t = PhilTenue(chapeau: 'bonnet', haut: 'tricot');
    expect(PhilTenue.deMap(t.map), t);
    expect(t.avec('chapeau', ''), const PhilTenue(haut: 'tricot'));
    expect(PhilTenue.deMap(null), PhilTenue.rien);
    // Un article inconnu (ancienne version) ne casse rien : rang 0.
    final c = PhilController()..tenue(const PhilTenue(chapeau: 'inconnu'));
    expect(c.valeur('chapeau'), 0);
    c.tenue(t);
    expect(c.valeur('chapeau'), 1);
    expect(c.valeur('haut'), 5);
  });

  test('Phil’ : les trois fichiers Rive et leurs sons sont déclarés', () {
    for (final f in ['phil', 'marchands', 'effets']) {
      expect(File('assets/rive_animations/$f.riv').existsSync(), isTrue);
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/rive_animations/'));
    expect(pubspec, contains('- assets/images/capy/icones/'));
  });
}
