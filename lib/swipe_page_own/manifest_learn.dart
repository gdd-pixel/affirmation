import '/backend/user_stats.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/phil_haptics.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/custom_code/widget_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Leçon de la partie « Apprendre ».
class ManifestLesson {
  const ManifestLesson({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.minutes,
    required this.icon,
    required this.sections,
  });

  final String id;
  final String title;
  final String subtitle;
  final int minutes;
  final IconData icon;

  /// Paragraphes de la leçon : (intertitre, texte).
  final List<(String, String)> sections;
}

final kManifestLessons = [
  ManifestLesson(
    id: 'affirmations',
    title: 'Le pouvoir des affirmations',
    subtitle: 'Comprends comment les utiliser',
    minutes: 3,
    icon: Icons.auto_awesome_rounded,
    sections: [
      (
        'Une affirmation, c\'est quoi ?',
        'Une affirmation est une phrase courte et positive que tu te répètes '
            'pour nourrir une pensée qui te fait du bien. « Je suis capable », '
            '« Je mérite d\'être heureux·se » : ce sont des mots simples, '
            'mais répétés chaque jour, ils changent peu à peu la façon dont '
            'tu te parles.'
      ),
      (
        'Pourquoi ça marche',
        'Ton dialogue intérieur tourne en boucle toute la journée. Les '
            'affirmations t\'aident à remplacer les phrases qui te freinent '
            'par des phrases qui t\'encouragent. Ce n\'est pas magique : '
            'c\'est un entraînement, comme un muscle qui se renforce.'
      ),
      (
        'Comment les utiliser',
        'Choisis 2 ou 3 affirmations qui te parlent. Lis-les le matin, à voix '
            'haute si tu peux, en prenant le temps de les ressentir. '
            'Reviens-y dans la journée grâce '
            '${hasHomeWidget ? 'au widget ou ' : ''}aux notifications. '
            'La régularité compte plus que la quantité.'
      ),
    ],
  ),
  ManifestLesson(
    id: 'rediger',
    title: 'Rédiger une affirmation',
    subtitle: 'Les 5 règles essentielles',
    minutes: 5,
    icon: Icons.edit_rounded,
    sections: [
      (
        '1. Parle à la première personne',
        'Commence par « Je ». L\'affirmation parle de toi et pour toi : '
            '« Je prends soin de moi ».'
      ),
      (
        '2. Écris au présent',
        'Formule-la comme si c\'était déjà vrai : « Je suis confiant·e » '
            'plutôt que « Je serai confiant·e ».'
      ),
      (
        '3. Reste positif·ve',
        'Dis ce que tu veux, pas ce que tu ne veux plus : « Je suis calme » '
            'plutôt que « Je ne stresse plus ».'
      ),
      (
        '4. Fais court',
        'Une phrase simple se retient facilement et se répète sans effort.'
      ),
      (
        '5. Choisis des mots qui te ressemblent',
        'Ton affirmation doit sonner juste pour toi. Si une phrase te paraît '
            'trop loin de ta réalité, adoucis-la : « J\'apprends chaque jour '
            'à avoir confiance en moi ».'
      ),
    ],
  ),
  ManifestLesson(
    id: 'manifestation',
    title: 'L\'art de la manifestation',
    subtitle: 'Clarifie et visualise tes désirs',
    minutes: 4,
    icon: Icons.nightlight_round,
    sections: [
      (
        'Clarifie ce que tu veux',
        'Manifester commence par savoir ce que tu désires vraiment. Prends un '
            'moment pour l\'écrire avec précision : un objectif clair est plus '
            'facile à garder en tête.'
      ),
      (
        'Visualise',
        'Ferme les yeux et imagine-toi une fois ton objectif atteint. Où es-tu ? '
            'Que ressens-tu ? Plus l\'image est vivante, plus elle te motive.'
      ),
      (
        'Ressens-le maintenant',
        'Associe ton désir à une émotion : la sérénité, la joie, la fierté. '
            'Cultiver cette émotion dès aujourd\'hui t\'aide à rester aligné·e '
            'avec ce que tu veux.'
      ),
      (
        'Passe à l\'action',
        'La manifestation n\'est pas une attente passive. Chaque petite action '
            'te rapproche de ton objectif. L\'atelier « Pratiquer » t\'aide à '
            'en choisir une.'
      ),
    ],
  ),
  ManifestLesson(
    id: 'rituel',
    title: 'Créer ton rituel',
    subtitle: 'Ancre ta pratique au quotidien',
    minutes: 3,
    icon: Icons.wb_sunny_rounded,
    sections: [
      (
        'Choisis ton moment',
        'Le matin au réveil ou le soir avant de dormir : trouve un moment où tu '
            'peux te poser quelques minutes, chaque jour au même moment.'
      ),
      (
        'Commence petit',
        'Une respiration, une affirmation, une ligne dans ton journal. Mieux '
            'vaut deux minutes chaque jour qu\'une heure de temps en temps.'
      ),
      (
        'Garde une trace',
        'Écris tes manifestations et tes gratitudes dans « Mon journal ». '
            'Les relire te montre le chemin parcouru.'
      ),
      (
        'Sois bienveillant·e avec toi',
        'Tu as oublié un jour ? Ce n\'est pas grave. Reprends simplement le '
            'lendemain : chaque jour est une nouvelle occasion.'
      ),
    ],
  ),
];

