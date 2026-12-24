import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/categories/categories_mosaic.dart';
import 'package:phil_o/components/category_meta.dart';

void main() {
  final layout = MosaicLayout.parse(jsonDecode(
          File('assets/jsons/phil_categories.json').readAsStringSync())
      as Map<String, dynamic>);

  test('12 cartes : les 11 catégories et les favoris, images présentes', () {
    expect(layout.cards.length, 12);
    expect(layout.cards.where((c) => c.category == null).length, 1);
    final shown = layout.cards.map((c) => c.category).whereType<Object>();
    expect(shown.toSet(), kCategories.map((m) => m.category).toSet());
    for (final card in layout.cards) {
      for (final name in ['fond', 'phil', 'devant']) {
        expect(File(card.layer(name)).existsSync(), isTrue,
            reason: card.layer(name));
      }
    }
  });

  test('les cartes tiennent dans le repère de 358 sans se chevaucher', () {
    for (final a in layout.cards) {
      expect(a.rect.left >= 0 && a.rect.right <= 358, isTrue, reason: a.id);
      expect(a.rect.bottom <= layout.height, isTrue, reason: a.id);
      for (final b in layout.cards) {
        if (identical(a, b)) continue;
        expect(a.rect.overlaps(b.rect), isFalse, reason: '${a.id}/${b.id}');
      }
    }
  });
}
