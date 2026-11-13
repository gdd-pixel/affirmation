import 'dart:async';
import 'dart:io' show Platform;

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Suivi du parcours de l'utilisateur, enregistré dans son document
/// Firestore (`users/{uid}`, champ `stats`), lisible directement dans la
/// console Firebase. Pas de Google Analytics.
///
/// Champs (voir chaque méthode) :
/// - `stats.onboarding` : date de chaque étape atteinte, dernière étape,
///   réponses (âge, ressenti après la respiration),
///   introduction animée vue ou passée, fin de l'onboarding ;
/// - `stats.paywall` : affichages, clics, essais démarrés, échecs ;
/// - `stats.sessions` : ouvertures, jours actifs, première semaine ;
/// - `stats.missions` : missions accomplies, celles du premier jour,
///   objectifs du jour atteints ;
/// - `stats.content` : écrits du journal, likes, respirations, leçons…
/// - `stats.widget` : tutoriel, installation.
///
/// Les compteurs sont regroupés quelques secondes avant d'être envoyés
/// (une seule écriture pour plusieurs affirmations lues, par exemple).
abstract final class UserStats {
  static final Map<String, int> _pending = {};
  static Timer? _flushTimer;

  /// Champs écrits avant la création du compte (introduction animée,
  /// premier écran de l'onboarding) : envoyés à la première écriture qui
  /// suit la connexion.
  static final Map<String, Object?> _beforeSignIn = {};

  /// Ajoute [by] au compteur [path] (ex. `content.likes`).
  static void increment(String path, [int by = 1]) {
    _pending[path] = (_pending[path] ?? 0) + by;
    _flushTimer?.cancel();
    _flushTimer = Timer(const Duration(seconds: 3), flush);
  }

  /// Envoie les compteurs en attente.
  static Future<void> flush() async {
    _flushTimer?.cancel();
    if (_pending.isEmpty) {
      return;
    }
    final counters = Map.of(_pending);
    _pending.clear();
    await set({
      for (final entry in counters.entries)
        entry.key: FieldValue.increment(entry.value),
    });
  }

  /// Écrit des champs de `stats` (chemins avec des points, ex.
  /// `widget.installed`), sans toucher aux autres.
  static Future<void> set(Map<String, Object?> fields) async {
    final ref = currentUserReference;
    if (ref == null) {
      _beforeSignIn.addAll(fields);
      return;
    }
    if (_beforeSignIn.isNotEmpty) {
      fields = {..._beforeSignIn, ...fields};
      _beforeSignIn.clear();
    }
    if (fields.isEmpty) {
      return;
    }
    final stats = <String, dynamic>{};
    for (final entry in fields.entries) {
      final parts = entry.key.split('.');
      var node = stats;
      for (final part in parts.take(parts.length - 1)) {
        node = node.putIfAbsent(part, () => <String, dynamic>{})
            as Map<String, dynamic>;
      }
      node[parts.last] = entry.value;
    }
    try {
      await ref.set({'stats': stats}, SetOptions(merge: true));
    } catch (_) {
      // Hors ligne : Firestore réessaie tout seul ; le reste est perdu.
    }
  }

  /// Date du premier passage par [path] (ex. une étape de l'onboarding) :
  /// les passages suivants ne la changent pas.
  static Future<void> once(String path) async {
    final uid = currentUserUid;
    if (uid.isEmpty) {
      // Pas encore de compte : la date sera celle de l'envoi.
      _beforeSignIn[path] = FieldValue.serverTimestamp();
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'user_stats_once_$uid';
      final done = prefs.getStringList(key) ?? [];
      if (done.contains(path)) {
        return;
      }
      await prefs.setStringList(key, [...done, path]);
    } catch (_) {}
    await set({path: FieldValue.serverTimestamp()});
  }

  // ---------------------------------------------------------------------------
  // Onboarding

  /// Étape atteinte : `onboarding.steps.07_stuck` (date du premier
  /// passage) et `onboarding.lastStep` (où l'utilisateur s'est arrêté).
  static Future<void> onboardingStep(int index, String name) async {
    final key = '${index.toString().padLeft(2, '0')}_$name';
    await once('onboarding.steps.$key');
    await set({
      'onboarding.lastStep': key,
      'onboarding.lastStepIndex': index,
      'onboarding.lastStepAt': FieldValue.serverTimestamp(),
      'device.platform': _platform,
    });
  }

  /// Introduction animée : regardée jusqu'au bout ou passée (et à quelle
  /// scène).
  static Future<void> introStory({required bool skipped, String? scene}) =>
      set({
        'onboarding.introStory': skipped ? 'skipped' : 'completed',
        if (scene != null) 'onboarding.introStorySkippedAt': scene,
      });

  /// Réponse à une question de l'onboarding : `onboarding.answers.age`
  /// (`13-24`…), `onboarding.answers.afterBreathing` (`calm`…). Une
  /// nouvelle réponse remplace la précédente.
  static Future<void> onboardingAnswer(String question, String answer) =>
      set({'onboarding.answers.$question': answer});

  static Future<void> onboardingCompleted() => once('onboarding.completedAt');

  // ---------------------------------------------------------------------------
  // Ouvertures de l'app

  static const _firstOpenKey = 'user_stats_first_open';

  /// À chaque ouverture de l'app (ou retour dans l'app) : nombre
  /// d'ouvertures, jours actifs, et la même chose pour la première semaine
  /// après la première ouverture.
  static Future<void> appOpened() async {
    final uid = currentUserUid;
    if (uid.isEmpty) {
      return;
    }
    final now = DateTime.now();
    final today = _dayKey(now);
    DateTime first = now;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '${_firstOpenKey}_$uid';
      final stored = DateTime.tryParse(prefs.getString(key) ?? '');
      if (stored == null) {
        await prefs.setString(key, now.toIso8601String());
        await once('sessions.firstOpenAt');
      } else {
        first = stored;
      }
    } catch (_) {}
    final firstDay = DateTime(first.year, first.month, first.day);
    final dayNumber =
        DateTime(now.year, now.month, now.day).difference(firstDay).inDays;
    final firstWeek = dayNumber < 7;
    await set({
      'sessions.opens': FieldValue.increment(1),
      'sessions.lastOpenAt': FieldValue.serverTimestamp(),
      'sessions.activeDays': FieldValue.arrayUnion([today]),
      if (firstWeek) 'sessions.firstWeekOpens': FieldValue.increment(1),
      if (firstWeek) 'sessions.firstWeekDays': FieldValue.arrayUnion([today]),
      // Revenu le lendemain / dans la semaine (rétention J1 et J7).
      if (dayNumber == 1) 'sessions.returnedDay1': true,
      if (dayNumber >= 1 && dayNumber <= 7) 'sessions.returnedWeek1': true,
      'device.platform': _platform,
    });
  }

  static String _dayKey(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  static String get _platform => kIsWeb
      ? 'web'
      : Platform.isIOS
          ? 'ios'
          : Platform.isAndroid
              ? 'android'
              : 'other';
}