/// Leçons terminées, gardées sur le téléphone.
class ManifestLessonProgress extends ChangeNotifier {
  ManifestLessonProgress._();

  static final instance = ManifestLessonProgress._();

  static const _storageKey = 'manifest_lessons_done';

  Set<String> _done = {};
  bool _loaded = false;

  Set<String> get done => _done;

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _done = (prefs.getStringList(_storageKey) ?? const []).toSet();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> complete(String id) async {
    if (!_done.add(id)) {
      return;
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_storageKey, _done.toList());
    } catch (_) {}
  }
}

/// Partie « Apprendre » : parcours de leçons sur les affirmations et la
/// manifestation.
class ManifestLearnView extends StatefulWidget {
  const ManifestLearnView({super.key, required this.accord});

  /// Accord des textes selon le genre de l'utilisateur.
  final String Function(String) accord;

  @override
  State<ManifestLearnView> createState() => _ManifestLearnViewState();
}

class _ManifestLearnViewState extends State<ManifestLearnView> {
  @override
  void initState() {
    super.initState();
    ManifestLessonProgress.instance.load();
  }

  Future<void> _open(ManifestLesson lesson) async {
    final finished = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LessonSheet(lesson: lesson, accord: widget.accord),
    );
    // Mission du jour « Lire une leçon » (même une leçon déjà lue).
    if (finished == true && mounted) {
      UserStats.increment('content.lessonsRead');
      await recordMission(context, DailyMission.lesson);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return ListenableBuilder(
      listenable: ManifestLessonProgress.instance,
      builder: (context, _) {
        final done = ManifestLessonProgress.instance.done;
        final count = kManifestLessons.where((l) => done.contains(l.id)).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24.0, 4.0, 24.0, 24.0),
          children: [
            Text('Apprends à manifester',
                style: philTitleStyle(context, fontSize: 19.0)),
            const SizedBox(height: 4.0),
            Text(
              'Chaque grande transformation commence par une intention.',
              style: philSubtitleStyle(fontSize: 13.0)
                  .copyWith(color: kPhilInactive, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16.0),
            const _LearnHero(),
            const SizedBox(height: 18.0),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'TON PARCOURS',
                    style: philCardLabelStyle(context, fontSize: 13.0),
                  ),
                ),
                Text(
                  '$count / ${kManifestLessons.length} leçons',
                  style: GoogleFonts.poppins(
                    color: theme.action,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            ClipRRect(
              borderRadius: BorderRadius.circular(20.0),
              child: Container(
                height: 10.0,
                color: kPhilSoftPink,
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: count / kManifestLessons.length),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => FractionallySizedBox(
                    widthFactor: value,
                    child: Container(color: theme.action),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24.0),
            Text(
              'COMMENCE TON VOYAGE',
              style: philCardLabelStyle(context, fontSize: 13.0),
            ),
            const SizedBox(height: 12.0),
            for (final (i, lesson) in kManifestLessons.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0, right: 6.0),
                child: _LessonCard(
                  lesson: lesson,
                  done: done.contains(lesson.id),
                  onTap: () => _open(lesson),
                )
                    .animate()
                    .fadeIn(delay: (70 * i).ms, duration: 300.ms)
                    .slideY(begin: 0.1, end: 0.0, delay: (70 * i).ms),
              ),
          ],
        );
      },
    );
  }
}

