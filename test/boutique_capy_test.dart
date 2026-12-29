import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/backend/phil_prix.dart';
import 'package:phil_o/backend/phil_shop.dart';
import 'package:phil_o/components/accueil_v2/home_v2_style.dart';
import 'package:phil_o/components/capy/boutique.dart';
import 'package:phil_o/components/capy/capy_donnees.dart';
import 'package:phil_o/components/capy/capy_tenue.dart';
import 'package:phil_o/components/capy/phil.dart';

void main() {
  final app = jsonDecode(File('assets/jsons/phil_app.json').readAsStringSync())
      as Map<String, dynamic>;
  final boutique =
      jsonDecode(File('assets/jsons/phil_boutique.json').readAsStringSync())
          as Map<String, dynamic>;
  final catalogue = ShopCatalog.parse(boutique);

  setUp(() {
    PhilApp.j = app;
    // ignore: invalid_use_of_visible_for_testing_member
    PhilShop.instance.debugSetState(const ShopState());
  });

  void etat(ShopState s) {
    // ignore: invalid_use_of_visible_for_testing_member
    PhilShop.instance.debugSetState(s);
  }

  test('chaque article de la boutique a un prix et une image', () {
    final articles = (app['articles'] as Map).cast<String, dynamic>();
    for (final rayon in articles.entries) {
      expect(kRayonsVetements.keys, contains(rayon.key));
      for (final id in (rayon.value as Map).keys) {
        expect(PhilPrix.vetement(rayon.key, '$id'), greaterThan(0),
            reason: '${rayon.key}:$id');
        expect(kPhilTenues[rayon.key], contains(id));
        expect(File('assets/images/capy/b_${rayon.key}_$id.webp').existsSync(),
            isTrue,
            reason: '${rayon.key}:$id');
      }
    }
    for (final t in CapyCatalogue.tenues) {
      expect(File(t.image).existsSync(), isTrue, reason: t.id);
      for (final p in t.pieces) {
        expect(PhilPrix.vetement(p.$1, p.$2), greaterThan(0), reason: t.id);
      }
    }
    for (final lieu in HomeDecor.values) {
      expect(PhilPrix.lieux.containsKey(lieu.name), isTrue, reason: lieu.name);
    }
    expect(PhilPrix.lieux['cabane'], 0);
    for (final m in catalogue.meubles) {
      expect(PhilPrix.meubles[m.id], greaterThan(0), reason: m.id);
      expect(kRayonsMeubles.keys, contains(m.emplacement));
      for (final c in m.couleurs) {
        expect(kCouleursMeubles.containsKey(c.id), isTrue,
            reason: '${m.id}:${c.id}');
        expect(File(c.vignette).existsSync(), isTrue, reason: c.vignette);
      }
    }
  });

  test('les rayons vont du moins cher au plus cher', () {
    for (final rayon in kRayonsVetements.keys) {
      final prix = [for (final a in CapyCatalogue.rayon(rayon)) a.prix];
      expect(prix, isNotEmpty, reason: rayon);
      expect(prix, [...prix]..sort(), reason: rayon);
    }
    expect(CapyCatalogue.rayon('chapeau').first.nom, 'Bandeau');
    expect(CapyCatalogue.rayon('chapeau').last.nom, 'Couronne');
  });

  test('une tenue complète : 15 % de moins, arrondi à 5, sans ce qu’on a', () {
    final hiver = CapyCatalogue.tenue('hiver')!;
    final plein =
        hiver.pieces.fold<int>(0, (s, p) => s + PhilPrix.vetement(p.$1, p.$2));
    expect(hiver.plein, plein);
    expect(hiver.prix, (plein * 0.85 / 5).round() * 5);
    // Captures du prototype, avec les prix proposés par Studio.
    expect(hiver.prix, 200);
    expect(CapyCatalogue.tenue('nuit')!.prix, 195);
    expect(CapyCatalogue.tenue('vacances')!.prix, 115);
    // Le bonnet déjà acheté (avec l'ourson) n'est pas payé deux fois.
    etat(const ShopState(owned: {'bonnet:rouge'}));
    final reste = PhilPrix.vetement('cou', 'echarpe') +
        PhilPrix.vetement('haut', 'tricot');
    expect(hiver.prix, (reste * 0.85 / 5).round() * 5);
    // Tout est acheté : plus rien à payer.
    etat(
        const ShopState(owned: {'bonnet:rouge', 'cou:echarpe', 'haut:tricot'}));
    expect(hiver.prix, 0);
  });

  test('porter : le nouvel article remplace l’ancien au même endroit', () {
    etat(const ShopState(
      owned: {'bonnet:rouge', 'rondes:noir'},
      worn: {'tete': 'bonnet:rouge', 'visage': 'rondes:noir'},
    ));
    expect(porteArticleCapy('chapeau', 'bonnet'), isTrue);
    final avec = porteAvec([('chapeau', 'paille')]);
    expect(avec, {'visage': 'rondes:noir', 'chapeau': 'chapeau:paille'});
    expect(tenueDe(avec).chapeau, 'paille');
    expect(tenueDe(avec).lunettes, 'rondes');
    expect(porteSans(['lunettes']), {'tete': 'bonnet:rouge'});
  });

  test(
      'lieux et meubles : la cabane est offerte, un meuble vaut pour '
      'toutes ses couleurs', () {
    expect(possedeLieu('cabane'), isTrue);
    expect(possedeLieu('plage'), isFalse);
    expect(possedeMeuble('monstera'), isFalse);
    etat(const ShopState(
      owned: {'lieu:plage', 'monstera:corail'},
      room: {'coin': 'monstera:bleu'},
      lieu: 'plage',
    ));
    expect(possedeLieu('plage'), isTrue);
    expect(possedeMeuble('monstera'), isTrue);
    expect(couleurInstallee('monstera', 'coin'), 'bleu');
    expect(couleurInstallee('biblio', 'coin'), isNull);
    // Un lieu acheté n'est pas pris pour un vêtement.
    expect(articleCapy('lieu:plage'), isNull);
    expect(tenueDe(const {'x': 'lieu:plage'}), PhilTenue.rien);
  });

  test('le lieu est gardé, réuni par le plus récent, cabane par défaut', () {
    const a = ShopState(owned: {'lieu:plage'}, lieu: 'plage', updatedAt: 20);
    const b = ShopState(owned: {'lieu:lac'}, lieu: 'lac', updatedAt: 10);
    expect(ShopState.fromJson(jsonDecode(jsonEncode(a.toJson()))), a);
    expect(a.merge(b).lieu, 'plage');
    expect(b.merge(a).lieu, 'plage');
    expect(a.merge(b).owned, {'lieu:plage', 'lieu:lac'});
    // Un compte d'avant les lieux.
    expect(ShopState.fromJson(const {'owned': [], 'worn': {}, 'room': {}}).lieu,
        'cabane');
  });
}
