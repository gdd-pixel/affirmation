import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/backend/phil_serie.dart';
import 'package:phil_o/components/capy/capy_donnees.dart';
import 'package:phil_o/components/capy/capy_tenue.dart';
import 'package:phil_o/components/capy/phil.dart';

void main() {
  final lundi = DateTime(2026, 12, 28, 9);
  DateTime jour(int n) => lundi.add(Duration(days: n));

  test('une mission par jour fait avancer la série', () {
    var e = const SerieEtat().avance(jour(0))!;
    expect(e.serie, 1);
    expect(e.record, 1);
    expect(e.faitLe(jour(0)), isTrue);
    // Une deuxième mission le même jour ne compte pas.
    expect(e.avance(jour(0).add(const Duration(hours: 8))), isNull);
    e = e.avance(jour(1))!;
    expect(e.serie, 2);
    expect(e.etat(jour(0)), JourSerie.fait);
    expect(e.etat(jour(1)), JourSerie.fait);
    expect(e.repos, kReposDepart);
  });

  test('un jour raté prend un jour de repos, tout seul', () {
    final e = const SerieEtat().avance(jour(0))!.avance(jour(2))!;
    expect(e.serie, 2);
    expect(e.repos, 0);
    expect(e.etat(jour(1)), JourSerie.repos);
    // Sans mission : le repos est déjà pris à l'ouverture de l'app.
    final ouvert = const SerieEtat().avance(jour(0))!.rattrape(jour(2));
    expect(ouvert.serie, 1);
    expect(ouvert.repos, 0);
    expect(ouvert.dernier, jourDe(jour(1)));
    expect(ouvert.rattrape(jour(2)), ouvert);
    expect(ouvert.avance(jour(2))!.serie, 2);
  });

  test('sans jour de repos, la série repart de zéro et garde son record', () {
    var e = const SerieEtat();
    for (var i = 0; i < 5; i++) {
      e = e.avance(jour(i))!;
    }
    expect(e.serie, 5);
    // Deux jours ratés pour un seul jour de repos.
    final casse = e.rattrape(jour(7));
    expect(casse.serie, 0);
    expect(casse.record, 5);
    expect(casse.repos, 1);
    final repart = e.avance(jour(7))!;
    expect(repart.serie, 1);
    expect(repart.record, 5);
    // Avec deux jours de repos, elle tient.
    final protege = e.copie(reposAchetes: 1).avance(jour(7))!;
    expect(protege.serie, 6);
    expect(protege.repos, 0);
  });

  test('jours de repos : 1 au départ, 2 au plus', () {
    expect(const SerieEtat().repos, 1);
    expect(const SerieEtat(reposAchetes: 1).repos, 2);
    expect(const SerieEtat(reposAchetes: 5).repos, kReposMax);
    expect(const SerieEtat(reposUtilises: 3).repos, 0);
  });

  test('utilisateur actuel : sa série et son record sont repris', () {
    final ancien = SerieEtat.deUser({
      'currentstreak': 9,
      'beststreak': 21,
      'lastCheckinDate': Timestamp.fromDate(jour(-1)),
    });
    expect(ancien.serie, 9);
    expect(ancien.record, 21);
    expect(ancien.repos, 1);
    final e = const SerieEtat().reunit(ancien).rattrape(jour(0));
    expect(e.serie, 9);
    expect(e.avance(jour(0))!.serie, 10);
    // Les cadeaux déjà mérités arrivent l'un après l'autre.
    expect(e.palierAOffrir([3, 7, 14]), 3);
    expect(e.copie(paliers: {3}).palierAOffrir([3, 7, 14]), 7);
    expect(e.copie(paliers: {3, 7}).palierAOffrir([3, 7, 14]), isNull);
    // Les champs d'avant restent ceux de Firestore.
    final champs = e.avance(jour(0))!.versUser();
    expect(champs['currentstreak'], 10);
    expect(champs['beststreak'], 21);
    expect(jourDe((champs['lastCheckinDate'] as Timestamp).toDate()),
        jourDe(jour(0)));
  });

  test('compte tout neuf : la série commence à la première mission', () {
    // L'ancien onboarding écrivait « 1 » sans date.
    final neuf = const SerieEtat()
        .reunit(SerieEtat.deUser({'currentstreak': 1}))
        .rattrape(jour(0));
    expect(neuf.serie, 0);
    expect(neuf.avance(jour(0))!.serie, 1);
  });

  test('téléphone et Firestore réunis : le plus récent, rien de perdu', () {
    final tel = SerieEtat(
      serie: 4,
      record: 4,
      dernier: jourDe(jour(0)),
      reposUtilises: 1,
      paliers: const {3},
      jours: {cleJour(jour(0)): JourSerie.fait},
    );
    final distant = SerieEtat(
      serie: 3,
      record: 8,
      dernier: jourDe(jour(-1)),
      reposAchetes: 1,
      paliers: const {7},
      jours: {cleJour(jour(-1)): JourSerie.fait},
    );
    for (final e in [tel.reunit(distant), distant.reunit(tel)]) {
      expect(e.serie, 4);
      expect(e.dernier, jourDe(jour(0)));
      expect(e.record, 8);
      expect(e.reposAchetes, 1);
      expect(e.reposUtilises, 1);
      expect(e.paliers, {3, 7});
      expect(e.jours.length, 2);
    }
  });

  test('gardée sur le téléphone puis relue', () {
    final e = const SerieEtat(reposAchetes: 1)
        .avance(jour(0))!
        .avance(jour(2))!
        .copie(paliers: {3});
    expect(SerieEtat.deJson(jsonDecode(jsonEncode(e.versJson()))), e);
  });

  test('paliers : ceux de phil_app.json, avec leur vignette', () {
    PhilApp.j = jsonDecode(File('assets/jsons/phil_app.json').readAsStringSync())
        as Map<String, dynamic>;
    final paliers = PhilApp.paliers;
    expect(paliers.map((p) => p.jours), [3, 7, 14, 30, 60, 100]);
    for (final p in paliers) {
      expect(kPhilTenues[p.emplacement], contains(p.article), reason: p.nom);
      expect(articleCapy('${p.emplacement}:${p.article}'),
          (p.emplacement, p.article));
      expect(File(p.image).existsSync(), isTrue, reason: p.image);
      expect(p.pieces, greaterThan(0));
    }
  });
}
