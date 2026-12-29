import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/capy/affirmations.dart';
import 'package:phil_o/components/capy/categories.dart';
import 'package:phil_o/components/category_meta.dart';
import 'package:phil_o/lecture/paysages.dart';

void main() {
  test('la taille du texte suit sa longueur, comme le prototype', () {
    expect(tailleAffirmation('Je suis en paix.'), 34.0);
    expect(tailleAffirmation('a' * 33), 34.0);
    expect(tailleAffirmation('a' * 34), 31.0);
    expect(tailleAffirmation('a' * 57), 31.0);
    expect(tailleAffirmation('a' * 58), 27.5);
    expect(tailleAffirmation('a' * 89), 27.5);
    expect(tailleAffirmation('a' * 90), 24.0);
    expect(tailleAffirmation('a' * 300), 24.0);
  });

  test('chaque catégorie a son fond et son icône du capybara', () {
    for (final id in [
      ...kCategories.map((c) => cleCategorie(c.category)),
      'favoris'
    ]) {
      expect(File('assets/images/capy/categories/fond_$id.webp').existsSync(),
          isTrue,
          reason: 'fond_$id');
      expect(
          File('assets/images/capy/icones/cat_$id.webp').existsSync(), isTrue,
          reason: 'cat_$id');
    }
  });

  test('une seule catégorie gratuite, celle choisie par défaut', () {
    final gratuites = kCategories.where((c) => !c.premium).toList();
    expect(gratuites.map((c) => c.category), kDefaultCategories);
  });

  test('Phil’ nage dans les deux paysages au bord de l’eau', () {
    final catalogue = LandscapeCatalog.parse(
        jsonDecode(File('assets/jsons/phil_paysages.json').readAsStringSync())
            as Map<String, dynamic>);
    expect(catalogue.all.map((l) => l.id), containsAll(['mer', 'lac']));
    for (final l in catalogue.all) {
      expect(l.day.night, isFalse, reason: l.id);
      expect(l.night.night, isTrue, reason: l.id);
    }
  });
}
