import 'dart:async';
import 'dart:convert';

import '/backend/phil_coins.dart';
import '/backend/phil_serie.dart';
import '/backend/user_stats.dart';
import '/custom_code/widget_status.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Missions du jour de la page d'accueil (« Objectif du jour »). Chaque
/// jour en propose 4, pour 50 points, selon le programme de la semaine
/// ([kWeeklyMissions]).
enum DailyMission {
  breathing('Exercice de respiration', 'Exercice de respiration', 20, 1,
      'assets/images/deco_vent.png'),
  manifestations('Écrire 3 manifestations', 'Écrire 3 manifestations', 15, 3,
      'assets/images/deco_arc_en_ciel.png'),
  widget('Installer ton widget', 'Installe ton widget', 10, 1,
      'assets/images/deco_etoile.png'),
  likes('Aimer 5 affirmations', 'Aime 5 affirmations', 5, 5,
      'assets/images/deco_coeur.png'),
  gratitude('Écrire une gratitude', 'Écrire une gratitude', 15, 1,
      'assets/images/deco_piece_coeur.png'),
  selfAffirmation('Écrire ton affirmation', 'Écrire ton affirmation', 10, 1,
      'assets/images/deco_etoile.png'),
  readAffirmations('Lire 10 affirmations', 'Lire 10 affirmations', 10, 10,
      'assets/images/deco_coeur.png'),
  lesson('Lire un mot de Phil’', 'Lire un mot de Phil’', 15, 1,
      'assets/images/deco_cible.png'),
  practice('Écrire un rêve complet', 'Écrire un rêve complet', 20, 1,
      'assets/images/deco_arc_en_ciel.png'),
  categories('Choisir une catégorie', 'Choisir une catégorie', 5, 1,
      'assets/images/deco_cible.png'),
  theme('Changer de thème', 'Changer de thème', 5, 1,
      'assets/images/deco_etoile.png'),
  favorites('Relire 3 favoris', 'Relire 3 favoris', 5, 3,
      'assets/images/deco_piece_coeur.png');

  const DailyMission(
      this.title, this.shortTitle, this.points, this.target, this.icon);

  /// Libellé de la carte sur la page d'accueil.
  final String title;

  /// Libellé court (bandeau sur l'écran concerné, pop-up).
  final String shortTitle;
  final int points;

  /// Nombre d'actions pour accomplir la mission.
  final int target;
  final String icon;
}

/// Programme d'une semaine : les missions de chaque jour (50 points), du
/// premier jour d'utilisation au septième, puis la semaine recommence. Le
/// widget remplace « Lire 10 affirmations » quand il existe sur le
/// téléphone ([hasHomeWidget]).
List<List<DailyMission>> get kWeeklyMissions {
  final widget =
      hasHomeWidget ? DailyMission.widget : DailyMission.readAffirmations;
  return [
    [
      DailyMission.breathing,
      DailyMission.manifestations,
      widget,
      DailyMission.likes,
    ],
    [
      DailyMission.breathing,
      DailyMission.gratitude,
      DailyMission.readAffirmations,
      DailyMission.categories,
    ],
    [
      DailyMission.practice,
      DailyMission.lesson,
      DailyMission.selfAffirmation,
      DailyMission.likes,
    ],
    [
      DailyMission.breathing,
      DailyMission.manifestations,
      DailyMission.readAffirmations,
      DailyMission.theme,
    ],
    [
      DailyMission.practice,
      DailyMission.gratitude,
      widget,
      DailyMission.favorites,
    ],
    [
      DailyMission.breathing,
      DailyMission.lesson,
      DailyMission.selfAffirmation,
      DailyMission.likes,
    ],
    [
      DailyMission.practice,
      DailyMission.gratitude,
      DailyMission.readAffirmations,
      DailyMission.categories,
    ],
  ];
}

/// Missions du jour.
List<DailyMission> get kDailyMissions => DailyMissions.instance.today;

/// Total des points de la journée (50).
int get kDailyGoalPoints => kDailyMissions.fold(0, (sum, m) => sum + m.points);

/// Avancement des missions du jour, gardé sur le téléphone et remis à zéro
/// chaque jour.
class DailyMissions extends ChangeNotifier {
  DailyMissions._();

  static final instance = DailyMissions._();

  static const _storageKey = 'daily_missions';

