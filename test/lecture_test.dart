import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/lecture/paysages.dart';

void main() {
  group('Paysages', () {
    final catalog = LandscapeCatalog.parse(jsonDecode(
            File('assets/jsons/phil_paysages.json').readAsStringSync())
        as Map<String, dynamic>);

    test('8 lieux, Collines gratuit, toutes les images présentes', () {
      expect(catalog.all.length, 8);
      expect(catalog.all.where((l) => l.free).map((l) => l.id),
          ['collines']);
      for (final l in catalog.all) {
        for (final scene in [l.day, l.night]) {
          expect(File(scene.vignette).existsSync(), isTrue,
              reason: scene.vignette);
          for (final layer in scene.layers) {
            expect(File(layer.image).existsSync(), isTrue,
                reason: layer.image);
          }
        }
      }
    });

    test('un ancien thème inconnu retombe sur Collines', () {
      expect(catalog.byId('theme_ancien').id, 'collines');
      expect(catalog.byId(null).id, 'collines');
    });

    test('Auto : nuit de 19 h à 7 h', () {
      DateTime at(int h, int m) => DateTime(2026, 12, 24, h, m);
      const auto = LandscapeMode.auto;
      expect(auto.isNight(at(6, 59)), isTrue);
      expect(auto.isNight(at(7, 0)), isFalse);
      expect(auto.isNight(at(18, 59)), isFalse);
      expect(auto.isNight(at(19, 0)), isTrue);
      expect(LandscapeMode.jour.isNight(at(23, 0)), isFalse);
      expect(LandscapeMode.nuit.isNight(at(12, 0)), isTrue);
    });
  });
}
