import 'dart:async';
import 'dart:math' as math;

import '/auth/firebase_auth/auth_util.dart';
import '/backend/daily_missions.dart';
import '/backend/schema/users_record.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Deux compteurs qui ne font que monter : total gagné et total dépensé.
/// Le solde est leur différence.
///
/// Pour réunir le téléphone et Firestore, on garde le plus grand de chaque
/// compteur (boutique/FICHE.md, point 6) : une dépense ne peut pas être
/// effacée par un ancien solde plus grand, et un gain pas encore envoyé
/// n'est pas perdu.
@immutable
class CoinCounters {
  const CoinCounters(this.earned, this.spent);

  final int earned;
  final int spent;

  int get balance => math.max(0, earned - spent);

  CoinCounters merge(CoinCounters other) => CoinCounters(
      math.max(earned, other.earned), math.max(spent, other.spent));

  @override
  bool operator ==(Object other) =>
      other is CoinCounters && other.earned == earned && other.spent == spent;

  @override
  int get hashCode => Object.hash(earned, spent);

  @override
  String toString() => 'CoinCounters(earned: $earned, spent: $spent)';

  /// Compteurs gardés dans `users/{uid}`. Avant la boutique, seul le solde
  /// (`coins`) existait : il devient le total gagné de départ.
  static CoinCounters fromUser(Map<String, dynamic> data) {
    int read(String key) => (data[key] as num?)?.toInt() ?? 0;
    return CoinCounters(
      data.containsKey('coinsEarned') ? read('coinsEarned') : read('coins'),
      read('coinsSpent'),
    );
  }

  Map<String, Object> toUser() =>
      {'coinsEarned': earned, 'coinsSpent': spent, 'coins': balance};
}

/// Pièces de Phil' : une mission du jour accomplie rapporte ses points, une
/// seule fois par mission et par jour (fiche de l'accueil v2, section 9).
/// La boutique les dépense.
///
/// Gardées sur le téléphone (par compte) et dans `users/{uid}`
/// (`coinsEarned`, `coinsSpent`, et `coins` = solde, pour lecture).
class PhilCoins extends ChangeNotifier {
  PhilCoins._();

  static final instance = PhilCoins._();

  /// Ancien solde, avant les deux compteurs (repris comme total gagné).
  static const _legacyBalanceKey = 'phil_coins';

  CoinCounters _counters = const CoinCounters(0, 0);

  /// Compte dont les compteurs sont chargés.
  String? _uid;
  bool _loaded = false;
  Future<void>? _loading;

  int get balance => _counters.balance;
  CoinCounters get counters => _counters;
  bool get isLoaded => _loaded;

  static String _suffix(String uid) => uid.isEmpty ? '' : '_$uid';
  static String _earnedKey(String uid) => 'phil_coins_earned${_suffix(uid)}';
  static String _spentKey(String uid) => 'phil_coins_spent${_suffix(uid)}';
  static String _paidKey(String uid) => 'phil_coins_paid${_suffix(uid)}';

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  /// Écran d'essai (lib/dev) : solde imposé.
  @visibleForTesting
  void debugSetBalance(int value) {
    _counters = CoinCounters(_counters.spent + value, _counters.spent);
    notifyListeners();
  }

  /// Charge les compteurs du compte connecté, puis les réunit avec ceux de
  /// Firestore. Recharge si le compte a changé.
  Future<void> load() {
    final uid = currentUserUid;
    if (_uid != uid) {
      _uid = uid;
      _loaded = false;
      _loading = null;
    }
    return _loading ??= () async {
      var counters = const CoinCounters(0, 0);
      try {
        final prefs = await SharedPreferences.getInstance();
        var earned = prefs.getInt(_earnedKey(uid));
        if (earned == null) {
          // Première fois avec deux compteurs : l'ancien solde du téléphone
          // devient le total gagné.
          earned = prefs.getInt(_legacyBalanceKey) ?? 0;
          await prefs.remove(_legacyBalanceKey);
        }
        counters = CoinCounters(earned, prefs.getInt(_spentKey(uid)) ?? 0);
      } catch (_) {}
      if (_uid != uid) return;
      _counters = counters;
      _loaded = true;
      notifyListeners();
      onUserDocument(currentUserDocument);
    }();
  }