  /// Premier jour du programme (jour 1 de la semaine).
  static const _startKey = 'daily_missions_start';

  String _day = '';
  final Map<DailyMission, int> _progress = {};
  bool _loaded = false;
  bool _ready = false;

  /// Avancement lu depuis le téléphone (avant, les points valent 0).
  bool get isReady => _ready;

  DateTime? _start;

  /// Jour du programme, de 0 à 6.
  int get weekDay => _programDays % 7;

  /// Jours écoulés depuis le premier jour du programme.
  int get _programDays {
    final start = _start;
    if (start == null) {
      return 0;
    }
    final now = DateTime.now();
    final days =
        DateTime(now.year, now.month, now.day).difference(start).inDays;
    return days < 0 ? 0 : days;
  }

  /// Missions proposées aujourd'hui.
  List<DailyMission> get today => kWeeklyMissions[weekDay];

  bool isToday(DailyMission mission) => today.contains(mission);

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  /// Lit l'avancement enregistré (une seule fois par lancement).
  Future<void> load() async {
    if (_loaded) {
      _resetIfNewDay();
      return;
    }
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final start = DateTime.tryParse(prefs.getString(_startKey) ?? '');
      if (start == null) {
        final now = DateTime.now();
        _start = DateTime(now.year, now.month, now.day);
        await prefs.setString(_startKey, _start!.toIso8601String());
      } else {
        _start = start;
      }
      final json = prefs.getString(_storageKey);
      if (json != null) {
        final data = jsonDecode(json) as Map<String, dynamic>;
        _day = data['day'] as String? ?? '';
        for (final mission in DailyMission.values) {
          _progress[mission] = (data[mission.name] as num?)?.toInt() ?? 0;
        }
      }
    } catch (_) {
      // Données illisibles : on repart de zéro.
    }
    _resetIfNewDay();
    _ready = true;
    notifyListeners();
  }

  void _resetIfNewDay() {
    final today = _today();
    if (_day != today) {
      _day = today;
      _progress.clear();
      notifyListeners();
    }
  }

  int progress(DailyMission mission) {
    _resetIfNewDay();
    return (_progress[mission] ?? 0).clamp(0, mission.target);
  }

  bool isDone(DailyMission mission) => progress(mission) >= mission.target;

  /// Missions accomplies pas encore annoncées (écran « Mission accomplie »,
  /// `annonceMissions`).
  final pending = <DailyMission>[];

  int get points =>
      today.where(isDone).fold(0, (sum, mission) => sum + mission.points);

  /// Ajoute [count] actions à [mission], si elle fait partie des missions du
  /// jour. Retourne true si la mission vient d'être accomplie (pour afficher
  /// la pop-up).
  Future<bool> add(DailyMission mission, [int count = 1]) async {
    await load();
    // Seules les missions du jour comptent.
    if (!isToday(mission) || isDone(mission)) {
      return false;
    }
    _progress[mission] = progress(mission) + count;
    notifyListeners();
    await _save();
    if (!isDone(mission)) {
      return false;
    }
    _recordStats(mission);
    // Accueil v2 : la mission rapporte ses pièces (une fois par jour).
    // Elles restent en attente jusqu'à l'écran « Mission accomplie ».
    unawaited(PhilCoins.instance.earn(mission, hold: true));
    // Une mission suffit pour compter le jour dans la série.
    try {
      await PhilSerie.instance.avance();
    } catch (_) {}
    pending.add(mission);
    return true;
  }

  /// Suivi dans Firestore (`stats.missions`, voir user_stats.dart) :
  /// missions accomplies (total, par mission, première semaine), missions
  /// du premier jour, journées où l'objectif est atteint.
  void _recordStats(DailyMission mission) {
    final firstWeek = _programDays < 7;
    UserStats.increment('missions.completed');
    UserStats.increment('missions.byMission.${mission.name}');
    if (firstWeek) {
      UserStats.increment('missions.firstWeekCompleted');
    }
    if (_programDays == 0) {
      unawaited(UserStats.once('missions.day1.${mission.name}'));
    }
    if (points >= kDailyGoalPoints) {
      UserStats.increment('missions.goalReachedDays');
      if (firstWeek) {
        UserStats.increment('missions.firstWeekGoalDays');
      }
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'day': _day,
          for (final mission in DailyMission.values)
            mission.name: _progress[mission] ?? 0,
        }),
      );
    } catch (_) {}
  }
}
