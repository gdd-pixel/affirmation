import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/backend/phil_coins.dart';
import 'package:phil_o/backend/phil_shop.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Pièces : fusion téléphone / Firestore', () {
    test('les pièces dépensées ne reviennent jamais', () {
      // Le téléphone a gagné 170 et dépensé 120 ; Firestore, en retard, a
      // encore 170 gagnées et rien de dépensé.
      const phone = CoinCounters(170, 120);
      const cloud = CoinCounters(170, 0);
      expect(phone.merge(cloud).balance, 50);
      expect(cloud.merge(phone).balance, 50);
    });

    test('un gain pas encore envoyé n\'est pas perdu', () {
      const phone = CoinCounters(220, 120);
      const cloud = CoinCounters(170, 120);
      expect(phone.merge(cloud), const CoinCounters(220, 120));
    });

    test('l\'ancien solde devient le total gagné de départ', () {
      expect(CoinCounters.fromUser({'coins': 90}), const CoinCounters(90, 0));
      expect(
          CoinCounters.fromUser(
              {'coins': 10, 'coinsEarned': 200, 'coinsSpent': 190}),
          const CoinCounters(200, 190));
      expect(CoinCounters.fromUser({}), const CoinCounters(0, 0));
    });

    test('fusionner plusieurs fois ne change rien', () {
      const a = CoinCounters(300, 45);
      const b = CoinCounters(250, 120);
      final m = a.merge(b);
      expect(m.merge(a).merge(b), m);
      expect(m.balance, 180);
    });
  });

  group('Boutique', () {
    late ShopCatalog catalog;

    setUpAll(() {
      catalog = ShopCatalog.parse(
          jsonDecode(File('assets/jsons/phil_boutique.json').readAsStringSync())
              as Map<String, dynamic>);
    });

    test('catalogue complet lu depuis le fichier de Studio', () {
      expect(catalog.vetements, hasLength(12));
      expect(catalog.tenues, hasLength(3));
      expect(catalog.meubles, hasLength(10));
      expect(catalog.base.keys.toSet(), {'lit', 'coin', 'tapis', 'mur'});
      for (final item in [...catalog.vetements, ...catalog.meubles]) {
        expect(item.couleurs, hasLength(6), reason: item.id);
      }
      // Toutes les images citées existent.
      for (final item in [
        ...catalog.vetements,
        ...catalog.tenues,
        ...catalog.meubles
      ]) {
        for (final c in item.couleurs) {
          for (final path in [
            c.vignette,
            ...c.calques.values,
            if (c.image != null) c.image!
          ]) {
            expect(File(path).existsSync(), isTrue, reason: path);
          }
          for (final p in c.pieces.entries) {
            expect(catalog.item(p.key)?.color(p.value), isNotNull,
                reason: '${item.id} ${p.key} ${p.value}');
          }
        }
      }
    });

    test('état : possédés réunis, porté pris du plus récent', () {
      const a = ShopState(
          owned: {'pull:rose'}, worn: {'corps': 'pull:rose'}, updatedAt: 5);
      const b = ShopState(owned: {'fleur:jaune'}, worn: {}, updatedAt: 2);
      final m = a.merge(b);
      expect(m.owned, {'pull:rose', 'fleur:jaune'});
      expect(m.worn, {'corps': 'pull:rose'});
      expect(ShopState.fromJson(jsonDecode(jsonEncode(m.toJson()))), m);
    });

    test('acheter : pièces dépensées, article porté, pas deux fois', () async {
      SharedPreferences.setMockInitialValues({'phil_coins_earned': 170});
      final shop = PhilShop.instance;
      await PhilCoins.instance.load();
      await shop.load();
      final pull = catalog.item('pull')!;
      final rose = pull.color('rose')!;

      // Double toucher : un seul achat.
      final results =
          await Future.wait([shop.buy(pull, rose), shop.buy(pull, rose)]);
      expect(results.where((r) => r), hasLength(1));
      expect(PhilCoins.instance.balance, 50);
      expect(shop.owns(pull, rose), isTrue);
      expect(shop.isUsed(pull, rose), isTrue);
      expect(shop.ownsAny(pull), isTrue);

      // Déjà possédé : rien.
      expect(await shop.buy(pull, rose), isFalse);
      expect(PhilCoins.instance.balance, 50);

      // Pas assez de pièces.
      final cour = catalog.item('cour')!;
      expect(await shop.buy(cour, cour.couleurs.first), isFalse);
      expect(PhilCoins.instance.balance, 50);

      // Enlever puis remettre.
      await shop.remove(pull, rose);
      expect(shop.isUsed(pull, rose), isFalse);
      await shop.use(pull, rose);
      expect(shop.layersFor(shop.state.worn).keys,
          containsAll(['corps', 'manche_gauche', 'manche_droite']));

      // Gardé sur le téléphone.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('phil_coins_spent'), 120);
      expect(
          ShopState.fromJson(jsonDecode(prefs.getString('phil_shop')!)).owned,
          contains('pull:rose'));
    });

    test('tenue : donne ses pièces, meuble : remet celui de base', () async {
      SharedPreferences.setMockInitialValues({'phil_coins_earned': 1000});
      final shop = PhilShop.instance;
      // ignore: invalid_use_of_visible_for_testing_member
      shop.debugSetState(const ShopState());
      // ignore: invalid_use_of_visible_for_testing_member
      PhilCoins.instance.debugSetBalance(1000);
      final hiver = catalog.item('hiver')!;
      final c1 = hiver.couleurs.first;
      expect(await shop.buy(hiver, c1), isTrue);
      expect(shop.owns(hiver, c1), isTrue);
      expect(
          shop.owns(
              catalog.item('pull')!, catalog.item('pull')!.color('rouge')!),
          isTrue);
      expect(shop.isUsed(hiver, c1), isTrue);
      expect(shop.state.worn['tete'], 'bonnet:orange');

      final lit = catalog.item('litnuage')!;
      final rose = lit.color('rose')!;
      expect(shop.roomWith(null, null).map((p) => p.slot),
          ['mur', 'coin', 'lit', 'tapis']);
      expect(await shop.buy(lit, rose), isTrue);
      expect(shop.roomWith(null, null).firstWhere((p) => p.slot == 'lit').image,
          rose.image);
      await shop.remove(lit, rose);
      expect(shop.roomWith(null, null).firstWhere((p) => p.slot == 'lit').image,
          catalog.base['lit']!.image);
    });
  });
}
