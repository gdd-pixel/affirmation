import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:phil_o/backend/daily_missions.dart';
import 'package:phil_o/components/accueil_v2/home_v2_style.dart';
import 'package:phil_o/components/capy/capy_donnees.dart';
import 'package:phil_o/components/capy/capy_tenue.dart';
import 'package:phil_o/components/capy/mission_faite.dart';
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

  test('accueil : missions, libellés et pièces de phil_app.json', () {
    final missions = (app['missions'] as Map).cast<String, dynamic>();
    expect(
        DailyMission.values.map((m) => m.name).toSet(), missions.keys.toSet());
    for (final m in DailyMission.values) {
      final d = missions[m.name] as List;
      expect(m.title, d[0], reason: m.name);
      expect(m.shortTitle, d[1], reason: m.name);
      expect(m.points, d[2], reason: m.name);
      expect(m.target, d[3], reason: m.name);
      expect(
          File('assets/images/capy/icones/${d[4]}.webp').existsSync(), isTrue,
          reason: m.name);
    }
    // Chaque journée du programme rapporte 50 pièces.
    for (final jour in kWeeklyMissions) {
      expect(jour.fold(0, (s, m) => s + m.points), 50);
    }
  });

  test('accueil : l’humeur et la jauge suivent les missions', () {
    expect(JourneeDePhil.total, 4);
    expect([
      for (var n = 0; n <= 4; n++) JourneeDePhil.humeur(n)
    ], [
      PhilHumeur.triste,
      PhilHumeur.ronchon,
      PhilHumeur.content,
      PhilHumeur.joyeux,
      PhilHumeur.auxAnges,
    ]);
    expect([for (var n = 0; n <= 4; n++) JourneeDePhil.jauge(n)],
        [0.08, 0.32, 0.56, 0.80, 1.0]);
    for (var i = 0; i < 5; i++) {
      expect(File(JourneeDePhil.visage(i)).existsSync(), isTrue);
    }
  });

  test('accueil : les lieux ont les couleurs et les images livrées', () {
    final lieux = (app['lieux'] as Map).cast<String, dynamic>();
    expect(HomeDecor.values.map((d) => d.name).toSet(), lieux.keys.toSet());
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    for (final d in HomeDecor.values) {
      final l = lieux[d.name] as Map;
      final c = l['couleurs'] as Map;
      expect(d.nom, l['nom']);
      expect(hex(d.ground), c['s'], reason: d.name);
      expect(hex(d.plus), c['s2'], reason: d.name);
      expect(hex(d.nav), c['nav'], reason: d.name);
      expect(File(d.image).existsSync(), isTrue, reason: d.image);
      if (d.devant != null) expect(File(d.devant!).existsSync(), isTrue);
    }
    final vivant = (jsonDecode(
            File('assets/jsons/phil_decor_vivant.json').readAsStringSync())
        as Map)['decors'] as Map;
    for (final d in HomeDecor.values.where((d) => d.vivant)) {
      for (final m in (vivant[d.name] as Map)['morceaux'] as List) {
        expect(
            File('assets/images/accueil_v2/vivant/${(m as Map)['image']}')
                .existsSync(),
            isTrue);
      }
    }
  });

  test('vêtements achetés avec l’ourson : chacun garde un équivalent', () {
    final boutique =
        jsonDecode(File('assets/jsons/phil_boutique.json').readAsStringSync())
            as Map<String, dynamic>;
    for (final v in boutique['vetements'] as List) {
      final id = (v as Map)['id'] as String;
      final a = articleCapy('$id:rouge');
      expect(a, isNotNull, reason: id);
      expect(kPhilTenues[a!.$1], contains(a.$2), reason: id);
    }
    expect(
        tenueDe({
          'tete': 'bonnet:rouge',
          'cou': 'echar:bleu',
          'corps': 'cape:noir'
        }),
        const PhilTenue(chapeau: 'bonnet', cou: 'echarpe', dos: 'cape'));
    expect(tenueDe({'chapeau': 'chapeau:casque', 'haut': 'haut:pyjama'}),
        const PhilTenue(chapeau: 'casque', haut: 'pyjama'));
    expect(tenueDe({'tete': 'inconnu:rouge'}), PhilTenue.rien);
  });

  test('textes : accords et espaces insécables', () {
    expect(accordCapy('Tu es {prêt|prête} ?', genre: 'femme'),
        'Tu es prête\u00a0?');
    expect(accordCapy('Tu es {prêt|prête} ?', genre: 'homme'),
        'Tu es prêt\u00a0?');
    expect(accordCapy('{serein|sereine}', genre: 'autre'), 'serein·e');
    expect(accordCapy('{heureux|heureuse}', genre: null), 'heureux·se');
    expect(accordCapy('Encore, encore !', genre: 'femme'),
        'Encore, encore\u00a0!');
  });
}
