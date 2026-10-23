import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';

/// Réglages des notifications d'affirmations, enregistrés dans
/// `users/{uid}/notifpreference` (la source est aussi copiée dans
/// `users/{uid}.notifMode`, où le serveur la lit).
///
/// La fonction Firebase `buildJobsOnPreferenceWrite` (code dans
/// `~/functions/src/index.ts`, hors de ce dépôt) relit ce document à chaque
/// écriture pour programmer les notifications : `startHour` et `endHour` doivent toujours être présents,
/// sinon aucune notification n'est programmée.
class NotificationSettings {
  const NotificationSettings({
    required this.enabled,
    required this.dailyCount,
    required this.start,
    required this.end,
    required this.source,
  });

  /// Valeurs proposées par défaut (écran des notifications de l'onboarding).
  static const defaults = NotificationSettings(
    enabled: true,
    dailyCount: 5,
    start: 8 * 60,
    end: 21 * 60,
    source: 'general',
  );

  static const minCount = 1;
  static const maxCount = 10;

  final bool enabled;
  final int dailyCount;

  /// Plage d'envoi, en minutes depuis minuit (heure locale).
  final int start;
  final int end;

  /// Source des affirmations : `general`, `favorites` ou `myAffirmations`.
  final String source;

  NotificationSettings copyWith({
    bool? enabled,
    int? dailyCount,
    int? start,
    int? end,
    String? source,
  }) =>
      NotificationSettings(
        enabled: enabled ?? this.enabled,
        dailyCount: dailyCount ?? this.dailyCount,
        start: start ?? this.start,
        end: end ?? this.end,
        source: source ?? this.source,
      );
}

/// Heure du jour au format attendu par la fonction Firebase (date du jour,
/// heure locale), à partir de minutes depuis minuit.
DateTime notificationTime(int minutes) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
}

/// Minutes depuis minuit d'une heure ([time] peut être `null`).
int? minutesOfDay(DateTime? time) =>
    time == null ? null : time.hour * 60 + time.minute;

/// « 08:30 ».
String formatMinutesOfDay(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

Future<NotifpreferenceRecord?> _currentPreferenceDoc() async {
  final ref = currentUserReference;
  if (ref == null) {
    return null;
  }
  final docs = await queryNotifpreferenceRecordOnce(parent: ref, limit: 1);
  return docs.isEmpty ? null : docs.first;
}

/// Réglages enregistrés, ou les valeurs par défaut.
Future<NotificationSettings> loadNotificationSettings() async {
  final doc = await _currentPreferenceDoc();
  if (doc == null) {
    return NotificationSettings.defaults;
  }
  final defaults = NotificationSettings.defaults;
  final user = await currentUserReference!.get();
  final userData = user.data() as Map<String, dynamic>?;
  final source = doc.snapshotData['source'] as String? ??
      userData?['notifMode'] as String?;
  return NotificationSettings(
    enabled: doc.hasNotifenable() ? doc.notifenable : defaults.enabled,
    dailyCount: doc.hasDailycount() ? doc.dailycount : defaults.dailyCount,
    start: minutesOfDay(doc.startHour) ?? defaults.start,
    end: minutesOfDay(doc.endHour) ?? defaults.end,
    source: source ?? defaults.source,
  );
}

/// Enregistre les réglages : met à jour le document existant (ou le crée),
/// ce qui reprogramme les notifications côté serveur.
Future<void> saveNotificationSettings(NotificationSettings settings) async {
  final ref = currentUserReference;
  if (ref == null) {
    return;
  }
  final data = {
    ...createNotifpreferenceRecordData(
      dailycount: settings.dailyCount,
      startHour: notificationTime(settings.start),
      endHour: notificationTime(settings.end),
      timezone: 'Europe/Paris',
      notifenable: settings.enabled,
    ),
    'source': settings.source,
  };
  // Le serveur lit la source dans `users.notifMode`, et la préférence
  // ci-dessous déclenche la reprogrammation : on écrit donc la source avant.
  await ref.update({'notifMode': settings.source});
  final existing = await _currentPreferenceDoc();
  if (existing != null) {
    await existing.reference.update(data);
  } else {
    await NotifpreferenceRecord.createDoc(ref).set(data);
  }
}

/// Comptes créés avant la correction de l'onboarding : les heures n'avaient
/// pas été enregistrées, donc aucune notification n'était programmée. On les
/// complète avec les valeurs par défaut, sans toucher aux autres réglages.
Future<void> repairNotificationSettingsIfNeeded() async {
  try {
    final doc = await _currentPreferenceDoc();
    if (doc == null || (doc.startHour != null && doc.endHour != null)) {
      return;
    }
    await saveNotificationSettings(await loadNotificationSettings());
  } catch (_) {}
}