/// Bandeau illustré en haut de « Apprendre » : ciel rose, Phil' et étoiles.
class _LearnHero extends StatelessWidget {
  const _LearnHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22.0),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB9A6E8), Color(0xFFF2B5CB), Color(0xFFFFD8DE)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          for (final (x, y, s) in const [
            (0.08, 0.12, 22.0),
            (0.82, 0.18, 18.0),
            (0.18, 0.72, 14.0),
            (0.9, 0.7, 24.0),
          ])
            Align(
              alignment: Alignment(x * 2 - 1, y * 2 - 1),
              child: Image.asset('assets/images/deco_etoile.png',
                      width: s, height: s)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fadeIn(duration: 1200.ms, begin: 0.4),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Image.asset(
              'assets/images/Untitled_design_-_2026-05-19T101556.830.png',
              height: 150.0,
            ).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(
                begin: 4.0,
                end: -4.0,
                duration: 2200.ms,
                curve: Curves.easeInOut),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.lesson,
    required this.done,
    required this.onTap,
  });

  final ManifestLesson lesson;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return PhilCard(
      onTap: onTap,
      shadowOffset: 6.0,
      padding: const EdgeInsets.fromLTRB(14.0, 14.0, 12.0, 14.0),
      child: Row(
        children: [
          Container(
            width: 48.0,
            height: 48.0,
            decoration: BoxDecoration(
              color: done ? theme.action : kPhilSoftPink,
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Icon(
              done ? Icons.check_rounded : lesson.icon,
              color: done ? Colors.white : theme.action,
              size: 24.0,
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.title,
                  style: GoogleFonts.poppins(
                    color: theme.secondary,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  lesson.subtitle,
                  style: GoogleFonts.poppins(
                    color: kPhilSubtitle,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4.0),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        color: kPhilInactive, size: 14.0),
                    const SizedBox(width: 4.0),
                    Text(
                      done ? 'Terminée' : '${lesson.minutes} min',
                      style: GoogleFonts.poppins(
                        color: done ? theme.action : kPhilInactive,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: kPhilInactive, size: 26.0),
        ],
      ),
    );
  }
}

/// Lecture d'une leçon, en feuille plein écran.
class _LessonSheet extends StatelessWidget {
  const _LessonSheet({required this.lesson, required this.accord});

  final ManifestLesson lesson;
  final String Function(String) accord;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final top = MediaQueryData.fromView(View.of(context)).padding.top;
    return Container(
      height: MediaQuery.sizeOf(context).height - top - 12.0,
      decoration: BoxDecoration(
        color: theme.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 16.0),
                children: [
                  PhilPageHeader(
                    title: 'Leçon',
                    onBack: () => Navigator.pop(context),
                    closeIcon: true,
                  ),
                  const SizedBox(height: 20.0),
                  Container(
                    width: 56.0,
                    height: 56.0,
                    decoration: BoxDecoration(
                      color: kPhilSoftPink,
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    child: Icon(lesson.icon, color: theme.action, size: 28.0),
                  ),
                  const SizedBox(height: 14.0),
                  Text(
                    lesson.title,
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 22.0,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    '${lesson.subtitle} · ${lesson.minutes} min',
                    style: philSubtitleStyle(fontSize: 13.0),
                  ),
                  const SizedBox(height: 20.0),
                  for (final (heading, body) in lesson.sections) ...[
                    Text(
                      accord(heading),
                      style: GoogleFonts.poppins(
                        color: theme.action,
                        fontSize: 15.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                      accord(body),
                      style: philBodyStyle(context, fontSize: 14.5)
                          .copyWith(height: 1.55),
                    ),
                    const SizedBox(height: 18.0),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 4.0, 24.0, 12.0),
              child: PhilButton(
                label: 'J\'ai terminé',
                icon: Icons.check_rounded,
                onTap: () {
                  // La barre du parcours avance : vibration qui monte.
                  PhilHaptics.progress();
                  ManifestLessonProgress.instance.complete(lesson.id);
                  Navigator.pop(context, true);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
