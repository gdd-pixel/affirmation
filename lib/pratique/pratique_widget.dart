import 'dart:async';

import '/backend/user_stats.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/daily_missions.dart';
import '/backend/grammatical_gender.dart';
import '/components/daily_missions_ui.dart';
import '/components/phil_style.dart';
import '/components/breathing_session.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/respirer.dart';
import '/respiration/respiration_catalog.dart';
import '/respiration/respiration_choice.dart';
import '/respiration/respiration_phil.dart';
import '/respiration/respiration_feedback.dart';
import '/respiration/respiration_session.dart';
import '/respiration/respiration_end.dart';
import '/components/daily_goals_home.dart' show kHomeLandscape;
import '/flutter_flow/flutter_flow_theme.dart';
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/custom_functions.dart' as functions;
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Exercice de respiration (« Pratique du jour », mission Respiration).
///
/// 1. Préparation : l'utilisateur choisit un exercice selon son besoin (se
///    calmer, s'endormir, apaiser l'anxiété, s'énergiser, se réveiller : voir
///    `kBreathingRhythms`) et une durée ; le choix est retenu.
/// 2. Séance guidée (`BreathingSession`, la même que dans l'onboarding),
///    après un décompte de 3 s ; pause et arrêt possibles.
/// 4. Fin : bravo, bilan de la séance et ressenti ; la mission du jour est
///    comptée.
class PratiqueWidget extends StatefulWidget {
  const PratiqueWidget({super.key});

  static String routeName = 'pratique';
  static String routePath = '/pratique';

  @override
  State<PratiqueWidget> createState() => _PratiqueWidgetState();
}

enum _Stage { setup, session, done }

/// Résultat de Respirer quand l'utilisateur veut écrire dans son carnet.
const kBreathingWriteResult = 'carnet:ressenti';

/// Résultat de Respirer après une séance terminée : retour à la maison,
/// où la mission est annoncée.
const kBreathingDoneResult = 'respiration:finie';

/// Durées proposées, en minutes.
const _durations = [1, 3, 5];

const _philCalm = kBreathingPhilAnimated;
const _prefsKey = 'breathing_prefs_v1';

/// Affirmations de secours si Firestore ne répond pas.
const _fallbackAffirmations = [
  'Je mérite d\'être aimé·e.',
  'Je suis plus fort·e que mes peurs.',
  'Je m\'accorde le droit de ralentir.',
  'Je suis en paix avec moi-même.',
  'Je crois en ma capacité à réussir.',
];

class _PratiqueWidgetState extends State<PratiqueWidget> {
  _Stage _stage = _Stage.setup;
  BreathingRhythm _rhythm = kBreathingRhythms.first;
  int _minutes = _durations.first;
  List<String> _affirmations = _fallbackAffirmations;
  String? _feeling;

  /// Respiration v2 : fichier de Studio et images décodées.
  RespirationCatalog? _catalog;

  /// Anciens écrans, gardés jusqu'à la validation d'Antoine.
  static const _oldSetup = false;
  static const _oldSession = false;
  static const _oldDone = false;

  /// Écrans du capybara (`lib/components/capy/respirer.dart`). Les écrans
  /// de la respiration v2 (ourson) restent dans le projet, sans usage.
  static const _capy = true;

  /// La séance en cours : l'exercice et la durée choisis, ou une minute de
  /// soupir après « Encore tendu ».
  String _seanceId = kBreathingRhythms.first.id;
  int _seanceMinutes = _durations.first;
  int _tour = 0;
  final _seance = GlobalKey<CapySeanceState>();

  final _feedback = RespFeedback();

