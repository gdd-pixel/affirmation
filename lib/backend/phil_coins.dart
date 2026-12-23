import 'dart:async';
import 'dart:math' as math;

import '/auth/firebase_auth/auth_util.dart';
import '/backend/daily_missions.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pièces de Phil' : une mission du jour accomplie rapporte ses points, une
/// seule fois par mission et par jour (fiche de l'accueil v2, section 9).
///
/// Le solde est gardé sur le téléphone et dans `users/{uid}.coins`. Au
/// lancement, on garde le plus grand des deux (nouveau téléphone, ou gain
/// pas encore envoyé).
class PhilCoins extends ChangeNotifier {
  PhilCoins._();

  static final instance = PhilCoins._();

  static const _balanceKey = 'phil_coins';

  /// Missions déjà payées aujourd'hui (« jour|mission,mission »).
  static const _paidKey = 'phil_coins_paid';

  int _balance = 0;
  bool _loaded = false;
  Future<void>? _loading;

  int get balance => _balance;
  bool get isLoaded => _loaded;

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  /// Écran d'essai (lib/dev) : solde imposé.
  @visibleForTesting
  void debugSetBalance(int value) {
    _balance = value;
    notifyListeners();
  }

  Future<void> load() => _loading ??= () async {
        try {
          final prefs = await SharedPreferences.getInstance();
          _balance = prefs.getInt(_balanceKey) ?? 0;
        } catch (_) {}
        final remote =
            (currentUserDocument?.snapshotData['coins'] as num?)?.toInt() ?? 0;
        if (remote != _balance) {
          _balance = math.max(remote, _balance);
          await _save(remote: remote != _balance);
        }
        _loaded = true;
        notifyListeners();
      }();

  /// [mission] vient d'être accomplie : ajoute ses points, si elle n'a pas
  /// déjà été payée aujourd'hui.
  Future<void> earn(DailyMission mission) async {
    await load();
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _today();
      final saved = (prefs.getString(_paidKey) ?? '').split('|');
      final paid = saved.first == today && saved.length > 1
          ? saved[1].split(',').toSet()
          : <String>{};
      if (!paid.add(mission.name)) {
        return;
      }
      await prefs.setString(_paidKey, '$today|${paid.join(',')}');
    } catch (_) {
      return;
    }
    _balance += mission.points;
    notifyListeners();
    await _save(remote: true);
  }

  Future<void> _save({required bool remote}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_balanceKey, _balance);
    } catch (_) {}
    final ref = currentUserReference;
    if (remote && ref != null) {
      // Pas d'attente : hors ligne, Firestore l'enverra plus tard.
      unawaited(ref.update({'coins': _balance}).catchError((_) {}));
    }
  }
}
