import 'dart:async';
import 'dart:math' as math;

import '/custom_code/phil_haptics.dart';
import '/backend/daily_missions.dart';
import '/components/phil_speech.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/tester_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Temps qu'il fait sur l'accueil selon les points du jour : le paysage et
/// l'humeur de Phil' changent ensemble.
enum HomeWeather {
  /// Moins de 20 points : il pleut, Phil' est embêté.
  rain(
    'assets/images/accueil_pluie',
    'assets/images/mascotte_humeur_triste.webp',
    Color(0xFF47693D),
    Color(0xFF6E8296),
  ),

  /// De 20 à 49 points : une éclaircie, Phil' reprend le sourire.
  clearing(
    'assets/images/accueil_eclaircie',
    'assets/images/mascotte_humeur_eclaircie.webp',
    Color(0xFF4C6836),
    Color(0xFF969A5E),
  ),

  /// Objectif atteint : grand soleil, Phil' est heureux (cœurs).
  sun(
    'assets/images/accueil_soleil',
    'assets/images/mascotte_humeur_heureuse.webp',
    Color(0xFF9BC136),
    Color(0xFFACB965),
  );

  const HomeWeather(this.landscape, this.mascot, this.grass, this.card);

  /// Paysage en haut de l'accueil, en deux calques (`…_ciel.webp`, opaque,
  /// et `…_collines.webp`, ciel transparent) : les nuages passent derrière
  /// les collines quand le temps change.
  final String landscape;

  String get sky => '${landscape}_ciel.webp';
  String get hills => '${landscape}_collines.webp';

  /// Phil' animé en boucle (fond transparent, même cadrage pour les trois).
  final String mascot;

  /// Herbe du bas du paysage, prolongée sous la page.
  final Color grass;

  /// Encadré « Objectif du jour » : gris-bleu sous la pluie, olive doré à
  /// l'éclaircie, vert clair au soleil.
  final Color card;

  static HomeWeather of(int points) {
    if (points >= kDailyGoalPoints) {
      return sun;
    }
    return points >= 20 ? clearing : rain;
  }
}

/// Temps affiché sur l'accueil (la page principale colore les coins de la
/// barre de navigation avec son herbe).
final homeWeather = ValueNotifier(HomeWeather.rain);

/// Bouton profil caché pendant un changement de temps (la page principale
/// le fait disparaître puis revenir).
final homeChromeHidden = ValueNotifier(false);

/// Phrases de Phil', plusieurs par niveau, accordées à son humeur : sous la
/// pluie il est embêté et demande de l'aide, à l'éclaircie il encourage à
/// continuer, au soleil il remercie et donne rendez-vous demain.
/// `{name}` = prénom.
const _phrases = {
  HomeWeather.rain: [
    'Aujourd\'hui, c\'est *lourd* là-dedans…',
    'Je me sens seul… tu restes *avec moi* ?',
    'On a le droit d\'aller mal. *Et d\'avancer*',
    'Pas besoin d\'être parfait. *Juste là*',
    'Ça va passer. Mais j\'ai *besoin de toi*',
    '{name}, une minute *pour nous* ?',
    'Tout semble gris… on *essaie ensemble* ?',
  ],
  HomeWeather.clearing: [
    'Tu sens ? Quelque chose *s\'apaise*',
    'Je me sens *moins seul*, grâce à toi',
    'Merci de *ne pas lâcher*. Ça compte',
    'Doucement, *on se retrouve*',
    'Rien à prouver. *Continue* juste',
    '{name}, je crois *en nous*',
  ],
  HomeWeather.sun: [
    'Merci {name}. Je me sens *léger*',
    'Aujourd\'hui, tu as pris *soin de toi*',
    'Ce calme, on l\'a *construit ensemble*',
    'Garde cette paix. Je t\'attends *demain*',
    'Merci d\'être *toi*. À demain',
  ],
};

/// Onglet Accueil : « Objectif du jour », humeur de Phil' et missions.
/// Accueil entièrement affiché (voir [DailyGoalsHome.reveal]).
const kHomeRevealAll = 3;

/// Arrivée des collines et de Phil' par le bas, à l'entrée dans l'app
/// (on redescend du ciel).
const kHomeLanding = Duration(milliseconds: 1800);
const _landingRise = 320.0;

/// Écart entre l'apparition de deux missions.
const kHomeMissionStagger = Duration(milliseconds: 280);

/// Ciel de l'accueil, même bleu que le haut du paysage.
const kHomeSky = Color(0xFFC5EFFB);

class DailyGoalsHome extends StatefulWidget {
  const DailyGoalsHome({
    super.key,
    required this.firstName,
    required this.onOpenMission,
    this.topInset = 0.0,
    this.bottomInset = 0.0,
    this.reveal = kHomeRevealAll,
  });

  final String firstName;
  final ValueChanged<DailyMission> onOpenMission;

  /// Arrivée dans l'app (première visite) : les éléments apparaissent un à
  /// un. 0 rien (ciel seul), 1 collines et Phil', 2 sa phrase, 3 l'objectif
  /// du jour et les missions ([kHomeRevealAll]).
  final int reveal;

  /// Hauteur passée sous la barre d'état et l'en-tête (le ciel du paysage
  /// commence tout en haut de l'écran).
  final double topInset;

  /// Hauteur de la barre de navigation posée sur le bas de la page : les
  /// dernières missions défilent au-dessus.
  final double bottomInset;

  @override
  State<DailyGoalsHome> createState() => _DailyGoalsHomeState();
}

class _DailyGoalsHomeState extends State<DailyGoalsHome> {
  /// Points affichés la dernière fois : au retour sur l'accueil, la jauge
  /// monte depuis cette valeur (avec une vibration qui monte aussi).
  static int? _lastShownPoints;

