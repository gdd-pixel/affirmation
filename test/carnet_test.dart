import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/carnet/carnet_elements.dart';
import 'package:phil_o/carnet/carnet_lessons.dart';
import 'package:phil_o/carnet/carnet_cover.dart';
import 'package:phil_o/carnet/carnet_motion.dart';
import 'package:phil_o/carnet/carnet_page.dart';
import 'package:phil_o/carnet/carnet_seal.dart';
import 'package:phil_o/carnet/carnet_model.dart';
import 'package:phil_o/carnet/carnet_store.dart';
import 'package:phil_o/carnet/carnet_theme.dart';
import 'package:phil_o/swipe_page_own/manifest_learn.dart';

void main() {
  final catalog = CarnetCatalog.parse(
      File('assets/jsons/phil_carnet.json').readAsStringSync());

  test('le catalogue du carnet est complet et toutes ses images existent', () {
    expect(catalog.carnets.length, 5);
    expect(catalog.fonds.length, 6);
    expect(catalog.carnet(null).id, 'cobalt');
    expect(catalog.fond('inconnu').id, 'rose');
    expect(catalog.herbier.length, 5);
    for (final image in catalog.images.values) {
      expect(File(image.path).existsSync(), isTrue, reason: image.path);
    }
    for (final d in catalog.dorures) {
      expect(catalog.images.containsKey('dorure_$d'), isTrue);
    }
    for (final t in [...catalog.stampsStart, ...catalog.stampsToEarn]) {
      expect(catalog.images.containsKey('timbre_$t'), isTrue);
    }
    for (final kind in CarnetKind.values) {
      expect(catalog.images.containsKey(kind.plant), isTrue);
    }
  });

  test('capybara : l’emblème, le sceau et tous les timbres, plus d’ourson', () {
    const capy = 'assets/images/capy/';
    expect(catalog.image('dorure_phil').path, '${capy}embleme.webp');
    expect(catalog.image('sceau_3_relief').path, '${capy}embleme.webp');
    for (final t in [...catalog.stampsStart, ...catalog.stampsToEarn]) {
      expect(catalog.image('timbre_$t').path, startsWith(capy), reason: t);
    }
    // Chaque dorure a sa taille sur la couverture.
    for (final d in catalog.dorures) {
      expect(CarnetDorure.taille(d).width, greaterThan(20.0), reason: d);
    }
  });

  test('carnet et fond se mélangent librement', () {
    for (final c in catalog.carnets) {
      for (final f in catalog.fonds) {
        final look =
            CarnetLook(catalog, catalog.carnet(c.id), catalog.fond(f.id));
        expect(look.carnet.id, c.id);
        expect(look.fond.id, f.id);
      }
    }
  });

  test('un ancien écrit se lit sans rien réécrire', () {
    final old = CarnetPage.fromData('a', {
      'text': 'Je suis capable.',
      'title': 'Mon titre',
      'createdAt': DateTime(2025, 3, 1),
    });
    expect(old.legacy, isTrue);
    expect(old.kind, CarnetKind.manifestation);
    expect(old.title, 'Mon titre');
    expect(old.elements, isEmpty);
    // Type inconnu (version plus récente) : pas de plantage.
    final unknown = CarnetPage.fromData('b', {'kind': 'futur', 'text': 'x'});
    expect(unknown.kind, CarnetKind.manifestation);
  });

  test('un ressenti ne va jamais dans le widget', () {
    expect(CarnetPage.showInWidget({'kind': 'ressenti', 'text': 'intime'}),
        isFalse);
    expect(CarnetPage.showInWidget({'kind': 'gratitude', 'text': 'merci'}),
        isFalse);
    expect(CarnetPage.showInWidget({'kind': 'libre', 'text': ''}), isFalse);
    expect(
        CarnetPage.showInWidget({'kind': 'libre', 'text': 'un rêve'}), isTrue);
    expect(CarnetPage.showInWidget({'kind': 'manifestation', 'text': 'x'}),
        isTrue);
    expect(CarnetPage.showInWidget({'text': 'ancien'}), isTrue);
  });

  test('une page garde ses éléments et son brouillon', () {
    final page = CarnetPage(
      kind: CarnetKind.libre,
      createdAt: DateTime(2026, 12, 26),
      text: 'Cet été',
      paper: 'points',
      elements: const [
        CarnetElement(
            id: 'e1',
            type: CarnetElementType.sticker,
            ref: 'herbier_lavande',
            x: 100,
            y: 200,
            rotation: 0.2,
            scale: 1.4),
      ],
    );
    final back = CarnetPage.fromDraft(page.toDraft());
    expect(back.id, isNull);
    expect(back.kind, CarnetKind.libre);
    expect(back.paper, 'points');
    expect(back.elements.single.ref, 'herbier_lavande');
    expect(back.elements.single.scale, 1.4);
    expect(back.createdAt, DateTime(2026, 12, 26));
    // Échelle bornée de 0,4 à 2,5.
    expect(page.elements.single.copyWith(scale: 9).scale, 2.5);
    expect(page.elements.single.copyWith(scale: 0.1).scale, 0.4);
  });

  test('timbres : 4 au départ, un toutes les 3 pages, un par rêve arrivé',
      () async {
    final store = MemoryCarnetStore();
    expect(store.stamps(catalog), catalog.stampsStart);
    for (var i = 0; i < 3; i++) {
      await store.save(CarnetPage(kind: CarnetKind.gratitude, text: 'p$i'));
    }
    expect(store.stamps(catalog).length, 5);
    // Supprimer une page ne retire pas le timbre gagné.
    final pages = store.current;
    await store.delete(pages.first);
    expect(store.stamps(catalog).length, 5);
    // Un rêve arrivé, compté une seule fois.
    await store.countArrival(pages.last);
    await store.countArrival(pages.last);
    expect(store.stamps(catalog).length, 6);
    // Jamais plus que la liste à gagner.
    store.debugPagesKept = 300;
    expect(store.stamps(catalog).length,
        catalog.stampsStart.length + catalog.stampsToEarn.length);
    expect(store.stampsLeft(catalog), isEmpty);
  });

  test('missions : « Créer une intention » seulement si tout est rempli', () {
    const base = CarnetPage(kind: CarnetKind.manifestation, text: 'un rêve');
    expect(base.practiceComplete, isFalse);
    expect(base.copyWith(feeling: 'libre', step: 'appeler').practiceComplete,
        isTrue);
    expect(
        const CarnetPage(
                kind: CarnetKind.libre, text: 'a', feeling: 'b', step: 'c')
            .practiceComplete,
        isFalse);
  });

  test('dates du carnet', () {
    expect(carnetDate(DateTime(DateTime.now().year, 12, 1)), '1er décembre');
    expect(carnetDate(DateTime(DateTime.now().year, 12, 26)), '26 décembre');
  });

  test('pas de mot seul sur la dernière ligne', () {
    const style = TextStyle(fontSize: 10.0);
    // Le test utilise une police carrée : 10 par lettre.
    const text = 'aaaa bbbb cccc';
    final out = noOrphan(text, style, 100.0);
    expect(out, 'aaaa bbbb\u00A0cccc');
    expect(noOrphan('aaaa bbbb', style, 200.0), 'aaaa bbbb');
  });

  test('une photo garde ses proportions, un élément reste dans la page', () {
    expect(photoRatio('abc_1200x1600.jpg'), closeTo(0.75, 0.001));
    expect(photoRatio('abc_4000x500.jpg'), 1.6);
    expect(photoRatio('ancien.jpg'), 0.8);
    const e = CarnetElement(
        id: 'a',
        type: CarnetElementType.sticker,
        ref: 'herbier_cosmos',
        x: -80,
        y: 900);
    final kept = keepInPage(e);
    expect(kept.x, 0);
    expect(kept.y, kPageHeight);
    expect(e.copyWith(scale: 9).scale, CarnetElement.maxScale);
    expect(e.copyWith(scale: 0.1).scale, CarnetElement.minScale);
  });

  testWidgets('déplacer et enlever un élément de la page', (tester) async {
    final look = CarnetLook(catalog, catalog.carnet(null), catalog.fond(null));
    var element = const CarnetElement(
        id: 'a',
        type: CarnetElementType.timbre,
        ref: 'timbre_calme',
        x: 170,
        y: 300);
    String? removed;
    String? selected;
    Future<void> pump() => tester.pumpWidget(MaterialApp(
          home: Center(
            child: SizedBox(
              width: kPageWidth,
              height: kPageHeight,
              child: CarnetElementsLayer(
                elements: [element],
                look: look,
                selected: selected,
                onSelect: (id) => selected = id,
                onChange: (e) => element = e,
                onRemove: (id) => removed = id,
                onReorder: (_) {},
              ),
            ),
          ),
        ));
    await pump();
    final start = tester.getCenter(find.bySemanticsLabel('Timbre'));
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(30, 20));
    await gesture.up();
    expect(selected, 'a');
    expect(element.x, greaterThan(185));
    expect(element.y, greaterThan(305));
    await pump();
    await tester.tap(find.bySemanticsLabel('Enlever'));
    expect(removed, 'a');
  });

  test(
      'le mot de Phil\' : les 4 leçons, mêmes textes, sur une ou plusieurs pages',
      () {
    final pages = lessonPages();
    expect(pages.where((p) => p.first).length, kManifestLessons.length);
    for (final lesson in kManifestLessons) {
      final mine = pages.where((p) => p.lesson.id == lesson.id).toList();
      expect(mine.first.first, isTrue);
      expect(mine.last.last, isTrue);
      expect(kLessonEnds.containsKey(lesson.id), isTrue);
      final texts = [
        for (final p in mine)
          for (final b in p.blocks) b.$2
      ];
      expect(texts.length, lesson.sections.length * 2);
    }
  });

  test('c\'est arrivé : la phrase, et un rêve compte une seule fois', () async {
    final now = DateTime(2026, 12, 26, 20);
    final page = CarnetPage(
        kind: CarnetKind.manifestation, createdAt: DateTime(2026, 10, 9, 8));
    expect(ArrivedSheet.message(page, stamp: true, now: now),
        'Tu l’avais écrit il y a 78 jours. Le sceau marque la page, et tu gagnes un nouveau timbre.');
    expect(
        ArrivedSheet.message(page.copyWith(createdAt: DateTime(2026, 12, 25)),
            stamp: false, now: now),
        'Tu l’avais écrit il y a peu. Le sceau marque la page.');
    expect(CarnetKind.gratitude.canArrive, isFalse);
    expect(CarnetKind.libre.canArrive, isTrue);

    final store = MemoryCarnetStore();
    CarnetStore.instance = store;
    final saved = await store.save(page.copyWith(arrivedAt: now));
    await carnetCountArrival(saved);
    final stamps = store.stamps(catalog).length;
    // Sceau retiré puis reposé : pas de deuxième timbre.
    await store.save(saved.copyWith(clearArrived: true));
    await carnetCountArrival(saved);
    expect(store.arrivedCount, 1);
    expect(store.stamps(catalog).length, stamps);
  });

  testWidgets('le sceau tombe une seule fois, puis reste posé',
      (tester) async {
    var impacts = 0;
    var done = 0;
    var shake = 0;
    late StateSetter setOuter;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(builder: (context, setState) {
        setOuter = setState;
        return PageShake(
          shakeKey: shake == 0 ? null : shake,
          child: Center(
            child: SealDrop(
              color: Colors.amber,
              // À l'impact, la page tremble : la secousse ne doit pas
              // relancer la chute.
              onImpact: () {
                impacts++;
                setOuter(() => shake++);
              },
              onDone: () => done++,
              child: const SizedBox(width: 50, height: 50),
            ),
          ),
        );
      }),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(impacts, 1);
    expect(done, 1);
    expect(shake, 1);
  });
}
