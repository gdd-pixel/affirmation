import 'dart:math' as math;

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';

/// Séries de jours : un jour compte dès que l'utilisateur ouvre l'app ce
/// jour-là (au lancement ou en revenant dans l'app).
///
/// - `users.currentstreak` : jours consécutifs, `users.beststreak` : record ;
/// - `users.lastCheckinDate` : dernière visite ;
/// - `users/{uid}/checkins` : un document par jour visité (`idstring` au
///   format « j/m/aaaa »), lu pour afficher la semaine.

/// « 26/10/2026 », le format historique de `checkins.idstring`.
String streakDayKey(DateTime day) => '${day.day}/${day.month}/${day.year}';

/// Jour civil local, sans heure (en UTC pour compter les jours sans être
/// gêné par les changements d'heure).
DateTime _day(DateTime time) => DateTime.utc(time.year, time.month, time.day);

/// Compte la visite du jour : la série avance si la dernière visite date
/// d'hier, repart à 1 sinon, et ne bouge pas si l'utilisateur est déjà venu
/// aujourd'hui.
Future<void> recordDailyVisit() async {
  final ref = currentUserReference;
  if (ref == null) {
    return;
  }
  final now = DateTime.now();
  final today = _day(now);
  try {
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final data = snapshot.data() as Map<String, dynamic>? ?? {};
      final last = (data['lastCheckinDate'] as Timestamp?)?.toDate();
      final lastDay = last == null ? null : _day(last);
      if (lastDay == today) {
        return;
      }
      final current = (data['currentstreak'] as num?)?.toInt() ?? 0;
      final best = (data['beststreak'] as num?)?.toInt() ?? 0;
      final consecutive =
          lastDay != null && today.difference(lastDay).inDays == 1;
      final streak = consecutive ? current + 1 : 1;
      transaction.update(ref, {
        'currentstreak': streak,
        'beststreak': math.max(best, streak),
        'lastCheckinDate': Timestamp.fromDate(now),
      });
      // Un document par jour (id déterministe : pas de doublon).
      transaction.set(
        ref.collection('checkins').doc(
              '${today.year}-${today.month}-${today.day}',
            ),
        createCheckinsRecordData(
          date: now,
          completed: false,
          idstring: streakDayKey(now),
        ),
      );
    });
  } catch (_) {}
}

/// Jours de la semaine en cours (lundi à dimanche) où l'utilisateur est
/// venu, sous la forme de `streakDayKey`.
Future<Set<String>> visitedDaysThisWeek() async {
  final ref = currentUserReference;
  if (ref == null) {
    return {};
  }
  final now = DateTime.now();
  final monday = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: now.weekday - DateTime.monday));
  try {
    final snapshot = await ref
        .collection('checkins')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(monday))
        .get();
    return {
      for (final doc in snapshot.docs)
        if (doc.data()['idstring'] is String) doc.data()['idstring'] as String,
    };
  } catch (_) {
    return {};
  }
}