  /// Temps affiché la dernière fois : au retour sur l'accueil, il change
  /// une fois la jauge remplie.
  static HomeWeather? _lastShownWeather;

  /// Le nouveau temps arrive quand la jauge a fini de se remplir
  /// ([_GoalCardState]).
  static const _weatherDelay = Duration(milliseconds: 1750);

  /// Étapes d'un changement de temps ([_changeWeather]).
  static const _hideFade = Duration(milliseconds: 600);
  static const _mascotPause = Duration(milliseconds: 1400);
  static const _profilePause = Duration(milliseconds: 1600);

  final _random = math.Random();
  HomeWeather? _phraseWeather;

  /// Bulle repartie 3 s après la fin de la phrase ([_bubbleStay]) ; elle
  /// revient avec la phrase suivante, ou quand on touche Phil'.
  bool _bubbleGone = false;
  Timer? _bubbleTimer;
  static const _bubbleStay = Duration(seconds: 3);
  String _phrase = '';

  /// Ce que montre chaque élément : le ciel (paysage et encadré), Phil' et
  /// sa phrase changent l'un après l'autre. Null avant le chargement des
  /// missions (le temps des points est alors montré tel quel).
  HomeWeather? _sky;
  HomeWeather? _mascot;
  HomeWeather? _talk;

  /// Dernier temps demandé (points du jour ou démonstration).
  HomeWeather? _requested;
  bool _phraseHidden = false;
  int _sequence = 0;

  /// Démonstration (version de test, appui long sur la 2e mission) :
  /// points affichés à la place des vrais, de 10 à 50.
  int? _demoPoints;