  @override
  void initState() {
    super.initState();
    unawaited(_loadCatalog());
    RespFeedback.prepare();
    logFirebaseEvent('screen_view', parameters: {'screen_name': 'pratique'});
    _loadPrefs();
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      await currentUserReference?.update(createUsersRecordData(
        nextNotificationAt: functions.nextday8AM(),
        nextNotificationType: 'daily',
        lastOpenAt: getCurrentTimestamp,
      ));
      await _loadAffirmations();
    });
  }

  Future<void> _loadCatalog() async {
    try {
      final catalog = await RespirationCatalog.load();
      await loadRespirationImages(catalog);
      if (mounted) setState(() => _catalog = catalog);
    } catch (_) {}
  }

  /// Barre de navigation : un autre onglet ferme Respirer et s'ouvre.
  Widget _navBar() => HomeNavBar(
        decor: homeDecor.value,
        selected: HomeNavTab.breathe,
        color: const Color(0x47140A28),
        onTap: (tab) {
          if (tab == HomeNavTab.breathe) return;
          context.pop(tab);
        },
      );

  void _nextMinutes() {
    PhilHaptics.selectionClick();
    final i = _durations.indexOf(_minutes);
    setState(() => _minutes = _durations[(i + 1) % _durations.length]);
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefsKey);
      if (saved == null || saved.length != 2 || !mounted) {
        return;
      }
      setState(() {
        _rhythm = kBreathingRhythms.firstWhere((r) => r.id == saved[0],
            orElse: () => kBreathingRhythms.first);
        final minutes = int.tryParse(saved[1]);
        if (_durations.contains(minutes)) {
          _minutes = minutes!;
        }
      });
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, [_rhythm.id, '$_minutes']);
    } catch (_) {}
  }

  Future<void> _loadAffirmations() async {
    try {
      final records = await queryAffirmationRecordOnce(limit: 50);
      final texts = records
          .map((record) => record.text.trim())
          .where((text) => text.isNotEmpty && text.length < 90)
          .toList()
        ..shuffle();
      if (texts.length >= 3 && mounted) {
        setState(() => _affirmations = texts.take(8).map(accord).toList());
      }
    } catch (_) {}
  }

  int get _cycles =>
      (_minutes * 60 / _rhythm.cycleSeconds).round().clamp(1, 999);

  /// Respirations de la séance en cours.
  int get _seanceCycles =>
      (_seanceMinutes * 60 / rhythmOf(_seanceId).cycleSeconds)
          .round()
          .clamp(1, 999);

  void _start() {
    // Le bouton du capybara a son propre son et sa vibration.
    if (!_capy) PhilHaptics.heavyImpact();
    logFirebaseEvent('PratiqueStart');
    UserStats.increment('content.breathingStarted');
    unawaited(_savePrefs());
    setState(() {
      _seanceId = _rhythm.id;
      _seanceMinutes = _minutes;
      _tour++;
      _stage = _Stage.session;
    });
  }

  /// Fin de séance du capybara : la mission est notée sans rien afficher,
  /// elle sera annoncée à la maison après « Terminer ».
  Future<void> _finishCapy() async {
    logFirebaseEvent('PratiqueFinish');
    UserStats.increment('content.breathingCompleted');
    // « Minutes à respirer » du profil.
    UserStats.increment('content.breathingMinutes', _seanceMinutes);
    setState(() => _stage = _Stage.done);
    await DailyMissions.instance.add(DailyMission.breathing);
  }

  /// « Terminer » après « Comment te sens-tu ? » (0 apaisé, 1 un peu mieux,
  /// 2 encore tendu). Encore tendu : Phil' propose une minute de soupir.
  Future<void> _terminate(int feeling) async {
    logFirebaseEvent('PratiqueFeeling', parameters: {
      'feeling': const ['apaise', 'mieux', 'tendu'][feeling],
    });
    if (feeling == 2) {
      final again = await capyDemande(
        context,
        titre: 'On recommence\u00a0?',
        texte: 'Une minute de plus peut vraiment aider. Rien ne presse.',
        oui: 'Encore une minute',
        non: 'Pas maintenant',
      );
      if (!mounted) return;
      if (again) {
        logFirebaseEvent('PratiqueStart');
        UserStats.increment('content.breathingStarted');
        setState(() {
          _seanceId = 'sigh';
          _seanceMinutes = 1;
          _tour++;
          _stage = _Stage.session;
        });
        return;
      }
    }
    if (mounted) _leaveDone();
  }

  /// Quitte Respirer après une séance terminée. Ouvert seul (lien, sans
  /// écran derrière), on revient à l'accueil.
  void _leaveDone() {
    if (context.canPop()) {
      context.pop(kBreathingDoneResult);
    } else {
      context.safePop();
    }
  }

  /// La croix de la nouvelle séance : arrête tout de suite, sans valider
  /// la mission, et revient au choix.
  void _stopNow() {
    UserStats.increment('content.breathingStopped');
    setState(() => _stage = _Stage.setup);
  }

  Future<bool> _confirmStop() async {
    final confirmed = await showPhilConfirmDialog(
      context,
      title: 'Arrêter la séance ?',
      message: 'Ta mission respiration ne sera pas validée.',
      confirmLabel: 'Arrêter',
      cancelLabel: 'Continuer',
      destructive: true,
    );
    if (confirmed == true && mounted) {
      UserStats.increment('content.breathingStopped');
      setState(() => _stage = _Stage.setup);
      return true;
    }
    return false;
  }

  Future<void> _finish() async {
    logFirebaseEvent('PratiqueFinish');
    UserStats.increment('content.breathingCompleted');
    final alreadyDone = DailyMissions.instance.isDone(DailyMission.breathing);
    setState(() => _stage = _Stage.done);
    if (alreadyDone) {
      PhilHaptics.celebrate();
    } else {
      await recordMission(context, DailyMission.breathing,
          delay: const Duration(milliseconds: 1600));
    }
  }

  /// Les trois écrans du capybara : le choix, la séance, l'après.
  Widget _buildCapy(BuildContext context) {
    final catalog = _catalog;
    final ex = catalog?.exercises[_seanceId];
    return PopScope(
      canPop: _stage == _Stage.setup,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_stage == _Stage.session) {
          // Retour du téléphone : comme la croix.
          unawaited(_seance.currentState?.ferme());
        } else {
          _leaveDone();
        }
      },
      child: Scaffold(
        backgroundColor:
            catalog?.exercises[_rhythm.id]?.background ?? const Color(0xFFC6EEF4),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: catalog == null || ex == null
              ? const SizedBox.expand(key: ValueKey('loading'))
              : switch (_stage) {
                  _Stage.setup => CapyRespirer(
                      key: const ValueKey('choix'),
                      catalogue: catalog,
                      exercice: _rhythm.id,
                      minutes: _minutes,
                      onExercice: (id) {
                        setState(() => _rhythm = rhythmOf(id));
                        unawaited(_savePrefs());
                      },
                      onMinutes: () {
                        final i = _durations.indexOf(_minutes);
                        setState(() => _minutes =
                            _durations[(i + 1) % _durations.length]);
                        unawaited(_savePrefs());
                      },
                      onCommence: _start,
                      navBar: _navBar(),
                    ),
                  _Stage.session => KeyedSubtree(
                      key: ValueKey('seance-$_tour'),
                      child: CapySeance(
                        key: _seance,
                        exercice: ex,
                        cycles: _seanceCycles,
                        feedback: _feedback,
                        onFinie: _finishCapy,
                        onArret: _stopNow,
                      ),
                    ),
                  _Stage.done => CapyBravoResp(
                      key: ValueKey('bravo-$_tour'),
                      titre: ex.title,
                      minutes: _seanceMinutes,
                      respirations: _seanceCycles,
                      onTermine: _terminate,
                    ),
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_capy) return _buildCapy(context);
    final safe = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: FlutterFlowTheme.of(context).primary,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: switch (_stage) {
            _Stage.session when !_oldSession && _catalog != null =>
              RespirationSession(
                key: const ValueKey('seance'),
                catalog: _catalog!,
                exercise: _catalog!.exercises[_rhythm.id]!,
                cycles: _cycles,
                feedback: _feedback,
                onFinished: _finish,
                onStop: _stopNow,
              ),
            _Stage.session => BreathingSession(
                key: const ValueKey('session'),
                rhythm: _rhythm,
                cycles: _cycles,
                affirmations: _affirmations,
                onClose: _confirmStop,
                onFinished: _finish,
                padding: EdgeInsets.fromLTRB(
                    16.0, safe.top + 8.0, 16.0, safe.bottom + 16.0),
              ),
            _Stage.done when !_oldDone && _catalog != null => RespirationEnd(
                key: const ValueKey('fin'),
                catalog: _catalog!,
                exercise: _catalog!.exercises[_rhythm.id]!,
                onTap: PhilHaptics.selectionClick,
                // Une nouvelle page « Aujourd'hui » dans le carnet.
                onWrite: () => context.pop(kBreathingWriteResult),
                onAgain: _start,
                onFinish: () {
                  PhilHaptics.mediumImpact();
                  context.safePop();
                },
              ),
            _Stage.done => _DoneView(
                key: const ValueKey('done'),
                rhythm: _rhythm,
                minutes: _minutes,
                cycles: _cycles,
                feeling: _feeling,
                onFeeling: (feeling) {
                  PhilHaptics.selectionClick();
                  logFirebaseEvent('PratiqueFeeling',
                      parameters: {'feeling': feeling});
                  setState(() => _feeling = feeling);
                },
                onFinish: () {
                  PhilHaptics.mediumImpact();
                  context.safePop();
                },
              ),
            _Stage.setup when !_oldSetup => _catalog == null
                ? const SizedBox.expand(key: ValueKey('loading'))
                : RespirationChoice(
                    key: const ValueKey('choice'),
                    catalog: _catalog!,
                    exercise: _rhythm.id,
                    minutes: _minutes,
                    onExercise: (id) => setState(() => _rhythm = rhythmOf(id)),
                    onMinutes: _nextMinutes,
                    onStart: _start,
                    onTap: PhilHaptics.selectionClick,
                    navBar: _navBar(),
                  ),
            _Stage.setup => _SetupView(
                key: const ValueKey('setup'),
                rhythm: _rhythm,
                minutes: _minutes,
                onRhythm: (rhythm) {
                  PhilHaptics.selectionClick();
                  setState(() => _rhythm = rhythm);
                },
                onMinutes: (minutes) {
                  PhilHaptics.selectionClick();
                  setState(() => _minutes = minutes);
                },
                onStart: _start,
              ),
          },
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------
// Préparation

class _SetupView extends StatelessWidget {
  const _SetupView({
    super.key,
    required this.rhythm,
    required this.minutes,
    required this.onRhythm,
    required this.onMinutes,
    required this.onStart,
  });

  final BreathingRhythm rhythm;
  final int minutes;
  final ValueChanged<BreathingRhythm> onRhythm;
  final ValueChanged<int> onMinutes;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final header = MediaQuery.sizeOf(context).height * 0.34;
    return Stack(
      children: [
        // Paysage, avec Phil' qui médite sur la colline.
        Positioned(
          top: 0.0,
          left: 0.0,
          right: 0.0,
          height: header + 40.0,
          child: Image.asset(kHomeLandscape,
              fit: BoxFit.cover, alignment: const Alignment(0.0, 0.3)),
        ),
        Positioned(
          top: header - 150.0,
          left: 0.0,
          right: 0.0,
          child: Center(
            child: Image.asset(_philCalm, width: 160.0, height: 132.0)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(
                    begin: 0.0,
                    end: -8.0,
                    duration: 2400.ms,
                    curve: Curves.easeInOutSine),
          ),
        ),
        Positioned(
          top: top + 8.0,
          left: 20.0,
          right: 20.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: BreathingRoundButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => context.safePop(),
                ),
              ),
              Text('RESPIRER', style: philTitleStyle(context, fontSize: 24.0)),
            ],
          ),
        ),
        // Panneau du bas.
        Positioned.fill(
          top: header,
          child: Container(
            decoration: BoxDecoration(
              color: theme.primary,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28.0)),
            ),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 12.0),
                    children: [
                      const Center(
                        child: MissionBanner(
                          mission: DailyMission.breathing,
                          compact: true,
                          hideWhenDone: true,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      Text(
                        'Quelques minutes avec Phil\' pour apaiser ton esprit '
                        'et relâcher les tensions.',
                        textAlign: TextAlign.center,
                        style: philBodyStyle(context,
                            fontSize: 15.0, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 20.0),
                      Text('De quoi as-tu besoin ?',
                          style: philCardLabelStyle(context, fontSize: 15.0)),
                      const SizedBox(height: 12.0),
                      // Cartes à faire défiler, jusqu'aux bords de l'écran.
                      SizedBox(
                        height: 132.0,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          itemCount: kBreathingRhythms.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10.0),
                          itemBuilder: (context, i) {
                            final option = kBreathingRhythms[i];
                            return BreathingRhythmCard(
                              rhythm: option,
                              selected: option.id == rhythm.id,
                              onTap: () => onRhythm(option),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Column(
                          key: ValueKey(rhythm.id),
                          children: [
                            Text(
                              rhythm.technique,
                              textAlign: TextAlign.center,
                              style:
                                  philCardLabelStyle(context, fontSize: 14.0),
                            ),
                            Text(
                              rhythm.pattern,
                              textAlign: TextAlign.center,
                              style: philSubtitleStyle(fontSize: 12.5),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              rhythm.about,
                              textAlign: TextAlign.center,
                              style: philBodyStyle(context, fontSize: 13.0),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20.0),
                      Text('Durée',
                          style: philCardLabelStyle(context, fontSize: 15.0)),
                      const SizedBox(height: 12.0),
                      Row(
                        children: [
                          for (final (i, option) in _durations.indexed) ...[
                            if (i > 0) const SizedBox(width: 10.0),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => onMinutes(option),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  height: 48.0,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: option == minutes
                                        ? theme.action
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(
                                        kPhilButtonRadius),
                                    border: Border.all(
                                      color: option == minutes
                                          ? theme.action
                                          : kPhilSoftPink,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    '$option min',
                                    style: GoogleFonts.poppins(
                                      color: option == minutes
                                          ? Colors.white
                                          : theme.secondary,
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(24.0, 8.0, 24.0, bottom + 16.0),
                  child: PhilButton(
                    label: 'Commencer',
                    icon: Icons.self_improvement_rounded,
                    onTap: onStart,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Carte d'un exercice : image, ce à quoi il sert et chiffres du rythme.
class BreathingRhythmCard extends StatelessWidget {
  const BreathingRhythmCard({
    required this.rhythm,
    required this.selected,
    required this.onTap,
  });

  final BreathingRhythm rhythm;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 112.0,
        height: 128.0,
        padding: const EdgeInsets.fromLTRB(8.0, 12.0, 8.0, 10.0),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF0F3) : Colors.white,
          borderRadius: BorderRadius.circular(kPhilButtonRadius),
          border: Border.all(
            color: selected ? theme.action : kPhilCardBorder,
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Image.asset(rhythm.image, width: 34.0, height: 34.0),
            const Spacer(),
            Text(
              rhythm.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: GoogleFonts.poppins(
                color: selected ? theme.action : theme.secondary,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              rhythm.counts,
              style: GoogleFonts.poppins(
                color: kPhilSubtitle,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------
// Fin

class _DoneView extends StatelessWidget {
  const _DoneView({
    super.key,
    required this.rhythm,
    required this.minutes,
    required this.cycles,
    required this.feeling,
    required this.onFeeling,
    required this.onFinish,
  });

  final BreathingRhythm rhythm;
  final int minutes;
  final int cycles;
  final String? feeling;
  final ValueChanged<String> onFeeling;
  final VoidCallback onFinish;

  static const _feelings = [
    ('😌', 'Apaisé·e'),
    ('🙂', 'Un peu mieux'),
    ('😕', 'Encore tendu·e'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: theme.primary,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24.0, top + 30.0, 24.0, bottom + 16.0),
        child: Column(
          children: [
            const Spacer(),
            SizedBox(
              width: 220.0,
              height: 200.0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  for (final (i, (dx, dy, s)) in const [
                    (-95.0, -60.0, 26.0),
                    (92.0, -72.0, 20.0),
                    (100.0, 40.0, 16.0),
                    (-100.0, 50.0, 18.0),
                  ].indexed)
                    Transform.translate(
                      offset: Offset(dx, dy),
                      child: Image.asset('assets/images/deco_etoile.png',
                              width: s, height: s)
                          .animate(delay: (300 + i * 150).ms)
                          .scaleXY(
                              begin: 0.0, end: 1.0, curve: Curves.easeOutBack)
                          .then()
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scaleXY(
                              begin: 1.0,
                              end: 0.75,
                              duration: (900 + i * 200).ms),
                    ),
                  Image.asset(_philCalm, width: 170.0, height: 170.0)
                      .animate()
                      .scaleXY(
                          begin: 0.6,
                          end: 1.0,
                          duration: 600.ms,
                          curve: Curves.easeOutBack)
                      .then()
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .moveY(
                          begin: 0.0,
                          end: -6.0,
                          duration: 1600.ms,
                          curve: Curves.easeInOut),
                ],
              ),
            ),
            const SizedBox(height: 10.0),
            Text('BRAVO !', style: philTitleStyle(context, fontSize: 26.0)),
            const SizedBox(height: 6.0),
            Text(
              'Tu as pris $minutes min pour toi : $cycles cycles de '
              '${rhythm.technique.toLowerCase()}.',
              textAlign: TextAlign.center,
              style: philSubtitleStyle(fontSize: 15.0),
            ),
            const SizedBox(height: 26.0),
            Text('Comment te sens-tu ?',
                style: philCardLabelStyle(context, fontSize: 15.0)),
            const SizedBox(height: 12.0),
            Row(
              children: [
                for (final (i, (emoji, label)) in _feelings.indexed) ...[
                  if (i > 0) const SizedBox(width: 10.0),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => onFeeling(label),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        decoration: BoxDecoration(
                          color: feeling == label ? theme.action : Colors.white,
                          borderRadius:
                              BorderRadius.circular(kPhilButtonRadius),
                          border: Border.all(
                            color:
                                feeling == label ? theme.action : kPhilSoftPink,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(emoji, style: const TextStyle(fontSize: 26.0)),
                            const SizedBox(height: 4.0),
                            Text(
                              accord(label),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: feeling == label
                                    ? Colors.white
                                    : theme.secondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: feeling == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 14.0),
                      child: Text(
                        feeling == _feelings.last.$2
                            ? 'C\'est normal. Reviens respirer avec Phil\' '
                                'dès que tu en as besoin.'
                            : 'Garde cette sensation avec toi aujourd\'hui.',
                        textAlign: TextAlign.center,
                        style: philBodyStyle(context, fontSize: 14.0),
                      ),
                    ),
            ),
            const Spacer(),
            PhilButton(label: 'Terminer', onTap: onFinish),
          ],
        ),
      ),
    );
  }
}