  /// Document de l'utilisateur reçu ou mis à jour (main.dart) : réunit ses
  /// compteurs avec ceux du téléphone, et complète Firestore s'il est en
  /// retard.
  void onUserDocument(UsersRecord? user) {
    if (user == null) return;
    if (user.reference.id != _uid || !_loaded) {
      unawaited(load());
      return;
    }
    final remote = CoinCounters.fromUser(user.snapshotData);
    final merged = _counters.merge(remote);
    final localChanged = merged != _counters;
    final remoteBehind =
        merged != remote || !user.snapshotData.containsKey('coinsEarned');
    _counters = merged;
    if (localChanged) notifyListeners();
    if (localChanged || remoteBehind) {
      unawaited(_save(remote: remoteBehind));
    }
  }

  /// Pièces gagnées mais pas encore montrées : elles attendent l'écran
  /// « Mission accomplie », puis volent vers la pastille ([release]).
  final _held = <String, int>{};

  /// Solde affiché : le solde, moins les pièces qui attendent d'être
  /// montrées.
  int get shown =>
      math.max(0, balance - _held.values.fold(0, (sum, n) => sum + n));

  /// Les pièces de [id] ont été montrées : elles rejoignent le solde affiché.
  void release(String id) {
    if (_held.remove(id) != null) notifyListeners();
  }

  /// [mission] vient d'être accomplie : ajoute ses points, si elle n'a pas
  /// déjà été payée aujourd'hui. Avec [hold], le solde affiché attend
  /// [release] (`mission.name`).
  Future<bool> earn(DailyMission mission, {bool hold = false}) =>
      _earnOnce(mission.name, mission.points, hold: hold);

  /// Cadeau du jour (coffre des quatre missions) : [amount] pièces, une
  /// seule fois par jour pour [id].
  Future<bool> earnBonus(String id, int amount, {bool hold = false}) =>
      _earnOnce(id, amount, hold: hold);

  Future<bool> _earnOnce(String id, int amount, {required bool hold}) async {
    await load();
    final uid = _uid ?? '';
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _today();
      final saved = (prefs.getString(_paidKey(uid)) ?? '').split('|');
      final paid = saved.first == today && saved.length > 1
          ? saved[1].split(',').toSet()
          : <String>{};
      if (!paid.add(id)) {
        return false;
      }
      await prefs.setString(_paidKey(uid), '$today|${paid.join(',')}');
    } catch (_) {
      return false;
    }
    _counters = CoinCounters(_counters.earned + amount, _counters.spent);
    if (hold) _held[id] = amount;
    notifyListeners();
    await _save(remote: true);
    return true;
  }

  /// Dépense [amount] pièces, si le solde suffit. Les compteurs sont gardés
  /// sur le téléphone ; les champs à envoyer à Firestore sont retournés, pour
  /// partir dans la même écriture que l'achat (boutique). Null si le solde
  /// ne suffit pas.
  Future<Map<String, Object>?> spend(int amount) async {
    await load();
    if (amount < 0 || amount > balance) return null;
    _counters = CoinCounters(_counters.earned, _counters.spent + amount);
    notifyListeners();
    await _save(remote: false);
    return _counters.toUser();
  }

  Future<void> _save({required bool remote}) async {
    final uid = _uid ?? '';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_earnedKey(uid), _counters.earned);
      await prefs.setInt(_spentKey(uid), _counters.spent);
    } catch (_) {}
    final ref = currentUserReference;
    if (remote && ref != null && ref.id == uid) {
      // Pas d'attente : hors ligne, Firestore l'enverra plus tard.
      unawaited(ref.update(_counters.toUser()).catchError((_) {}));
    }
  }
}
