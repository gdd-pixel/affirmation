import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/accueil_v2/home_v2_style.dart';
import 'package:phil_o/components/accueil_v2/phil_rig.dart';

void main() {
  test('Humeur de Phil\' selon les missions faites (fiche, section 7)', () {
    expect(PhilMood.of(0, 4), PhilMood.triste);
    expect(PhilMood.of(1, 4), PhilMood.ronchon);
    expect(PhilMood.of(2, 4), PhilMood.content);
    expect(PhilMood.of(3, 4), PhilMood.joyeux);
    expect(PhilMood.of(4, 4), PhilMood.auxAnges);
    expect(PhilMood.triste.bubble, 'Pas la forme…');
    expect(PhilMood.auxAnges.bubble, 'Trop heureux !');
  });

  test('Les réglages d\'animation sont la copie exacte de ceux de Studio', () {
    final asset = File('assets/jsons/phil_animations.json').readAsStringSync();
    final studio =
        File('docs/phil/accueil/animations.json').readAsStringSync();
    expect(jsonDecode(asset), jsonDecode(studio));
  });

  test('L\'humeur change par étapes, jamais de triste à aux anges direct', () {
    final json = jsonDecode(
            File('assets/jsons/phil_animations.json').readAsStringSync())
        as Map<String, dynamic>;
    final data = PhilAnimationData.parseForTest(json);
    final path = data.route(PhilFace.triste, PhilFace.rire);
    expect(path.length, greaterThan(1));
    expect(path.last, PhilFace.rire);
    expect(data.route(PhilFace.ronchon, PhilFace.joie), [PhilFace.joie]);
  });
}