  /// Change à chaque démonstration : le paysage et Phil' repartent de la
  /// pluie sans transition.
  int _demoRun = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Paysages chargés d'avance : pas de trou blanc au changement de temps.
    for (final weather in HomeWeather.values) {
      precacheImage(AssetImage(weather.sky), context);
      precacheImage(AssetImage(weather.hills), context);
    }
  }

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    _sequence++;
    homeChromeHidden.value = false;
    if (_demoPoints != null) {
      // La démonstration ne compte pas : au retour, les vrais points.
      _lastShownPoints = null;
      _lastShownWeather = null;
    }
    super.dispose();
  }

  /// Démonstration : retour à 0 point ; la jauge redescend et la pluie
  /// revient (même enchaînement qu'un changement de temps).
  void _resetDemo() {
    PhilHaptics.mediumImpact();
    setState(() => _demoPoints = 0);
  }

  /// Démonstration complète : la jauge repart de 10 points sous la pluie,
  /// monte à 50, puis le temps passe de la pluie au soleil.
  void _playDemo() {
    PhilHaptics.mediumImpact();
    _bubbleTimer?.cancel();
    _sequence++;
    homeChromeHidden.value = false;
    _lastShownPoints = 10;
    setState(() {
      _demoRun++;
      _demoPoints = 10;
      _sky = HomeWeather.rain;
      _mascot = HomeWeather.rain;
      _talk = HomeWeather.rain;
      _requested = HomeWeather.rain;
      _phraseHidden = false;
      _bubbleGone = false;
    });
    _publish(HomeWeather.rain);
    final run = _demoRun;
    Future.delayed(const Duration(milliseconds: 1500), () {
      // Pas si la démonstration a été relancée ou remise à 0 entre-temps.
      if (mounted && run == _demoRun && _demoPoints == 10) {
        setState(() => _demoPoints = 50);
      }
    });
  }

  /// Suit le temps demandé [target]. Au premier affichage, le dernier temps
  /// vu (ou [target]) est montré directement ; ensuite chaque changement
  /// passe par [_changeWeather], une fois la jauge remplie si le temps
  /// s'améliore, aussitôt sinon (nouveau jour, mode test).
  void _follow(HomeWeather target) {
    if (!DailyMissions.instance.isReady && _demoPoints == null) {
      return;
    }
    if (_sky == null) {
      final first = _lastShownWeather ?? target;
      _sky = first;
      _mascot = first;
      _talk = first;
      _requested = first;
      _publish(first);
    }
    if (target == _requested) {
      return;
    }
    _requested = target;
    final run = ++_sequence;
    if (target == _sky && target == _mascot && target == _talk) {
      // Retour au temps affiché : on réaffiche ce qui était caché.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && run == _sequence) {
          setState(() => _phraseHidden = false);
          homeChromeHidden.value = false;
        }
      });
      return;
    }
    final delay = target.index > _sky!.index ? _weatherDelay : Duration.zero;
    _changeWeather(target, delay, run);
  }

  /// Temps affiché, donné à la page principale (herbe autour de la barre de
  /// navigation) et gardé pour le prochain retour sur l'accueil.
  void _publish(HomeWeather weather) {
    _lastShownWeather = weather;
    if (homeWeather.value != weather) {
      // Jamais pendant une construction : la page principale se reconstruit.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        homeWeather.value = weather;
      });
    }
  }

  /// Changement de temps, une étape après l'autre : la phrase et le bouton
  /// profil disparaissent, le temps change, puis Phil' change d'humeur, sa
  /// nouvelle phrase apparaît et enfin le bouton profil revient.
  Future<void> _changeWeather(
      HomeWeather target, Duration delay, int run) async {
    bool stopped() => !mounted || run != _sequence;

    await Future.delayed(delay);
    if (stopped()) return;
    setState(() => _phraseHidden = true);
    homeChromeHidden.value = true;

    await Future.delayed(_hideFade);
    if (stopped()) return;
    setState(() => _sky = target);
    _publish(target);

    await Future.delayed(_weatherChange);
    if (stopped()) return;
    setState(() => _mascot = target);

    await Future.delayed(_mascotPause);
    if (stopped()) return;
    _bubbleTimer?.cancel();
    setState(() {
      _talk = target;
      _phraseHidden = false;
      _bubbleGone = false;
    });

    await Future.delayed(_profilePause);
    if (stopped()) return;
    homeChromeHidden.value = false;
  }

  /// Phil' a fini de parler : la bulle part après [_bubbleStay].
  void _onPhraseDone() {
    _bubbleTimer?.cancel();
    _bubbleTimer = Timer(_bubbleStay, () {
      if (mounted) {
        setState(() => _bubbleGone = true);
      }
    });
  }

  /// Phil' touché : il redit quelque chose (une autre phrase de son humeur).
  void _talkAgain() {
    if (!_bubbleGone || _phraseHidden) {
      return;
    }
    _bubbleTimer?.cancel();
    setState(() {
      _phraseWeather = null;
      _bubbleGone = false;
    });
  }

  /// Choisit une nouvelle phrase quand l'humeur de Phil' change (jamais la
  /// même deux fois de suite).
  String _phraseFor(HomeWeather mood) {
    if (mood != _phraseWeather) {
      _phraseWeather = mood;
      final all = _phrases[mood]!
          .where((p) => widget.firstName.isNotEmpty || !p.contains('{name}'))
          .map((p) => p.replaceAll('{name}', widget.firstName))
          .toList();
      final options =
          all.length > 1 ? all.where((p) => p != _phrase).toList() : all;
      _phrase = options[_random.nextInt(options.length)];
    }
    return _phrase;
  }

  /// Point de départ de la jauge : les points affichés la dernière fois
  /// (la jauge anime la différence).
  int _gaugeStart(int points) {
    if (!DailyMissions.instance.isReady) {
      return points;
    }
    final from = _lastShownPoints ?? points;
    _lastShownPoints = points;
    return from;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DailyMissions.instance,
      builder: (context, _) {
        final missions = DailyMissions.instance;
        final points = _demoPoints ?? missions.points;
        final target = HomeWeather.of(points);
        _follow(target);
        final weather = _sky ?? target;
        // Phil' parle selon son humeur affichée (pas avant qu'elle change).
        final phrase = _phraseFor(_talk ?? target);
        final reveal = widget.reveal;

        // Toute la page défile, paysage compris : Phil' reste posé sur sa
        // colline.
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: weather == HomeWeather.rain
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: SingleChildScrollView(
            // Pas de rebond en haut : le ciel ne se décolle pas.
            physics: const ClampingScrollPhysics(),
            // Au moins la hauteur de l'écran : l'herbe des collines va
            // jusqu'en bas, même pendant l'arrivée depuis le ciel.
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minHeight: MediaQuery.sizeOf(context).height),
              child: Stack(
                children: [
                  Positioned(
                    top: 0.0,
                    left: 0.0,
                    right: 0.0,
                    // Arrivée depuis le ciel de l'introduction : le ciel du
                    // paysage apparaît sur place en fondu, les collines (avec
                    // leur herbe et Phil') montent du bas.
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: reveal >= 1 ? 1.0 : 0.0),
                      duration: kHomeLanding,
                      builder: (context, landing, _) => _HomeScenery(
                          key: ValueKey(_demoRun),
                          weather: weather,
                          mascot: _mascot ?? target,
                          landing: landing),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24.0, widget.topInset + 4.0,
                        24.0, widget.bottomInset + 20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Bulle de Phil' au-dessus de sa tête, puis sa place
                        // (il est dessiné avec le paysage, [_HomeScenery]).
                        // Toucher Phil' le fait reparler.
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _talkAgain,
                          child: SizedBox(
                            height: 208.0,
                            child: Stack(
                              children: [
                                // Construite à son apparition : Phil' commence
                                // alors à parler. Cachée pendant un changement de
                                // temps.
                                if (reveal >= 2)
                                  Align(
                                    alignment: Alignment.topCenter,
                                    child: Transform.translate(
                                      // Pointe de la bulle vers Phil'. Remontée
                                      // à côté du bouton profil (la bulle
                                      // étroite ne le touche pas) : elle ne
                                      // cache pas sa tête.
                                      offset: Offset(
                                          (_mascotX - 0.5) *
                                              MediaQuery.sizeOf(context).width,
                                          -24.0),
                                      child: AnimatedOpacity(
                                        opacity: _phraseHidden || _bubbleGone
                                            ? 0.0
                                            : 1.0,
                                        duration: _hideFade,
                                        curve: Curves.easeInOut,
                                        // Bulle étroite, au-dessus de Phil'.
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                              maxWidth: 240.0),
                                          child: PhilBubble(
                                            tail: AxisDirection.down,
                                            shadow: false,
                                            // Texte noir seulement, mots mis en
                                            // valeur compris.
                                            child: PhilSpeechText(
                                              phrase,
                                              key: ValueKey(phrase),
                                              textAlign: TextAlign.center,
                                              highlightColor: Colors.black,
                                              maxLines: 2,
                                              onDone: _onPhraseDone,
                                              style: philSpeechStyle(context,
                                                      fontSize: 16.0)
                                                  .copyWith(
                                                      color: Colors.black),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18.0),
                        _Appear(
                          visible: reveal >= 3,
                          child: _GoalCard(
                              // Démonstration : la jauge repart de 10 points.
                              key: ValueKey(_demoRun),
                              points: points,
                              from: _gaugeStart(points),
                              color: weather.card,
                              // Version de test : appui long sur la cible pour
                              // retomber à 0 point, sous la pluie.
                              onTargetLongPress:
                                  kTesterTools ? _resetDemo : null),
                        ),
                        const SizedBox(height: 18.0),
                        for (final (i, mission) in kDailyMissions.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: reveal < 3
                                // Place gardée : rien ne bouge à l'apparition.
                                ? Visibility.maintain(
                                    visible: false,
                                    child: _MissionCard(
                                      mission: mission,
                                      done: false,
                                      progress: 0,
                                      onTap: () {},
                                    ),
                                  )
                                : _MissionCard(
                                    mission: mission,
                                    done: missions.isDone(mission),
                                    progress: missions.progress(mission),
                                    onTap: () {
                                      widget.onOpenMission(mission);
                                    },
                                    // Version de test : appui long sur la 2e
                                    // mission pour voir toute l'animation.
                                    onLongPress: kTesterTools && i == 1
                                        ? _playDemo
                                        : null,
                                  )
                                    .animate(
                                        delay: kHomeMissionStagger * (i + 1))
                                    .fadeIn(
                                        duration: 700.ms, curve: Curves.easeOut)
                                    .slideY(
                                        begin: 0.2,
                                        end: 0.0,
                                        duration: 800.ms,
                                        curve: Curves.easeOutCubic),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Apparition douce d'un élément de l'accueil : il glisse un peu vers le
/// haut en fondu. Sa place est gardée avant qu'il apparaisse.
class _Appear extends StatelessWidget {
  const _Appear({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Lent et doux : aucun rebond.
    const duration = Duration(milliseconds: 1300);
    return AnimatedSlide(
      offset: Offset(0.0, visible ? 0.0 : 0.12),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: duration,
        curve: Curves.easeInOut,
        child: child,
      ),
    );
  }
}

/// Arrivée sur l'accueil depuis le ciel de l'introduction ([t] de 0 à 1).
/// Le ciel du paysage (et la pluie, la lumière) apparaît sur place en fondu
/// par-dessus le ciel bleu ; les collines, leur herbe et Phil' montent du
/// bas d'un seul bloc. Aucun bord de paysage ne se voit.
class _Landing {
  const _Landing(this.t);

  final double t;

  // Toujours les mêmes widgets, même une fois arrivé : Phil' et le
  // paysage gardent leur état (et leurs animations).
  Widget sky(Widget child) => Opacity(
        opacity:
            Curves.easeInOut.transform(const Interval(0.0, 0.75).transform(t)),
        child: child,
      );

  Widget hills(Widget child) => Transform.translate(
        offset: Offset(
            0.0, _landingRise * (1.0 - Curves.easeOutCubic.transform(t))),
        child: Opacity(
          opacity: const Interval(0.0, 0.3).transform(t),
          child: child,
        ),
      );
}

/// Ancien fond de l'accueil, encore utilisé par l'introduction et
/// l'onboarding : paysage ensoleillé prolongé par le vert de sa dernière
/// colline.
const kHomeLandscape = 'assets/images/home_paysage.png';
const kHomeGrass = Color(0xFFD8D773);

const _gaugeColor = Color(0xFFEB4F6C);

/// Changement de temps du paysage : les nuages s'en vont (ou arrivent),
/// la lumière change, la pluie s'arrête petit à petit.
const _weatherChange = Duration(milliseconds: 4500);

/// Changement d'humeur de Phil' (saut et rebond), une fois le ciel changé.
const _mascotFade = Duration(milliseconds: 1300);

/// Bande de la phrase de Phil', en fractions de la hauteur du paysage : la
/// pluie animée n'y passe pas.
const _phraseTop = 0.13;
const _phraseBottom = 0.24;

/// Hauteur des paysages pour une largeur de 1.
const _landscapeRatio = 1670.0 / 941.0;

/// Phil' posé pile sur le sommet de la colline principale (celle de devant),
/// en fractions du paysage : centre, ligne où il est posé (crête de la
/// colline), largeur de son image.
const _mascotX = 0.52;
const _mascotGround = 0.425;
const _mascotWidth = 0.47;

/// Dans les images de Phil' (540 × 580), la ligne où il est posé.
const _mascotGroundInImage = 572.0 / 540.0;

/// Paysage animé et Phil' posé sur sa colline.
class _HomeScenery extends StatelessWidget {
  const _HomeScenery({
    super.key,
    required this.weather,
    required this.mascot,
    this.landing = 1.0,
  });

  /// Temps du paysage.
  final HomeWeather weather;

  /// Humeur de Phil' (elle change après le paysage).
  final HomeWeather mascot;

  /// Arrivée depuis le ciel de l'introduction, de 0 à 1 (voir
  /// [_Landing]).
  final double landing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final mascotWidth = width * _mascotWidth;
        final landing = _Landing(this.landing);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            _WeatherLandscape(weather: weather, landing: landing),
            Positioned(
              left: width * _mascotX - mascotWidth / 2,
              top: width * _landscapeRatio * _mascotGround -
                  mascotWidth * _mascotGroundInImage,
              width: mascotWidth,
              child: landing
                  .hills(_HomeMascot(weather: mascot, width: mascotWidth)),
            ),
          ],
        );
      },
    );
  }
}

/// Paysage du temps qu'il fait, animé ([_WeatherPainter]) et prolongé par
/// son herbe.
///
/// Changement de temps : le ciel le plus beau est dessous ; par-dessus, le
/// ciel le plus gris est poussé par le vent vers la gauche et se dégage
/// depuis la droite (le soleil apparaît en premier), derrière les collines.
/// Les collines s'éclairent ensuite en fondu, la pluie s'arrête goutte après
/// goutte et la lumière grandit. Quand le temps se gâte, c'est l'inverse.
class _WeatherLandscape extends StatefulWidget {
  const _WeatherLandscape({required this.weather, required this.landing});

  final HomeWeather weather;
  final _Landing landing;

  @override
  State<_WeatherLandscape> createState() => _WeatherLandscapeState();
}

class _WeatherLandscapeState extends State<_WeatherLandscape>
    with TickerProviderStateMixin {
  late HomeWeather _from = widget.weather;
  late HomeWeather _to = widget.weather;
  late final _change =
      AnimationController(vsync: this, duration: _weatherChange, value: 1.0);

  /// Temps écoulé, en secondes (sans boucle : rien ne saute).
  final _time = ValueNotifier(0.0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _time.value = elapsed.inMicroseconds / 1e6;
    })
      ..start();
  }

  /// Étape du changement de temps : temps le plus gris, le plus beau, part
  /// du plus beau (1 hors changement), et éclairage des collines.
  ({
    bool changing,
    HomeWeather worse,
    HomeWeather better,
    double part,
    double hills,
  }) get _step {
    final t = Curves.easeInOut.transform(_change.value);
    final changing = _from != _to && _change.value < 1.0;
    final improving = _from.index < _to.index;
    // Part du plus beau temps : monte quand le temps s'améliore.
    final part = !changing ? 1.0 : (improving ? t : 1.0 - t);
    return (
      changing: changing,
      worse: !changing || improving ? _from : _to,
      better: !changing || improving ? _to : _from,
      part: part,
      hills: const Interval(0.25, 0.9).transform(part),
    );
  }

  @override
  void didUpdateWidget(_WeatherLandscape old) {
    super.didUpdateWidget(old);
    if (widget.weather != _to) {
      // Changement en cours : on repart du temps le plus visible.
      _from = _change.value < 0.5 ? _from : _to;
      _to = widget.weather;
      _change.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    _change.dispose();
    super.dispose();
  }

  /// Collines prolongées par leur herbe.
  Widget _hills(HomeWeather weather) => Column(
        children: [
          Image.asset(weather.hills,
              fit: BoxFit.fitWidth, width: double.infinity),
          Container(height: 900.0, color: weather.grass),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return AnimatedBuilder(
          animation: _change,
          builder: (context, _) {
            final (
              :changing,
              :worse,
              :better,
              :part,
              :hills,
            ) = _step;

            // Le ciel gris se dégage de droite à gauche (bord flou), et part
            // avec le vent une fois son bord droit effacé.
            final edge = 1.35 - 1.7 * part;
            final drift = math.max(0.0, (part - 0.21) / 0.79);
            final shown = changing ? better : _to;

            final landing = widget.landing;
            return Stack(
              children: [
                landing.sky(
                    Image.asset(shown.sky, fit: BoxFit.fitWidth, width: width)),
                if (changing && edge > 0.0)
                  ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => LinearGradient(
                      colors: const [
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                        Colors.transparent,
                      ],
                      stops: [
                        0.0,
                        (edge - 0.35).clamp(0.0, 1.0),
                        edge.clamp(0.0, 1.0),
                        1.0,
                      ],
                    ).createShader(bounds),
                    child: ClipRect(
                      child: Transform.translate(
                        offset: Offset(-0.35 * width * drift, 0.0),
                        child: Image.asset(worse.sky,
                            fit: BoxFit.fitWidth, width: width),
                      ),
                    ),
                  ),
                landing.hills(_hills(shown)),
                if (changing && hills < 1.0)
                  Opacity(opacity: 1.0 - hills, child: _hills(worse)),
                Positioned.fill(
                  child: IgnorePointer(
                    child: landing.sky(RepaintBoundary(
                      child: CustomPaint(
                        painter: _WeatherPainter(
                          worse: worse,
                          better: better,
                          part: part,
                          time: _time,
                        ),
                      ),
                    )),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Phil' (son humeur). Changement d'humeur comme un petit personnage
/// animé : il se tasse, saute en s'étirant et change de tête en l'air,
/// retombe en s'écrasant puis rebondit. Quand le temps s'améliore, une
/// gerbe d'étincelles part de lui ; quand il se gâte, il saute à peine.
class _HomeMascot extends StatefulWidget {
  const _HomeMascot({required this.weather, required this.width});

  final HomeWeather weather;
  final double width;

  @override
  State<_HomeMascot> createState() => _HomeMascotState();
}

class _HomeMascotState extends State<_HomeMascot>
    with SingleTickerProviderStateMixin {
  late HomeWeather _old = widget.weather;
  late final _morph =
      AnimationController(vsync: this, duration: _mascotFade, value: 1.0);
  int _run = 0;

  @override
  void didUpdateWidget(_HomeMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.weather != oldWidget.weather) {
      _old = oldWidget.weather;
      _morph.forward(from: 0.0);
      // Petit choc quand il retombe sur sa colline.
      final run = ++_run;
      Future.delayed(_mascotFade * 0.65, () {
        if (mounted && run == _run) {
          PhilHaptics.lightImpact();
        }
      });
    }
  }

  @override
  void dispose() {
    _morph.dispose();
    super.dispose();
  }

  // Les cœurs qui montent s'effacent avant d'atteindre la phrase.
  Widget _image(HomeWeather weather) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.white],
          stops: [0.3, 0.43],
        ).createShader(bounds),
        child: Image.asset(
          weather.mascot,
          width: widget.width,
          gaplessPlayback: true,
        ),
      );

  /// Étirement (largeur, hauteur) et saut (fraction de la largeur, vers le
  /// haut) à l'instant [t] du changement.
  static ({double sx, double sy, double dy}) _motion(double t, bool happy) {
    // Moins d'élan quand le temps se gâte.
    final amp = happy ? 1.0 : 0.5;
    final jump = happy ? 0.1 : 0.025;
    double seg(double a, double b, Curve curve) =>
        curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
    double lerp(double a, double b, double p) =>
        1.0 + ((a - 1.0) + ((b - 1.0) - (a - 1.0)) * p) * amp;

    if (t < 0.25) {
      // Il se tasse pour prendre son élan.
      final p = seg(0.0, 0.25, Curves.easeOut);
      return (sx: lerp(1.0, 1.1, p), sy: lerp(1.0, 0.86, p), dy: 0.0);
    }
    if (t < 0.45) {
      // Il saute en s'étirant (et change de tête en l'air).
      final p = seg(0.25, 0.45, Curves.easeOut);
      return (sx: lerp(1.1, 0.92, p), sy: lerp(0.86, 1.14, p), dy: jump * p);
    }
    if (t < 0.65) {
      // Il retombe.
      final p = seg(0.45, 0.65, Curves.easeIn);
      return (
        sx: lerp(0.92, 1.0, p),
        sy: lerp(1.14, 1.0, p),
        dy: jump * (1.0 - p),
      );
    }
    if (t < 0.78) {
      // Il s'écrase en touchant la colline.
      final p = seg(0.65, 0.78, Curves.easeOut);
      return (sx: lerp(1.0, 1.08, p), sy: lerp(1.0, 0.92, p), dy: 0.0);
    }
    // Il rebondit et se stabilise.
    final p = seg(0.78, 1.0, const ElasticOutCurve(0.5));
    return (sx: lerp(1.08, 1.0, p), sy: lerp(0.92, 1.0, p), dy: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _morph,
      builder: (context, _) {
        final t = _morph.value;
        // Même arbre de widgets avant, pendant et après : l'animation de
        // Phil' ne repart pas de zéro à la fin du saut.
        final changing = t < 1.0 && _old != widget.weather;
        final happy = changing && widget.weather.index > _old.index;
        final m = changing ? _motion(t, happy) : (sx: 1.0, sy: 1.0, dy: 0.0);
        // Changement de tête rapide, au sommet du saut.
        final swap = changing ? ((t - 0.36) / 0.1).clamp(0.0, 1.0) : 1.0;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Transform.translate(
              offset: Offset(0.0, -m.dy * widget.width),
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(m.sx, m.sy, 1.0),
                child: Stack(
                  children: [
                    if (swap < 1.0)
                      Opacity(
                        key: ValueKey(_old),
                        opacity: 1.0 - swap,
                        child: _image(_old),
                      ),
                    Opacity(
                      key: ValueKey(widget.weather),
                      opacity: swap,
                      child: _image(widget.weather),
                    ),
                  ],
                ),
              ),
            ),
            if (happy)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _SparklePainter(t)),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Étincelles qui jaillissent de Phil' quand il retrouve le sourire.
class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final p = ((t - 0.38) / 0.47).clamp(0.0, 1.0);
    if (p <= 0.0 || p >= 1.0) {
      return;
    }
    // Centre du corps de Phil' dans son image.
    final center = Offset(size.width * 0.5, size.height * 0.75);
    final spread = Curves.easeOutCubic.transform(p);
    final paint = Paint();
    const count = 10;
    for (var i = 0; i < count; i++) {
      // Vers les côtés et le haut, jamais vers la colline.
      final angle = math.pi + (i + 0.5) * math.pi / count;
      final distance = size.width * (0.22 + 0.2 * spread + 0.04 * (i % 3));
      final position = center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance * 0.8);
      paint.color = (i.isEven ? Colors.white : const Color(0xFFFFF3B0))
          .withValues(alpha: 1.0 - p);
      final r = (i.isEven ? 3.2 : 2.4) * (1.0 - 0.4 * p);
      // Petite étoile à quatre branches.
      canvas.drawPath(
        Path()
          ..moveTo(position.dx, position.dy - r * 2)
          ..quadraticBezierTo(
              position.dx, position.dy, position.dx + r * 2, position.dy)
          ..quadraticBezierTo(
              position.dx, position.dy, position.dx, position.dy + r * 2)
          ..quadraticBezierTo(
              position.dx, position.dy, position.dx - r * 2, position.dy)
          ..quadraticBezierTo(
              position.dx, position.dy, position.dx, position.dy - r * 2)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

/// Animation du paysage : pluie et ronds dans les flaques, lumière dorée
/// de l'éclaircie (et quelques gouttes), soleil qui rayonne et grains de
/// lumière qui flottent. Pendant un changement de temps, les effets des deux
/// temps se mêlent selon [part].
class _WeatherPainter extends CustomPainter {
  _WeatherPainter({
    required this.worse,
    required this.better,
    required this.part,
    required this.time,
  }) : super(repaint: time);

  final HomeWeather worse;
  final HomeWeather better;

  /// Part du plus beau temps (1 hors changement).
  final double part;

  /// Temps écoulé, en secondes.
  final ValueListenable<double> time;

  /// Nombre pseudo-aléatoire stable entre 0 et 1.
  static double _noise(int i, int salt) {
    final v = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = this.time.value;
    final landscape = size.width * _landscapeRatio;
    if (worse != better && part < 1.0) {
      _paintWeather(canvas, size, landscape, time, worse, 1.0 - part);
    }
    if (part > 0.0) {
      _paintWeather(canvas, size, landscape, time, better, part);
    }
  }

  /// Effets de [weather], de [amount] 0 (absents) à 1 (complets).
  void _paintWeather(Canvas canvas, Size size, double landscape, double time,
      HomeWeather weather, double amount) {
    switch (weather) {
      case HomeWeather.rain:
        _paintRain(canvas, size, landscape, time,
            count: 70, opacity: 0.38, amount: amount);
        _paintRipples(canvas, size, landscape, time, amount);
      case HomeWeather.clearing:
        _paintGlow(canvas, size, landscape, time,
            center: const Offset(0.62, 0.165),
            radius: 0.42,
            color: const Color(0xFFFFE3A0),
            strength: 0.32,
            amount: amount);
        _paintRain(canvas, size, landscape, time,
            count: 14, opacity: 0.22, amount: amount);
      case HomeWeather.sun:
        _paintSunRays(canvas, size, landscape, time, amount);
        _paintGlow(canvas, size, landscape, time,
            center: const Offset(0.665, 0.12),
            radius: 0.2,
            color: const Color(0xFFFFF6C4),
            strength: 0.5,
            amount: amount);
        _paintMotes(canvas, size, landscape, time, amount);
    }
  }

  /// Traits de pluie penchés, comme ceux du dessin.
  void _paintRain(Canvas canvas, Size size, double landscape, double time,
      {required int count, required double opacity, required double amount}) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;
    final fall = size.height + 40.0;
    for (var i = 0; i < count; i++) {
      // La pluie s'arrête (ou commence) goutte après goutte.
      if (_noise(i, 14) > amount) {
        continue;
      }
      final speed = 520.0 + 260.0 * _noise(i, 1);
      final length = 12.0 + 10.0 * _noise(i, 2);
      final y = (_noise(i, 3) * fall + time * speed) % fall - 20.0;
      final x = (_noise(i, 4) * (size.width + 60.0)) - 0.25 * y;
      final wrapped = x % (size.width + 60.0) - 10.0;
      // Pas de gouttes derrière la phrase de Phil'.
      if (y > _phraseTop * landscape - length &&
          y < _phraseBottom * landscape) {
        continue;
      }
      paint.color =
          Colors.white.withValues(alpha: opacity * (0.6 + 0.4 * _noise(i, 5)));
      canvas.drawLine(Offset(wrapped, y),
          Offset(wrapped - 0.25 * length, y + length), paint);
    }
  }

  /// Ronds qui s'élargissent là où tombent les gouttes, sur l'herbe.
  void _paintRipples(
      Canvas canvas, Size size, double landscape, double time, double amount) {
    const cycle = 1.8;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 9; i++) {
      final t = time / cycle + _noise(i, 6);
      final round = t.floor();
      final p = t - round;
      final x = _noise(round * 9 + i, 7) * size.width;
      final y = landscape * (0.44 + 0.5 * _noise(round * 9 + i, 8));
      final radius = 4.0 + 12.0 * p;
      paint.color = Colors.white.withValues(alpha: 0.45 * (1.0 - p) * amount);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x, y), width: radius * 2, height: radius * 0.7),
          paint);
    }
  }

  /// Halo lumineux qui respire doucement.
  void _paintGlow(Canvas canvas, Size size, double landscape, double time,
      {required Offset center,
      required double radius,
      required Color color,
      required double strength,
      required double amount}) {
    final c = Offset(center.dx * size.width, center.dy * landscape);
    final breath = 0.5 + 0.5 * math.sin(time * 2 * math.pi / 5.0);
    // La lumière grandit en apparaissant.
    final r =
        radius * size.width * (0.92 + 0.08 * breath) * (0.4 + 0.6 * amount);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          color.withValues(alpha: strength * (0.7 + 0.3 * breath) * amount),
          color.withValues(alpha: 0.0),
        ]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  /// Rayons du soleil qui tournent très lentement.
  void _paintSunRays(
      Canvas canvas, Size size, double landscape, double time, double amount) {
    final c = Offset(0.665 * size.width, 0.12 * landscape);
    final length = 0.42 * size.width * (0.3 + 0.7 * amount);
    final rect = Rect.fromCircle(center: c, radius: length);
    final paint = Paint()
      ..shader = RadialGradient(colors: [
        const Color(0xFFFFF3B0).withValues(alpha: 0.32 * amount),
        const Color(0xFFFFF3B0).withValues(alpha: 0.0),
      ]).createShader(rect);
    const rays = 10;
    final turn = time * 2 * math.pi / 80.0;
    for (var i = 0; i < rays; i++) {
      final angle = turn + i * 2 * math.pi / rays;
      const half = 0.09;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(c.dx + length * math.cos(angle - half),
              c.dy + length * math.sin(angle - half))
          ..lineTo(c.dx + length * math.cos(angle + half),
              c.dy + length * math.sin(angle + half))
          ..close(),
        paint,
      );
    }
  }

  /// Grains de lumière qui montent en se balançant et scintillent.
  void _paintMotes(
      Canvas canvas, Size size, double landscape, double time, double amount) {
    final paint = Paint();
    final top = 0.22 * landscape;
    final span = size.height - top;
    for (var i = 0; i < 16; i++) {
      final speed = 12.0 + 14.0 * _noise(i, 9);
      final y = top + span - (_noise(i, 10) * span + time * speed) % span;
      final x = _noise(i, 11) * size.width +
          10.0 * math.sin(time * (0.6 + _noise(i, 12)) + i);
      final twinkle = 0.5 + 0.5 * math.sin(time * 2.2 + i * 1.7);
      paint.color =
          Colors.white.withValues(alpha: (0.25 + 0.45 * twinkle) * amount);
      canvas.drawCircle(Offset(x, y), 1.6 + 1.4 * _noise(i, 13), paint);
    }
  }

  @override
  bool shouldRepaint(_WeatherPainter old) =>
      old.worse != worse || old.better != better || old.part != part;
}

/// Encadré « Objectif du jour ». Quand les points augmentent, après un court
/// temps pour que l'utilisateur le voie : la jauge se remplit en brillant,
/// le compteur défile, un « + N pts » s'envole, l'encadré rebondit, et une
/// vibration monte avec la jauge.
class _GoalCard extends StatefulWidget {
  const _GoalCard({
    super.key,
    required this.points,
    required this.from,
    required this.color,
    this.onTargetLongPress,
  });

  final int points;
  final int from;

  /// Couleur du temps qu'il fait ([HomeWeather.card]).
  final Color color;

  /// Appui long sur la cible (version de test).
  final VoidCallback? onTargetLongPress;

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> with TickerProviderStateMixin {
  static const _delay = Duration(milliseconds: 450);
  static const _fill = Duration(milliseconds: 1300);

  late final _progress = AnimationController(vsync: this, duration: _fill);
  late final _bump = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650));

  /// Points de départ et d'arrivée de l'animation en cours.
  late int _start = widget.from;
  late int _end = widget.points;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _progress.value = 1.0;
    if (widget.points > widget.from) {
      _animate(widget.from, widget.points);
    }
  }

  @override
  void didUpdateWidget(_GoalCard old) {
    super.didUpdateWidget(old);
    if (widget.points != old.points) {
      // Points gagnés pendant que l'accueil est affiché : la jauge part de
      // ce qu'elle montre.
      final shown = _shownPoints;
      if (widget.points > shown) {
        _animate(shown.round(), widget.points);
      } else if (widget.onTargetLongPress != null) {
        // Démonstration : la jauge redescend doucement.
        _run++;
        setState(() {
          _start = shown.round();
          _end = widget.points;
        });
        _progress.forward(from: 0.0);
      } else {
        setState(() {
          _start = widget.points;
          _end = widget.points;
        });
      }
    }
  }

  double get _shownPoints =>
      _start +
      (_end - _start) * Curves.easeInOutCubic.transform(_progress.value);

  Future<void> _animate(int from, int to) async {
    final run = ++_run;
    setState(() {
      _start = from;
      _end = to;
    });
    _progress.value = 0.0;
    await Future.delayed(_delay);
    if (!mounted || run != _run) {
      return;
    }
    PhilHaptics.progress(duration: _fill);
    await _progress.forward(from: 0.0);
    if (!mounted || run != _run) {
      return;
    }
    _bump.forward(from: 0.0);
  }

  @override
  void dispose() {
    _progress.dispose();
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_progress, _bump]),
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_progress.value);
        final shown = _start + (_end - _start) * t;
        final filling = _progress.isAnimating;
        // Rebond de l'encadré une fois la jauge remplie.
        final bump = 1.0 + 0.06 * math.sin(math.pi * _bump.value);
        final gained = _end - _start;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Transform.scale(
              scale: bump,
              // Change de couleur avec le paysage.
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 2500),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.fromLTRB(16.0, 12.0, 18.0, 16.0),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(22.0),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onLongPress: widget.onTargetLongPress,
                          child: Transform.rotate(
                            angle:
                                filling ? 0.12 * math.sin(t * math.pi * 6) : 0,
                            child: Image.asset('assets/images/deco_cible.png',
                                width: 40.0, height: 40.0),
                          ),
                        ),
                        const SizedBox(width: 10.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Objectif du jour',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 17.0,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                              // Jour du programme de la semaine.
                              Text(
                                'Jour ${DailyMissions.instance.weekDay + 1} / 7',
                                style: GoogleFonts.poppins(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Transform.scale(
                          scale: filling ? 1.15 : bump,
                          child: Text(
                            '${shown.round()} /$kDailyGoalPoints pts',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 15.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10.0),
                    _Gauge(
                      value: (shown / kDailyGoalPoints).clamp(0.0, 1.0),
                      glowing: filling,
                    ),
                  ],
                ),
              ),
            ),
            // « + N pts » qui s'envole au-dessus de l'encadré.
            if (gained > 0 && (filling || _bump.isAnimating))
              Positioned(
                right: 18.0,
                top: -30.0 - 26.0 * (filling ? t : 1.0),
                child: Opacity(
                  opacity:
                      filling ? (t < 0.15 ? t / 0.15 : 1.0) : 1.0 - _bump.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 5.0),
                    decoration: BoxDecoration(
                      color: _gaugeColor,
                      borderRadius: BorderRadius.circular(100.0),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 8.0,
                            offset: Offset(0, 3)),
                      ],
                    ),
                    child: Text(
                      '+ $gained pts',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 15.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Jauge blanche remplie de rose, avec un reflet clair et, pendant qu'elle
/// se remplit, une lueur au bout.
class _Gauge extends StatelessWidget {
  const _Gauge({required this.value, required this.glowing});

  final double value;
  final bool glowing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
      ),
      padding: const EdgeInsets.all(2.0),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value,
        child: Container(
          decoration: BoxDecoration(
            color: _gaugeColor,
            borderRadius: BorderRadius.circular(20.0),
            boxShadow: glowing
                ? const [
                    BoxShadow(
                        color: Color(0x99FF3D69),
                        blurRadius: 10.0,
                        spreadRadius: 1.0),
                  ]
                : null,
          ),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.fromLTRB(6.0, 2.0, 6.0, 0.0),
          child: Container(
            height: 3.0,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4.0),
            ),
          ),
        ),
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({
    required this.mission,
    required this.done,
    required this.progress,
    required this.onTap,
    this.onLongPress,
  });

  final DailyMission mission;
  final bool done;
  final int progress;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22.0),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1A5B6620),
                blurRadius: 10.0,
                offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            Image.asset(mission.icon, width: 44.0, height: 44.0),
            const SizedBox(width: 14.0),
            Expanded(
              child: Column(
                children: [
                  Text(
                    mission.title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  if (mission.target > 1 && !done)
                    Text(
                      '$progress/${mission.target}',
                      style: GoogleFonts.poppins(
                        color: theme.secondary.withValues(alpha: 0.5),
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10.0),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: done
                  ? Container(
                      key: const ValueKey('done'),
                      width: 34.0,
                      height: 34.0,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9.0),
                        border: Border.all(color: const Color(0xFFE7E8EE)),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xFFE7E8EE), offset: Offset(2, 2)),
                        ],
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Color(0xFF2E9E5B), size: 24.0),
                    )
                  : Column(
                      key: const ValueKey('todo'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset('assets/images/deco_piece_coeur.png',
                            width: 26.0, height: 26.0),
                        Text(
                          '+ ${mission.points} pt',
                          style: GoogleFonts.poppins(
                            color: theme.action,
                            fontSize: 16.0,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
