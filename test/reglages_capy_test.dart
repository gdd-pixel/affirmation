import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/components/capy/capy_sons.dart';
import 'package:phil_o/components/capy/premium.dart';
import 'package:phil_o/components/capy/reglages.dart';
import 'package:phil_o/components/onboarding_paywall.dart';

/// Un téléphone de 390 × 844, comme le prototype.
void _telephone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390.0, 844.0);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  // La vraie police : les lignes prennent la même place que dans l'app.
  setUpAll(() async {
    final police = File('assets/fonts/Rubik-VF.ttf').readAsBytesSync();
    await (FontLoader('RubikCapy')
          ..addFont(Future.value(ByteData.view(police.buffer))))
        .load();
  });

  setUp(() {
    PhilSons.sons.value = false;
    PhilSons.vibrations.value = false;
  });

  testWidgets('pratique du jour : chaque ligne dit où aller', (tester) async {
    _telephone(tester);
    const lignes = {
      'Lire quelques affirmations': kReglagesLire,
      'Respirer avec Phil’': kReglagesRespirer,
      'Écrire une page': kReglagesEcrire,
      'Un mot de Phil’': kReglagesMot,
    };
    for (final ligne in lignes.entries) {
      String? resultat;
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(ligne.key),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              resultat = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                      builder: (_) => const PratiqueDuJourEcran()));
            },
            child: const Text('ouvrir'),
          ),
        ),
      ));
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      expect(find.text('Dix minutes pour toi'), findsOneWidget);
      await tester.tap(find.text(ligne.key));
      await tester.pumpAndSettle();
      expect(resultat, ligne.value, reason: ligne.key);
    }
  });

  testWidgets('Premium : prix, mentions et liens près du bouton',
      (tester) async {
    _telephone(tester);
    final achats = <String>[];
    var cgu = 0, confidentialite = 0;
    await tester.pumpWidget(MaterialApp(
      home: CapyPaywall(
        onPurchase: (paquet) async {
          achats.add(paquet);
          return false;
        },
        links: PaywallLinks(
          onRestore: () {},
          onTerms: () => cgu++,
          onPrivacy: () => confidentialite++,
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    final annuel = paywallPlan(kAnnualPackage)!;
    final hebdo = paywallPlan(kWeeklyPackage)!;
    final prixAn = paywallMoney(annuel.price, annuel.currency);

    expect(find.text('Débloque tout Phil’O'), findsOneWidget);
    expect(find.text('Annuel'), findsOneWidget);
    expect(find.text('Hebdomadaire'), findsOneWidget);
    // Le prix de l'offre choisie et la mention d'Apple, au-dessus du bouton.
    expect(find.textContaining('$prixAn par an'), findsWidgets);
    expect(
        find.text('Renouvellement automatique, résiliable à tout moment.'),
        findsOneWidget);
    for (final lien in ['CGU', 'Confidentialité', 'Restaurer']) {
      expect(find.text(lien), findsOneWidget, reason: lien);
    }

    await tester.tap(find.text('Hebdomadaire'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('${hebdo.priceString} par semaine, sans engagement.'),
        findsOneWidget);

    await tester.tap(find.text('CGU'));
    await tester.tap(find.text('Confidentialité'));
    expect((cgu, confidentialite), (1, 1));

    await tester.tap(find.text('Continuer'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(achats, [kWeeklyPackage]);
    // Le suivi part trois secondes plus tard.
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('fin d’essai bloquante : pas de « version gratuite »',
      (tester) async {
    _telephone(tester);
    Widget ecran({required bool bloque}) => MaterialApp(
          key: ValueKey(bloque),
          home: CapyFinEssai(
            trialEnded: true,
            locked: bloque,
            onPurchase: (_) async => false,
            links: PaywallLinks(
                onRestore: () {}, onTerms: () {}, onPrivacy: () {}),
          ),
        );
    await tester.pumpWidget(ecran(bloque: false));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Ton essai gratuit est terminé'), findsOneWidget);
    expect(find.text('Continuer avec Phil’'), findsOneWidget);
    expect(find.text('Rester en version gratuite'), findsOneWidget);

    await tester.pumpWidget(ecran(bloque: true));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Continuer avec Phil’'), findsOneWidget);
    expect(find.text('Rester en version gratuite'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
  });
}
