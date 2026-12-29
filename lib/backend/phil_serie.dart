import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/phil_prix.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// La série de jours du capybara (`docs/phil/app/FICHE.md`, point 4, et
/// `avanceSerie` dans `prototype/maison.js`) :
///
/// - un jour compte dès la première mission accomplie (avant : dès la
///   visite) ;
/// - un jour raté est couvert tout seul par un jour de repos, s'il en reste ;
/// - 1 jour de repos au départ, 2 au plus, 60 pièces l'un.
///
/// Rien ne change dans Firestore pour les utilisateurs actuels : la série
/// reste dans `users.currentstreak`, le record dans `users.beststreak`, le
/// dernier jour compté dans `users.lastCheckinDate`, et les jours dans
/// `users/{uid}/checkins` (un jour de repos y porte `rest: true`). S'y
/// ajoutent `streakRestBought`, `streakRestUsed` et `streakMilestones`.
/// Tout est aussi gardé sur le téléphone : la série avance sans réseau.

const kReposDepart = 1;
const kReposMax = 2;
const kReposPrix = PhilPrix.jourDeRepos;

/// Jour civil local, sans heure (en UTC pour compter les jours sans être
/// gêné par les changements d'heure).
DateTime jourDe(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// « 2026-12-29 ».
String cleJour(DateTime j) => '${j.year.toString().padLeft(4, '0')}-'
    '${j.month.toString().padLeft(2, '0')}-${j.day.toString().padLeft(2, '0')}';

DateTime? _lisJour(Object? cle) {
  if (cle is! String) return null;
  final d = DateTime.tryParse(cle);
  return d == null ? null : jourDe(d);
}

/// Un jour de la série : fait (une mission), ou couvert par un repos.
enum JourSerie { fait, repos }

@immutable
class SerieEtat {
  const SerieEtat({
    this.serie = 0,
    this.record = 0,
    this.dernier,
    this.reposAchetes = 0,
    this.reposUtilises = 0,
    this.paliers = const {},
    this.jours = const {},
  });

  /// Jours de suite.
  final int serie;
  final int record;

  /// Dernier jour compté (mission faite ou jour de repos).
  final DateTime? dernier;

  /// Deux compteurs qui ne font que monter, comme les pièces : réunir le
  /// téléphone et Firestore revient à garder le plus grand de chacun.
  final int reposAchetes, reposUtilises;

  /// Paliers dont le cadeau a été donné (3, 7, 14…).
  final Set<int> paliers;

  /// Jours connus, par [cleJour].
  final Map<String, JourSerie> jours;

  int get repos =>
      (kReposDepart + reposAchetes - reposUtilises).clamp(0, kReposMax);

  bool faitLe(DateTime jour) => dernier == jourDe(jour) && serie > 0;

  JourSerie? etat(DateTime jour) => jours[cleJour(jour)];

  SerieEtat copie({
    int? serie,
    int? record,
    DateTime? dernier,
    int? reposAchetes,
    int? reposUtilises,
    Set<int>? paliers,
    Map<String, JourSerie>? jours,
  }) =>
      SerieEtat(
        serie: serie ?? this.serie,
        record: record ?? this.record,
        dernier: dernier ?? this.dernier,
        reposAchetes: reposAchetes ?? this.reposAchetes,
        reposUtilises: reposUtilises ?? this.reposUtilises,
        paliers: paliers ?? this.paliers,
        jours: jours ?? this.jours,
      );

  /// Met la série à jour pour [aujourdhui], sans mission : les jours ratés
  /// depuis [dernier] sont couverts par les jours de repos s'il y en a
  /// assez, sinon la série retombe à zéro (le record reste).
  SerieEtat rattrape(DateTime aujourdhui) {
    final jour = jourDe(aujourdhui);
    final d = dernier;
    // Une série sans date (ancien onboarding) n'a pas encore commencé.
    if (d == null) return serie == 0 ? this : copie(serie: 0);
    if (serie == 0) return this;
    final saut = jour.difference(d).inDays - 1;
    if (saut <= 0) return this;
    if (saut > repos) return copie(serie: 0);
    final j = {...jours};
    for (var i = 1; i <= saut; i++) {
      j[cleJour(d.add(Duration(days: i)))] = JourSerie.repos;
    }
    return copie(
      dernier: jour.subtract(const Duration(days: 1)),
      reposUtilises: reposUtilises + saut,
      jours: j,
    );
  }

  /// Première mission du jour : la série gagne un jour. Null si
  /// [aujourdhui] est déjà compté.
  SerieEtat? avance(DateTime aujourdhui) {
    final jour = jourDe(aujourdhui);
    final e = rattrape(jour);
    if (e.dernier == jour && e.serie > 0) return null;
    // Horloge reculée : on ne compte pas un jour d'avant le dernier.
    if (e.dernier != null && e.dernier!.isAfter(jour)) return null;
    final n = e.serie + 1;
    return e.copie(
      serie: n,
      record: math.max(e.record, n),
      dernier: jour,
      jours: {...e.jours, cleJour(jour): JourSerie.fait},
    );
  }

  /// Réunit deux états (téléphone et Firestore) : la série du côté qui a le
  /// dernier jour le plus récent, le plus grand record, les compteurs de
  /// repos les plus grands, tous les paliers et tous les jours.
  SerieEtat reunit(SerieEtat autre) {
    final a = dernier, b = autre.dernier;
    final SerieEtat recent;
    if (a == null || b == null) {
      recent = a == null ? autre : this;
    } else if (a == b) {
      recent = autre.serie > serie ? autre : this;
    } else {
      recent = b.isAfter(a) ? autre : this;
    }
    return SerieEtat(
      serie: recent.serie,
      dernier: recent.dernier,
      record: math.max(math.max(record, autre.record), recent.serie),
      reposAchetes: math.max(reposAchetes, autre.reposAchetes),
      reposUtilises: math.max(reposUtilises, autre.reposUtilises),
      paliers: {...paliers, ...autre.paliers},
      // Un jour fait l'emporte sur un jour de repos.
      jours: {
        ...autre.jours,
        ...jours,
        for (final e in autre.jours.entries)
          if (e.value == JourSerie.fait) e.key: e.value,
      },
    );
  }

  /// Le premier palier de [seuils] atteint par la série et pas encore
  /// offert. Un utilisateur arrivé avec une longue série reçoit ainsi ses
  /// cadeaux l'un après l'autre, un par jour.
  int? palierAOffrir(Iterable<int> seuils) {
    for (final s in seuils) {
      if (s <= serie && !paliers.contains(s)) return s;
    }
    return null;
  }

  /// Champs de `users/{uid}`.
  Map<String, Object> versUser() => {
        'currentstreak': serie,
        'beststreak': record,
        if (dernier case final d?)
          // Midi : le même jour dans tous les fuseaux proches.
          'lastCheckinDate':
              Timestamp.fromDate(DateTime(d.year, d.month, d.day, 12)),
        'streakRestBought': reposAchetes,
        'streakRestUsed': reposUtilises,
        'streakMilestones': paliers.toList()..sort(),
      };

  static SerieEtat deUser(Map<String, dynamic> data) {
    int lis(String cle) => (data[cle] as num?)?.toInt() ?? 0;
    final date = data['lastCheckinDate'];
    final dernier = date is Timestamp
        ? jourDe(date.toDate())
        : date is DateTime
            ? jourDe(date)
            : null;
    return SerieEtat(
      serie: lis('currentstreak'),
      record: lis('beststreak'),
      dernier: dernier,
      reposAchetes: lis('streakRestBought'),
      reposUtilises: lis('streakRestUsed'),
      paliers: {
        if (data['streakMilestones'] is List)
          for (final p in data['streakMilestones'] as List)
            if (p is num) p.toInt(),
      },
    );
  }

  Map<String, Object?> versJson() => {
        'serie': serie,
        'record': record,
        'dernier': dernier == null ? null : cleJour(dernier!),
        'reposAchetes': reposAchetes,
        'reposUtilises': reposUtilises,
        'paliers': paliers.toList()..sort(),
        'jours': {
          for (final e in jours.entries)
            e.key: e.value == JourSerie.fait ? 'f' : 'g',
        },
      };

  static SerieEtat deJson(Object? json) {
    if (json is! Map) return const SerieEtat();
    int lis(String cle) => (json[cle] as num?)?.toInt() ?? 0;
    return SerieEtat(
      serie: lis('serie'),
      record: lis('record'),
      dernier: _lisJour(json['dernier']),
      reposAchetes: lis('reposAchetes'),
      reposUtilises: lis('reposUtilises'),
      paliers: {
        if (json['paliers'] is List)
          for (final p in json['paliers'] as List)
            if (p is num) p.toInt(),
      },
      jours: {
        if (json['jours'] is Map)
          for (final e in (json['jours'] as Map).entries)
            '${e.key}': e.value == 'g' ? JourSerie.repos : JourSerie.fait,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SerieEtat &&
      other.serie == serie &&
      other.record == record &&
      other.dernier == dernier &&
      other.reposAchetes == reposAchetes &&
      other.reposUtilises == reposUtilises &&
      setEquals(other.paliers, paliers) &&
      mapEquals(other.jours, jours);

  @override
  int get hashCode => Object.hash(
      serie, record, dernier, reposAchetes, reposUtilises, paliers.length);
}

/// La série de l'utilisateur connecté.
class PhilSerie extends ChangeNotifier {
  PhilSerie._();

  static final instance = PhilSerie._();

  SerieEtat _etat = const SerieEtat();
  String? _uid;
  bool _charge = false;
  Future<void>? _chargement;

  SerieEtat get etat => _etat;
  bool get estChargee => _charge;

  int? _aFeter;

  /// Série affichée : celle d'avant tant que la fête du jour attend.
  int get montree => _aFeter ?? _etat.serie;

  static String _cle(String uid) =>
      uid.isEmpty ? 'phil_serie' : 'phil_serie_$uid';

  /// Écran d'essai et tests : état imposé, sans rien enregistrer.
  @visibleForTesting
  void debugSetEtat(SerieEtat etat, {int? aFeter}) {
    _etat = etat;
    _aFeter = aFeter;
    _charge = true;
    _uid = currentUserUid;
    _chargement = Future.value();
    notifyListeners();
  }

  Future<void> load() {
    final uid = currentUserUid;
    if (_uid != uid) {
      _uid = uid;
      _charge = false;
      _chargement = null;
      _aFeter = null;
      _depuis = null;
    }
    return _chargement ??= () async {
      var etat = const SerieEtat();
      try {
        final prefs = await SharedPreferences.getInstance();
        final garde = prefs.getString(_cle(uid));
        if (garde != null) etat = SerieEtat.deJson(jsonDecode(garde));
      } catch (_) {}
      if (_uid != uid) return;
      _etat = etat;
      _charge = true;
      notifyListeners();
      onUserDocument(currentUserDocument);
    }();
  }

  /// Document de l'utilisateur reçu ou mis à jour (main.dart).
  void onUserDocument(UsersRecord? user) {
    if (user == null) return;
    if (user.reference.id != _uid || !_charge) {
      unawaited(load());
      return;
    }
    final distant = SerieEtat.deUser(user.snapshotData);
    final avant = _etat;
    _etat = _etat.reunit(distant).rattrape(DateTime.now());
    final change = _etat != avant;
    if (change) notifyListeners();
    final enRetard = _etat.copie(jours: const {}) != distant;
    if (change || enRetard) unawaited(_garde(distant: enRetard));
    if (_depuis == null) {
      final j = DateTime.now();
      unawaited(chargeJours(DateTime(j.year, j.month - 1, 1)));
    }
  }

  /// À l'ouverture de l'app et au retour au premier plan : un jour raté
  /// prend un jour de repos, ou la série retombe.
  Future<void> metAJour() async {
    await load();
    final e = _etat.rattrape(DateTime.now());
    if (e == _etat) return;
    final repos = e.jours.entries
        .where((j) => j.value == JourSerie.repos && _etat.jours[j.key] == null)
        .map((j) => j.key)
        .toList();
    _etat = e;
    notifyListeners();
    await _garde(distant: true);
    for (final cle in repos) {
      _ecrisJour(_lisJour(cle)!, JourSerie.repos);
    }
  }

  /// Une mission vient d'être accomplie : la série gagne un jour si c'est
  /// la première de la journée. La fête attend [feteMontree].
  Future<bool> avance() async {
    await load();
    final maintenant = DateTime.now();
    final avant = _etat.rattrape(maintenant);
    final e = _etat.avance(maintenant);
    if (e == null) return false;
    final repos = e.jours.entries
        .where((j) => j.value == JourSerie.repos && _etat.jours[j.key] == null)
        .map((j) => j.key)
        .toList();
    _aFeter = avant.serie;
    _etat = e;
    notifyListeners();
    await _garde(distant: true);
    for (final cle in repos) {
      _ecrisJour(_lisJour(cle)!, JourSerie.repos);
    }
    _ecrisJour(jourDe(maintenant), JourSerie.fait);
    return true;
  }

  /// La série d'avant la mission du jour, si sa fête n'a pas encore été
  /// montrée.
  int? get aFeter => _aFeter;

  /// La fête du jour a été montrée : [montree] suit la vraie série.
  void feteMontree() {
    if (_aFeter == null) return;
    _aFeter = null;
    notifyListeners();
  }

  /// Le cadeau du palier [seuil] a été donné.
  Future<void> palierOffert(int seuil) async {
    if (_etat.paliers.contains(seuil)) return;
    _etat = _etat.copie(paliers: {..._etat.paliers, seuil});
    notifyListeners();
    await _garde(distant: true);
  }

  /// Un jour de repos de plus (les pièces sont dépensées par l'écran).
  /// [champs] : champs des pièces à envoyer dans la même écriture.
  Future<bool> ajouteRepos({Map<String, Object> champs = const {}}) async {
    await load();
    if (_etat.repos >= kReposMax) return false;
    _etat = _etat.copie(reposAchetes: _etat.reposAchetes + 1);
    notifyListeners();
    await _garde(distant: true, champs: champs);
    return true;
  }

  // --- Les jours (semaine, calendrier) ---

  /// Premier jour déjà lu dans `checkins`.
  DateTime? _depuis;

  /// Lit dans `checkins` les jours à partir de [debut] (une seule fois par
  /// période) : ceux d'avant la mise à jour et ceux d'un autre téléphone.
  Future<void> chargeJours(DateTime debut) async {
    final ref = currentUserReference;
    final uid = _uid;
    final deja = _depuis;
    if (ref == null || ref.id != uid) return;
    if (deja != null && !debut.isBefore(deja)) return;
    _depuis = debut;
    try {
      var q = ref
          .collection('checkins')
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(debut));
      if (deja != null) {
        q = q.where('date', isLessThan: Timestamp.fromDate(deja));
      }
      final lus = await q.get();
      if (_uid != uid) return;
      final j = <String, JourSerie>{};
      for (final doc in lus.docs) {
        final d = doc.data();
        final date = d['date'];
        if (date is! Timestamp) continue;
        j[cleJour(date.toDate())] =
            d['rest'] == true ? JourSerie.repos : JourSerie.fait;
      }
      if (j.isEmpty) return;
      // Ce que le téléphone sait déjà l'emporte.
      _etat = _etat.copie(jours: {...j, ..._etat.jours});
      notifyListeners();
    } catch (_) {
      _depuis = deja;
    }
  }

  void _ecrisJour(DateTime jour, JourSerie etat) {
    final ref = currentUserReference;
    if (ref == null || ref.id != _uid) return;
    final date = DateTime(jour.year, jour.month, jour.day, 12);
    // Même identifiant et mêmes champs qu'avant (un document par jour).
    unawaited(ref
        .collection('checkins')
        .doc('${jour.year}-${jour.month}-${jour.day}')
        .set({
      'date': Timestamp.fromDate(date),
      'completed': etat == JourSerie.fait,
      'idstring': '${jour.day}/${jour.month}/${jour.year}',
      if (etat == JourSerie.repos) 'rest': true,
    }).catchError((_) {}));
  }

  Future<void> _garde({
    required bool distant,
    Map<String, Object> champs = const {},
  }) async {
    final uid = _uid ?? '';
    try {
      final prefs = await SharedPreferences.getInstance();
      // Sur le téléphone : les 400 derniers jours suffisent.
      final cles = _etat.jours.keys.toList()..sort();
      final garde = cles.length <= 400
          ? _etat
          : _etat.copie(jours: {
              for (final c in cles.sublist(cles.length - 400))
                c: _etat.jours[c]!,
            });
      await prefs.setString(_cle(uid), jsonEncode(garde.versJson()));
    } catch (_) {}
    final ref = currentUserReference;
    if (distant && ref != null && ref.id == uid) {
      // Pas d'attente : hors ligne, Firestore l'enverra plus tard.
      unawaited(
          ref.update({..._etat.versUser(), ...champs}).catchError((_) {}));
    }
  }
}
