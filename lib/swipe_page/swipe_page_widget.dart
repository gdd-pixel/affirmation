import '/components/onboarding_paywall.dart' show enforceLapsedPaywall;
import '/backend/user_stats.dart';
import '/components/splash_image.dart';
import '/custom_code/phil_haptics.dart';
import '/backend/grammatical_gender.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/daily_missions.dart';
import '/backend/notification_settings.dart';
import '/backend/phil_serie.dart';
import '/backend/schema/enums/enums.dart';
import '/components/app_themes.dart';
import '/components/category_meta.dart';
import '/components/category_widget.dart';
import '/components/daily_goals_home.dart' show kHomeSky;
import '/components/accueil_v2/daily_goals_home_v2.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/capy/affirmations.dart';
import '/components/capy/boutique.dart';
import '/components/capy/categories.dart';
import '/components/capy/maison.dart';
import '/components/capy/mission_faite.dart' show annonceMissions;
import '/components/capy/reglages.dart';
import '/components/capy/serie.dart';
import '/components/accueil_v2/home_v2_style.dart'
    show HomeSticker, homeSticker, kHomeNightBlock;
import '/components/phil_welcome.dart';
import '/components/daily_missions_ui.dart';
import '/components/nolikeyet_widget.dart';
import '/components/phil_nav_bar.dart';
import '/components/capy/capy_ui.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widget_status.dart';
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import '/lecture/paysages.dart';
import '/lecture/themes_page.dart';
import '/carnet/carnet_model.dart';
import '/carnet/carnet_theme.dart';
import '/carnet/carnet_view.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'swipe_page_model.dart';
export 'swipe_page_model.dart';

/// Page principale : onglet Accueil (missions du jour) et fil d'affirmations
/// « Pour toi » (catégories choisies) / « Favoris », avec la barre de
/// navigation en bas.
class SwipePageWidget extends StatefulWidget {
  const SwipePageWidget({super.key});

  /// Mis à true par l'onboarding juste avant d'ouvrir la page, une fois le
  /// compte terminé enregistré : la vérification de l'accès est inutile et
  /// l'écran de démarrage ne s'affiche pas entre les deux.
  static bool onboardingJustFinished = false;

  static String routeName = 'swipePage';
  static String routePath = '/swipePage';

  @override
  State<SwipePageWidget> createState() => _SwipePageWidgetState();
}

enum _Feed { forYou, favorites }

/// Onglet affiché : accueil (missions du jour), fil d'affirmations,
/// catégories, manifestations ou widgets.
enum _Tab { home, feed, categories, manifest, widgets, shop }

/// Debug uniquement : rejoue l'introduction de la première visite.
/// Ex. : flutter run --dart-define=FIRST_VISIT=true
const bool kDebugForceFirstVisit =
    kDebugMode && bool.fromEnvironment('FIRST_VISIT');

/// Écran de l'introduction de la première visite, dans le fil.
class _IntroSlide {
  const _IntroSlide(this.text,
      {this.icon, this.caption, this.likeable = false});

  final String text;
  final PhilNavDestination? icon;

  /// Petit texte en haut de l'écran.
  final String? caption;

  /// Affiche un cœur à toucher.
  final bool likeable;
}

/// Écrans qui suivent « Bienvenue dans Phil'O ! » (premier écran,
/// phil_welcome.dart).
final _introSlides = [
  const _IntroSlide('Rendez-vous ici chaque jour pour faire le plein'),
  const _IntroSlide('Deviens la meilleure version de toi même'),
  const _IntroSlide('Je vais devenir la personne qui réussit mes objectifs'),
  const _IntroSlide('Je suis assez'),
  const _IntroSlide(
    'Je mérite d\'être aimé.e',
    caption: 'Like des affirmations pour\ncalibrer ton feed !',
    likeable: true,
  ),
  const _IntroSlide(
    'Découvre les affirmations sélectionnées pour toi dans ton feed',
    icon: PhilNavDestination.affirmations,
  ),
  const _IntroSlide(
    'Choisis les catégories selon ton humeur du moment',
    icon: PhilNavDestination.categories,
  ),
  const _IntroSlide(
    'Manifeste la vie que tu souhaites',
    icon: PhilNavDestination.manifest,
  ),
  if (hasHomeWidget)
    const _IntroSlide(
      'Installe ton widget pour recevoir tes affirmations et manifestations',
      icon: PhilNavDestination.widgets,
    ),
  const _IntroSlide('Prêt.e pour ton évolution ?'),
];

/// Carte de l'introduction visée par l'animation du like.
const _introLikeTarget = 'intro-like';

/// Étapes de l'entrée dans l'app : écrans sur le ciel, puis l'accueil.
enum _IntroPhase { slides, home }

class _SwipePageWidgetState extends State<SwipePageWidget> {
  late SwipePageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  _Feed _feed = _Feed.forYou;

  _Tab _tab = _Tab.home;
  final _forYouController = PageController();
  final _favoritesController = PageController();

  // Ordre aléatoire du fil « Pour toi », stable pendant toute la session.
  final int _shuffleSeed = Random().nextInt(1 << 30);

  Stream<List<AffirmationRecord>>? _forYouStream;
  String? _forYouStreamKey;
  late final Stream<List<FavoritesRecord>> _favoritesStream;

  bool _togglingLike = false;

  /// Vrai une fois vérifié que l'onboarding est terminé. Avant, on affiche
  /// l'écran de démarrage : sinon la page apparaît une fraction de seconde
  /// avant la redirection vers l'onboarding.
  bool _accessChecked = false;

  // Incrémenté à chaque like : relance l'animation du cœur depuis le début.
  int _likeAnimationId = 0;
  String? _likeAnimationTarget;

  // Entrée dans l'app (première visite, après l'onboarding).
  bool _debugFirstVisit = kDebugForceFirstVisit;
  bool _entranceStarted = false;
  bool _introCompleted = false;
  _IntroPhase _introPhase = _IntroPhase.slides;

  /// Ciel nuageux (phil_welcome.dart) derrière « Bienvenue dans Phil'O ! »
  /// et les écrans de l'introduction, jusqu'à la descente vers l'accueil.
  bool _skyLayer = true;
  bool _slidesFading = false;
  bool _descending = false;

  /// Apparition de l'accueil : 0 ciel seul, 1 collines et Phil', 2 sa
  /// phrase, 3 objectif et missions, 4 haut de l'écran, 5 barre de
  /// navigation.
  int _revealStage = 0;

  // Écrans de l'introduction.
  final _introController = PageController();
  bool _introLiked = false;

  /// Écran « Like » : 0 rien, 1 légende, 2 cœur.
  int _likeSlideStage = 0;
  bool _introScrollLocked = false;
  bool _introAdvancing = false;
  bool _leavingSlides = false;

  late final AppLifecycleListener _lifecycle;

  /// Petit élan des plans du paysage à chaque affirmation.
  final _nudge = LandscapeNudge();

  void _onLectureTheme() => safeSetState(() {});

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SwipePageModel());
    // Temps de l'accueil (pluie, éclaircie, soleil) : herbe autour de la
    // barre de navigation.
    // Décor de l'accueil : couleurs du fond et de la barre de navigation.
    homeDecor.addListener(_onHomeWeather);
    unawaited(loadHomeDecor());
    // Écran de lecture : paysage choisi et heure (jour / nuit).
    LectureTheme.instance.addListener(_onLectureTheme);
    CarnetPrefs.instance.addListener(_onCarnet);
    carnetHidesNav.addListener(_onCarnet);
    unawaited(CarnetPrefs.instance.load());
    unawaited(LectureTheme.instance.load());
    unawaited(loadShopSeen());
    _accessChecked = SwipePageWidget.onboardingJustFinished ||
        valueOrDefault<bool>(currentUserDocument?.comptefini, false);
    SwipePageWidget.onboardingJustFinished = false;
    // App laissée en arrière-plan puis rouverte (le lendemain par exemple) :
    // la visite du jour compte aussi pour la série.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_accessChecked) {
          // L'essai a pu se terminer pendant que l'app était en arrière-plan.
          unawaited(enforceLapsedPaywall(context, from: 'resume'));
          unawaited(PhilSerie.instance.metAJour());
          unawaited(UserStats.appOpened());
          unawaited(_checkWidgetMission());
        }
      },
      // Compteurs en attente envoyés avant que l'app passe en arrière-plan.
      onHide: () => unawaited(UserStats.flush()),
    );
    unawaited(DailyMissions.instance.load());
    philHomeRequests.addListener(_showHome);
    _favoritesStream = queryFavoritesRecord(
      parent: currentUserReference,
      queryBuilder: (favorites) =>
          favorites.orderBy('createdAt', descending: true),
    );

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'swipePage'});
    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      if (await _hasFinishedOnboarding()) {
        safeSetState(() => _accessChecked = true);
        // Essai ou abonnement terminé : l'app reste bloquée derrière
        // « Ton essai est terminé » jusqu'à un abonnement (avant les
        // pop-ups du jour).
        await enforceLapsedPaywall(context, from: 'appOpen');
        if (!mounted) {
          return;
        }
        unawaited(repairNotificationSettingsIfNeeded());
        unawaited(PhilSerie.instance.metAJour());
        unawaited(UserStats.appOpened());
        unawaited(_checkWidgetMission());
        _model.isliked = false;
        safeSetState(() {});
        await actions.syncWidgetContent();
        if ((dateTimeFormat(
                  "d/M/y",
                  currentUserDocument?.lastOpenAt,
                  locale: FFLocalizations.of(context).languageCode,
                ) !=
                dateTimeFormat(
                  "d/M/y",
                  getCurrentTimestamp,
                  locale: FFLocalizations.of(context).languageCode,
                )) &&
            (dateTimeFormat(
                  "d/M/y",
                  getCurrentTimestamp,
                  locale: FFLocalizations.of(context).languageCode,
                ) !=
                dateTimeFormat(
                  "d/M/y",
                  currentUserDocument?.createdTime,
                  locale: FFLocalizations.of(context).languageCode,
                ))) {
          // La pop-up du jour, redessinée avec le capybara (l'ancienne,
          // `PopupexoWidget`, n'est plus affichée).
          final partir = await capyDemande(
            context,
            image: capyImg('visage_content'),
            titre: 'Ta séance est prête',
            texte: 'Deux minutes d’affirmations positives pour reprendre '
                'le contrôle de tes pensées.',
            oui: 'C’est parti\u00a0!',
            non: 'Plus tard',
          );
          if (partir && mounted) {
            logFirebaseEvent('Pratiquepopup');
            unawaited(context.pushNamed(PratiqueWidget.routeName));
          }
          safeSetState(() {});
        }

        await currentUserReference!.update(createUsersRecordData(
          nextNotificationAt: functions.nextday8AM(),
          nextNotificationType: 'daily',
          lastOpenAt: getCurrentTimestamp,
        ));
      } else {
        context.goNamed(InscriptionWidget.routeName);
      }
    });
  }

  /// Onboarding terminé (abonnement pris) ?
  ///
  /// `currentUserDocument` est une copie locale mise à jour en arrière-plan :
  /// juste après l'achat ou au démarrage, elle peut ne pas être encore à jour.
  /// On relit donc le compte dans la base avant de renvoyer vers l'onboarding.
  Future<bool> _hasFinishedOnboarding() async {
    if (valueOrDefault<bool>(currentUserDocument?.comptefini, false)) {
      return true;
    }
    final ref = currentUserReference;
    if (ref == null) {
      return false;
    }
    try {
      return (await UsersRecord.getDocumentOnce(ref)
              .timeout(const Duration(seconds: 4)))
          .comptefini;
    } catch (_) {
      // Lecture impossible ou trop lente : on ne renvoie pas un abonné vers
      // l'onboarding.
      return true;
    }
  }

  /// Widget déjà installé : la mission du jour est acquise sans rien faire.
  Future<void> _checkWidgetMission() async {
    if (await isAffirmationWidgetInstalled() == true) {
      await DailyMissions.instance.add(DailyMission.widget);
    }
  }

  void _onHomeWeather() => safeSetState(() {});

  @override
  void dispose() {
    homeDecor.removeListener(_onHomeWeather);
    LectureTheme.instance.removeListener(_onLectureTheme);
    CarnetPrefs.instance.removeListener(_onCarnet);
    carnetHidesNav.removeListener(_onCarnet);
    _nudge.dispose();
    philHomeRequests.removeListener(_showHome);
    _lifecycle.dispose();
    _model.dispose();
    _forYouController.dispose();
    _favoritesController.dispose();
    _introController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Données

  List<Category> get _selectedCategories {
    final selected = (currentUserDocument?.selectedCategories ?? const [])
        .map(deserializeEnum<Category>)
        .whereType<Category>()
        .toList();
    return selected.isEmpty ? kDefaultCategories : selected;
  }

  /// Flux des affirmations des catégories choisies, recréé seulement quand
  /// la sélection change.
  Stream<List<AffirmationRecord>> _forYouAffirmations() {
    final categories = _selectedCategories.map((c) => c.serialize()).toList()
      ..sort();
    final key = categories.join(',');
    if (_forYouStream == null || key != _forYouStreamKey) {
      _forYouStreamKey = key;
      _forYouStream = queryAffirmationRecord(
        queryBuilder: (affirmations) =>
            affirmations.where('category', whereIn: categories),
      );
    }
    return _forYouStream!;
  }

  List<AffirmationRecord> _shuffled(List<AffirmationRecord> records) =>
      [...records]..sort((a, b) => (a.reference.id.hashCode ^ _shuffleSeed)
          .compareTo(b.reference.id.hashCode ^ _shuffleSeed));

  Future<void> _toggleLike({
    required DocumentReference? affirmationRef,
    required String text,
    required List<FavoritesRecord> existing,
    required String animationTarget,
  }) async {
    if (_togglingLike) {
      return;
    }
    _togglingLike = true;
    PhilHaptics.lightImpact();
    try {
      if (existing.isNotEmpty) {
        // Déliker : on retire l'affirmation des favoris (et ses doublons).
        UserStats.increment('content.unlikes');
        for (final favorite in existing) {
          await favorite.reference.delete();
        }
      } else {
        await FavoritesRecord.createDoc(currentUserReference!)
            .set(createFavoritesRecordData(
          affirmationRef: affirmationRef,
          createdAt: getCurrentTimestamp,
          text: text,
        ));
        _playLikeAnimation(animationTarget);
        UserStats.increment('content.likes');
        if (mounted) {
          unawaited(recordMission(context, DailyMission.likes,
              delay: const Duration(milliseconds: 900)));
        }
      }
    } finally {
      _togglingLike = false;
    }
    unawaited(actions.syncWidgetContent());
  }

  /// Joue l'animation du like sur la carte [target] uniquement.
  void _playLikeAnimation(String target) {
    final id = ++_likeAnimationId;
    _likeAnimationTarget = target;
    _model.showanimation = true;
    safeSetState(() {});
    unawaited(Future.delayed(const Duration(milliseconds: 2000), () {
      if (id == _likeAnimationId) {
        _stopLikeAnimation();
      }
    }));
  }

  /// Arrête l'animation du like (fin de l'animation ou changement de carte).
  void _stopLikeAnimation() {
    if (!_model.showanimation) {
      return;
    }
    _likeAnimationId++;
    _likeAnimationTarget = null;
    _model.showanimation = false;
    safeSetState(() {});
  }

  /// Identifiant d'animation à passer à la carte [target], ou null si
  /// l'animation ne la concerne pas.
  int? _likeAnimationFor(String target) =>
      _model.showanimation && _likeAnimationTarget == target
          ? _likeAnimationId
          : null;

  // ---------------------------------------------------------------------------
  // Introduction de la première visite

  /// Debug : rejoue l'entrée dans l'app.
  void _replayIntro() {
    setState(() {
      _debugFirstVisit = true;
      _introCompleted = false;
      _entranceStarted = false;
      _introPhase = _IntroPhase.slides;
      _skyLayer = true;
      _slidesFading = false;
      _descending = false;
      _revealStage = 0;
      _introLiked = false;
      _likeSlideStage = 0;
      _introScrollLocked = false;
      _introAdvancing = false;
      _leavingSlides = false;
      _tab = _Tab.home;
    });
    if (_introController.hasClients) {
      _introController.jumpToPage(0);
    }
    _startEntrance();
  }

  Future<bool> _wait(int ms) async {
    await Future.delayed(Duration(milliseconds: ms));
    return mounted;
  }

  /// Entrée dans l'app : « Bienvenue dans Phil'O ! » apparaît sur le ciel
  /// nuageux ; l'utilisateur fait ensuite défiler les écrans lui-même.
  Future<void> _startEntrance() async {
    if (_entranceStarted) {
      return;
    }
    _entranceStarted = true;
    if (!await _wait(500)) return;
    PhilHaptics.mediumImpact();
  }

  /// Écran « Like » : la légende puis le cœur apparaissent en douceur ;
  /// l'utilisateur ne peut pas défiler pendant cette apparition.
  Future<void> _revealLikeSlide() async {
    if (_likeSlideStage > 0) {
      return;
    }
    setState(() {
      _introScrollLocked = true;
      _likeSlideStage = 0;
    });
    await Future.delayed(const Duration(milliseconds: 400));
    safeSetState(() => _likeSlideStage = 1);
    await Future.delayed(const Duration(milliseconds: 900));
    safeSetState(() => _likeSlideStage = 2);
    await Future.delayed(const Duration(milliseconds: 900));
    safeSetState(() => _introScrollLocked = false);
  }

  /// Like sur l'écran « Like » : animation du cœur, puis écran suivant.
  Future<void> _likeIntroSlide() async {
    if (_introAdvancing || _introScrollLocked) {
      return;
    }
    PhilHaptics.lightImpact();
    setState(() {
      _introLiked = true;
      _introAdvancing = true;
    });
    _playLikeAnimation(_introLikeTarget);
    await Future.delayed(const Duration(milliseconds: 1100));
    if (mounted && _introController.hasClients) {
      await _introController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
    // Redessiner pour débloquer le défilement sur l'écran suivant.
    safeSetState(() => _introAdvancing = false);
  }

  /// « Prêt.e pour ton évolution ? » : on redescend sur terre. Le texte
  /// s'efface, on traverse les nuages qui filent vers le haut, et les
  /// collines arrivent par le bas avec Phil' dessus. Puis l'accueil se
  /// construit, élément par élément (sa phrase, l'objectif et les missions,
  /// le haut de l'écran, et la barre de navigation en dernier), chacun avec
  /// une vibration douce.
  Future<void> _leaveSlides() async {
    if (_leavingSlides) {
      return;
    }
    setState(() => _leavingSlides = true);
    if (!await _wait(2400)) return;
    setState(() => _slidesFading = true);
    if (!await _wait(900)) return;
    _stopLikeAnimation();
    PhilHaptics.lightImpact();
    setState(() {
      _introPhase = _IntroPhase.home;
      _revealStage = 0;
      _descending = true;
    });
    // Les collines montent quand les nuages sont presque passés.
    if (!await _wait(1300)) return;
    setState(() => _revealStage = 1);
    if (!await _wait(kHomeLanding.inMilliseconds - 200)) return;
    // Atterrissage.
    PhilHaptics.mediumImpact();
    setState(() => _skyLayer = false);
    if (!await _wait(900)) return;
    setState(() => _revealStage = 2);
    if (!await _wait(2600)) return;
    PhilHaptics.lightImpact();
    setState(() => _revealStage = 3);
    // Une vibration légère à l'arrivée de chaque mission.
    for (var i = 0; i < kDailyMissions.length; i++) {
      if (!await _wait(kHomeMissionStagger.inMilliseconds)) return;
      PhilHaptics.selectionClick();
    }
    if (!await _wait(1400)) return;
    PhilHaptics.selectionClick();
    setState(() => _revealStage = 4);
    if (!await _wait(1300)) return;
    PhilHaptics.lightImpact();
    setState(() => _revealStage = 5);
    if (!await _wait(1300)) return;
    setState(() {
      _introCompleted = true;
      _debugFirstVisit = false;
      _tab = _Tab.home;
    });
    await currentUserReference!.update(createUsersRecordData(
      accountfinished: false,
    ));
  }

  Widget _buildIntro(_ThemeLook look) {
    // Page 0 : « Bienvenue dans Phil'O ! », puis les écrans.
    final last = _introSlides.length;
    return PageView.builder(
      controller: _introController,
      scrollDirection: Axis.vertical,
      // Pendant les apparitions, l'utilisateur ne peut pas défiler.
      physics: _leavingSlides || _introScrollLocked || _introAdvancing
          ? const NeverScrollableScrollPhysics()
          : null,
      itemCount: _introSlides.length + 1,
      onPageChanged: (page) {
        _stopLikeAnimation();
        if (page > 0 && _introSlides[page - 1].likeable) {
          _revealLikeSlide();
        }
        if (page == last) {
          _leaveSlides();
        }
      },
      itemBuilder: (context, index) {
        if (index == 0) {
          return const _WelcomePage();
        }
        final slide = _introSlides[index - 1];
        return _AffirmationCard(
          look: look,
          text: slide.text,
          // Texte un peu plus petit sur les écrans avec une icône.
          textScale: slide.icon == null ? 1.0 : 0.85,
          caption: slide.caption,
          headerVisible: !slide.likeable || _likeSlideStage >= 1,
          likeVisible: !slide.likeable || _likeSlideStage >= 2,
          aboveText: slide.icon == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(bottom: 32.0),
                  child: PhilNavButton(
                      destination: slide.icon!, size: 76.0, round: true),
                ),
          showLike: slide.likeable,
          liked: _introLiked,
          likeAnimationId: _likeAnimationFor(_introLikeTarget),
          onLike: _likeIntroSlide,
          pulseLike: slide.likeable,
          // Incitation au défilement sur les 2 premiers écrans seulement.
          showChevron: index <= 2,
          animateChevron: true,
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation

  void _showFeed(_Feed feed) {
    if (_feed == feed && _tab == _Tab.feed) {
      return;
    }
    _stopLikeAnimation();
    setState(() {
      _feed = feed;
      _tab = _Tab.feed;
    });
  }

  void _showHome() {
    if (!mounted) {
      return;
    }
    _stopLikeAnimation();
    setState(() => _tab = _Tab.home);
  }

  /// Barre de navigation.
  void _onNav(HomeNavTab destination) {
    switch (destination) {
      case HomeNavTab.home:
        _showHome();
      case HomeNavTab.affirmations:
        _lectureMission = null;
        _showFeed(_Feed.forYou);
      case HomeNavTab.manifest:
        // Carnet fermé (aucune mission en cours).
        if (_tab != _Tab.manifest) _showManifest();
      case HomeNavTab.breathe:
        unawaited(_openBreathing());
      case HomeNavTab.shop:
        // Boutique en plein écran, avec ses deux onglets.
        unawaited(_openBoutique());
    }
  }

  /// La boutique du capybara. Après un achat envoyé chez Phil' (vêtement
  /// porté, meuble posé, nouveau lieu), on revient sur l'accueil.
  Future<void> _openBoutique() async {
    final maison = await ouvreBoutique(context);
    if (maison && mounted) _showHome();
  }

  /// Respirer : écran à part, qui a sa propre barre de navigation. Un
  /// onglet touché là-bas revient ici et s'ouvre.
  Future<void> _openBreathing() async {
    final result = await context.pushNamed<Object>(PratiqueWidget.routeName);
    if (!mounted) return;
    if (result == kBreathingWriteResult) {
      // Fin de la respiration : « Écrire dans mon carnet ».
      _showManifest(kind: CarnetKind.ressenti);
    } else if (result == kBreathingDoneResult) {
      // Séance terminée : retour à la maison, où la mission est annoncée
      // (la maison l'annonce elle-même si elle vient de s'ouvrir).
      _showHome();
      await Future<void>.delayed(const Duration(milliseconds: 420));
      if (mounted) await annonceMissions(context);
    } else if (result is HomeNavTab && result != HomeNavTab.breathe) {
      _onNav(result);
    }
  }

  /// Ouvre l'écran d'une mission depuis l'accueil.
  void _openMission(DailyMission mission) {
    switch (mission) {
      case DailyMission.breathing:
        unawaited(_openBreathing());
      // Carnet de rêves : la page à écrire, ou le sommaire.
      case DailyMission.manifestations:
        _showManifest(book: true);
      case DailyMission.gratitude:
        _showManifest(kind: CarnetKind.gratitude);
      case DailyMission.selfAffirmation:
        _showManifest(kind: CarnetKind.affirmation);
      case DailyMission.practice:
        _showManifest(kind: CarnetKind.manifestation);
      case DailyMission.lesson:
        _showManifest(lessons: true);
      case DailyMission.widget:
        // La page du capybara, par-dessus la maison.
        unawaited(
            ouvrePageCapy<void>(context, (_) => const WidgetsPageWidget()));
      case DailyMission.likes || DailyMission.readAffirmations:
        _lectureMission = mission;
        _showFeed(_Feed.forYou);
      case DailyMission.favorites:
        _lectureMission = mission;
        _showFeed(_Feed.favorites);
      case DailyMission.categories:
        _showFeed(_Feed.forYou);
        unawaited(_openCategories(mission: true));
      case DailyMission.theme:
        _showFeed(_Feed.forYou);
        unawaited(openThemes(context));
    }
  }

  /// Carnet de rêves ouvert depuis une mission : page à écrire, sommaire
  /// ou « Le mot de Phil' ».
  CarnetKind? _carnetKind;
  bool _carnetBook = false;
  bool _carnetLessons = false;
  int _carnetOpenings = 0;

  void _showManifest(
      {CarnetKind? kind, bool book = false, bool lessons = false}) {
    setState(() {
      _carnetKind = kind;
      _carnetBook = book;
      _carnetLessons = lessons;
      _carnetOpenings++;
    });
    _showTab(_Tab.manifest);
  }

  void _onCarnet() => safeSetState(() {});

  void _showTab(_Tab tab) {
    if (_tab == tab) {
      return;
    }
    _stopLikeAnimation();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  // ---------------------------------------------------------------------------
  // Interface

  @override
  Widget build(BuildContext context) {
    if (!_accessChecked) {
      // Même image que l'écran de démarrage (voir FFRoute dans nav.dart).
      return const SplashImage();
    }
    return AuthUserStreamWidget(
      builder: (context) {
        final introSky = !_introCompleted &&
            _introPhase != _IntroPhase.home &&
            (valueOrDefault<bool>(
                    currentUserDocument?.accountfinished, false) ||
                _debugFirstVisit);
        // Écrans de l'introduction : sur le ciel nuageux, texte foncé.
        final look =
            introSky ? _ThemeLook.sky(context) : _ThemeLook.of(context);
        // `accountfinished` vaut true tant que l'introduction n'a pas été vue.
        final intro = !_introCompleted &&
            (valueOrDefault<bool>(
                    currentUserDocument?.accountfinished, false) ||
                _debugFirstVisit);
        if (intro && !_entranceStarted) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => unawaited(_startEntrance()));
        }
        final introHome = intro && _introPhase == _IntroPhase.home;
        final navVisible = !intro || _revealStage >= 5;
        final topVisible = !intro || _revealStage >= 4;
        final tab = intro ? (introHome ? _Tab.home : _Tab.feed) : _tab;
        // Avant l'apparition des collines, le fond est le ciel.
        final skyOnly = intro && (!introHome || _revealStage < 1);
        final home = tab == _Tab.home;
        // Pages au fond de l'app (et non au thème des affirmations).
        final plain = tab != _Tab.feed;
        final theme = FlutterFlowTheme.of(context);
        // Écran de lecture (docs/phil/lecture) : paysage, en-tête et fil.
        final scene = LectureTheme.instance.scene;
        final lecture = !intro && tab == _Tab.feed && scene != null;
        // Carnet de rêves (docs/phil/manifester) : plein écran, fond et barre
        // aux couleurs choisies par l'utilisateur.
        final carnet =
            !intro && tab == _Tab.manifest ? CarnetPrefs.instance.look : null;

        return StreamBuilder<List<FavoritesRecord>>(
          stream: _favoritesStream,
          builder: (context, favoritesSnapshot) {
            final favorites = favoritesSnapshot.data;

            // Barre de navigation sans fond. Cachée quand le clavier est
            // ouvert (saisie d'une manifestation).
            final Widget? navBar = MediaQuery.viewInsetsOf(context).bottom ==
                        0 &&
                    !(carnet != null && carnetHidesNav.value)
                // Descente du ciel : sous la barre encore cachée, c'est
                // l'herbe des collines qui monte (DailyGoalsHome), sans bloc
                // de couleur.
                ? ColoredBox(
                    color: Colors.transparent,
                    child: AnimatedSlide(
                      // À l'arrivée dans l'app, elle monte doucement.
                      offset: Offset(0.0, navVisible ? 0.0 : 0.5),
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOutCubic,
                      child: _FadeIn(
                        visible: navVisible,
                        // Barre aux couleurs du décor, la même sur tous les
                        // onglets (accueil v2).
                        child: HomeNavBar(
                          decor: homeDecor.value,
                          color: lecture
                              ? scene.bar
                              : carnet?.carnet.trancheEtBarre ??
                                  // La nuit, chez Phil'.
                                  (home && estNuitChezPhil
                                      ? kHomeNightBlock
                                      : null),
                          selected: intro
                              ? null
                              : switch (tab) {
                                  _Tab.home => HomeNavTab.home,
                                  _Tab.feed => HomeNavTab.affirmations,
                                  _Tab.manifest => HomeNavTab.manifest,
                                  _Tab.shop => HomeNavTab.shop,
                                  // Catégories : depuis le fil, onglet
                                  // Affirmations actif.
                                  _Tab.categories => HomeNavTab.affirmations,
                                  // Plus d'onglet : ouvert par les missions.
                                  _Tab.widgets => null,
                                },
                          onTap: _onNav,
                        ),
                      ),
                    ),
                  )
                : null;

            return GestureDetector(
              onTap: () {
                FocusScope.of(context).unfocus();
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: Scaffold(
                key: scaffoldKey,
                backgroundColor: skyOnly
                    ? kHomeSky
                    : carnet != null
                        ? carnet.fond.fond
                        : lecture
                            ? scene.skyColors.first
                            : home || tab == _Tab.shop
                                ? homeDecor.value.ground
                                : plain
                                    ? theme.primary
                                    : look.background,
                body: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  decoration: skyOnly
                      ? const BoxDecoration(color: kHomeSky)
                      : carnet != null
                          ? BoxDecoration(color: carnet.fond.fond)
                          : lecture
                              ? BoxDecoration(color: scene.skyColors.first)
                              : home || tab == _Tab.shop
                                  // Accueil v2 : le sol du décor.
                                  ? BoxDecoration(color: homeDecor.value.ground)
                                  : plain
                                      ? BoxDecoration(color: theme.primary)
                                      : look.decoration,
                  child: Stack(
                    children: [
                      // Ciel nuageux de l'introduction, sous tout le reste
                      // (barre d'état comprise).
                      if (intro && _skyLayer)
                        Positioned.fill(
                          child: PhilSky(descending: _descending),
                        ),
                      // Les affirmations du capybara : plein écran, la barre
                      // de navigation posée dessus.
                      if (lecture)
                        Positioned.fill(
                          child: favorites == null
                              ? LandscapeBackground(
                                  scene: scene,
                                  capy: true,
                                  bas: MediaQuery.paddingOf(context).bottom)
                              : _buildLectureFeed(scene, favorites),
                        ),
                      if (carnet != null)
                        Positioned.fill(
                          child: CarnetView(
                            key: ValueKey(_carnetOpenings),
                            initialKind: _carnetKind,
                            openBook: _carnetBook,
                            openLessons: _carnetLessons,
                          ),
                        ),
                      SafeArea(
                        // Accueil : le ciel passe sous la barre d'état. La barre
                        // de navigation gère elle-même la marge du bas.
                        top: !home,
                        bottom: false,
                        child: Stack(
                          children: [
                            Column(
                              children: [
                                // Les autres onglets ont leur propre titre.
                                // (Sur l'accueil, l'en-tête flotte sur le ciel.)
                                if (tab == _Tab.feed && !lecture)
                                  _FadeIn(
                                    visible: topVisible,
                                    child: _buildHeader(look, home: home),
                                  ),
                                // Mission du jour du fil, au-dessus des
                                // affirmations.
                                // (Pas sur le nouvel écran de lecture : les
                                // références n'en montrent pas.)
                                if (!intro && tab == _Tab.feed && !lecture)
                                  TodayMissionBanner(
                                    missions: _feed == _Feed.forYou
                                        ? const [
                                            DailyMission.likes,
                                            DailyMission.readAffirmations,
                                          ]
                                        : const [DailyMission.favorites],
                                    padding: const EdgeInsets.only(top: 6.0),
                                  ),
                                Expanded(
                                  child: home
                                      ? Stack(
                                          children: [
                                            // L'accueil capybara. L'ancien
                                            // (DailyGoalsHome) reste dans le
                                            // projet tant qu'Antoine n'a pas
                                            // validé.
                                            PhilMaison(
                                              onOpenMission: _openMission,
                                              onOnglet: _onNav,
                                              reveal: intro
                                                  ? _revealStage.clamp(
                                                      0, kHomeRevealAll)
                                                  : kHomeRevealAll,
                                            ),
                                            Positioned(
                                              top: MediaQuery.paddingOf(context)
                                                  .top,
                                              left: 0.0,
                                              right: 0.0,
                                              child: _FadeIn(
                                                visible: topVisible,
                                                child: ListenableBuilder(
                                                  listenable:
                                                      PhilSerie.instance,
                                                  builder: (context, _) =>
                                                      HomeTopBar(
                                                    streak: PhilSerie
                                                        .instance.montree,
                                                    onSettings: _openSettings,
                                                    onStreak: () =>
                                                        showSerie(context),
                                                    onCoins: () =>
                                                        _onNav(HomeNavTab.shop),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : tab == _Tab.shop
                                          ? HomeShopPage(decor: homeDecor.value)
                                          : tab == _Tab.categories
                                              ? CategoryWidget(
                                                  embedded: true,
                                                  onBack: () =>
                                                      _showFeed(_Feed.forYou))
                                              : tab == _Tab.manifest
                                                  // Le carnet est posé en
                                                  // plein écran (plus haut). Il
                                                  // garde toute la largeur : sans
                                                  // elle, la page s'écrase à 0.
                                                  ? const SizedBox.expand()
                                                  : tab == _Tab.widgets
                                                      ? const WidgetsPageWidget(
                                                          embedded: true)
                                                      : lecture
                                                          // Posé en plein
                                                          // écran plus haut.
                                                          ? const SizedBox
                                                              .expand()
                                                          : favorites == null
                                                              ? Center(
                                                                  child: CircularProgressIndicator
                                                                      .adaptive(
                                                                    valueColor:
                                                                        AlwaysStoppedAnimation<Color>(
                                                                            look.text),
                                                                  ),
                                                                )
                                                              : intro
                                                                  ? AnimatedOpacity(
                                                                      opacity: _slidesFading
                                                                          ? 0.0
                                                                          : 1.0,
                                                                      duration: const Duration(
                                                                          milliseconds:
                                                                              900),
                                                                      child: _buildIntro(
                                                                          look),
                                                                    )
                                                                  // Le paysage n'est pas encore chargé : rien, plutôt
                                                                  // que l'ancien fil (ses mascottes ne sont plus
                                                                  // affichées).
                                                                  : scene ==
                                                                          null
                                                                      ? const SizedBox
                                                                          .expand()
                                                                      : _feed ==
                                                                              _Feed
                                                                                  .forYou
                                                                          ? _buildForYouFeed(
                                                                              look,
                                                                              favorites)
                                                                          : _buildFavoritesFeed(
                                                                              look,
                                                                              favorites),
                                ),
                                // Autres onglets : la barre sous la page.
                                // Sur l'accueil, elle est posée sur la page
                                // (plus bas), qui défile dessous.
                                if (navBar != null &&
                                    !home &&
                                    !lecture &&
                                    tab != _Tab.shop &&
                                    tab != _Tab.manifest)
                                  navBar,
                              ],
                            ),
                            if (navBar != null &&
                                (home ||
                                    lecture ||
                                    tab == _Tab.shop ||
                                    tab == _Tab.manifest))
                              Positioned(
                                left: 0.0,
                                right: 0.0,
                                bottom: 0.0,
                                child: navBar,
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
      },
    );
  }

  Future<void> _openSettings() async {
    // Réglages du capybara (l'ancien Profil, `AvantsettingsWidget`, reste
    // dans le projet, plus affiché). « Pratique du jour » renvoie l'onglet
    // à ouvrir.
    final result = await showReglages(context);
    if (!mounted) return;
    switch (result) {
      case kReglagesRejouerIntro:
        _replayIntro();
      case kReglagesLire:
        _lectureMission = null;
        _showFeed(_Feed.forYou);
      case kReglagesRespirer:
        unawaited(_openBreathing());
      case kReglagesEcrire:
        _showManifest(book: true);
      case kReglagesMot:
        _showManifest(lessons: true);
    }
    safeSetState(() {});
  }

  Widget _buildHeader(_ThemeLook look, {bool home = false}) {
    Widget tab(String label, _Feed feed) {
      final selected = _feed == feed;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showFeed(feed),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: GoogleFonts.poppins(
              color: selected ? look.text : look.text.withValues(alpha: 0.55),
              fontSize: 13.0,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
            child: Text(label),
          ),
        ),
      );
    }

    final theme = FlutterFlowTheme.of(context);
    final profileButton = GestureDetector(
      onTap: _openSettings,
      child: NavRoundButton(
        size: 38.0,
        child: Icon(Icons.person_rounded, color: theme.secondary, size: 22.0),
      ),
    );

    // Onglets centrés sur l'écran ; bouton profil au centre de la dernière
    // colonne de la barre de navigation, donc aligné sur le bouton Widgets.
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Hauteur gardée sur l'accueil : le bouton profil ne bouge pas.
          Visibility.maintain(
            visible: !home,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                tab('Pour toi', _Feed.forYou),
                tab('Favoris', _Feed.favorites),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: PhilNavBar.horizontalPadding),
            child: Row(
              children: [
                // Catégories : plus d'onglet, un bouton en haut du fil.
                Expanded(
                  child: Center(
                    child: Visibility(
                      visible: !home,
                      child: Semantics(
                        button: true,
                        label: 'Catégories',
                        child: GestureDetector(
                          onTap: _openCategories,
                          child: NavRoundButton(
                            size: 38.0,
                            child: HomeSticker(
                                homeSticker('mission_categories'),
                                size: 24.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Spacer(flex: PhilNavBar.columns - 2),
                Expanded(child: Center(child: profileButton)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Les affirmations du capybara : « Pour toi » ou « Favoris », mêmes
  /// données et mêmes missions que l'ancien fil.
  Widget _buildLectureFeed(
      LandscapeScene scene, List<FavoritesRecord> favorites) {
    final eau = const {'mer', 'lac'}.contains(LectureTheme.instance.id);
    void onFil(bool fav) {
      _lectureMission = null;
      _showFeed(fav ? _Feed.favorites : _Feed.forYou);
    }

    if (_feed == _Feed.favorites) {
      return CapyLecture(
        scene: scene,
        eau: eau,
        favoris: true,
        onFil: onFil,
        onCategories: _openCategories,
        onThemes: () => unawaited(openThemes(context)),
        mission: _lectureMission,
        count: favorites.length,
        item: (i) => CapyAffirmation(
            texte: accord(favorites[i].text),
            etiquette: kFavoritesLabel,
            aimee: true),
        onChanged: (_) {
          unawaited(recordMission(context, DailyMission.favorites));
          UserStats.increment('content.favoritesRead');
        },
        onLike: (i) => _toggleLike(
          affirmationRef: favorites[i].affirmationRef,
          text: favorites[i].text,
          existing: [favorites[i]],
          animationTarget: 'favorites-$i',
        ),
      );
    }
    return StreamBuilder<List<AffirmationRecord>>(
      stream: _forYouAffirmations(),
      builder: (context, snapshot) {
        final affirmations = snapshot.hasData
            ? _shuffled(snapshot.data!)
            : <AffirmationRecord>[];
        List<FavoritesRecord> existing(AffirmationRecord a) =>
            favorites.where((f) => f.affirmationRef == a.reference).toList();
        return CapyLecture(
          scene: scene,
          eau: eau,
          favoris: false,
          onFil: onFil,
          onCategories: _openCategories,
          onThemes: () => unawaited(openThemes(context)),
          mission: _lectureMission,
          message: snapshot.hasData
              ? 'Aucune affirmation pour le moment dans tes catégories.'
              : null,
          count: affirmations.length,
          item: (i) {
            final a = affirmations[i];
            return CapyAffirmation(
              texte: accord(a.text),
              etiquette: categoryMetaFor(a.category)?.label,
              aimee: existing(a).isNotEmpty,
            );
          },
          onChanged: (_) {
            // Mission « Lire 10 affirmations » : une par affirmation passée.
            unawaited(recordMission(context, DailyMission.readAffirmations));
            UserStats.increment('content.affirmationsRead');
          },
          onLike: (i) => _toggleLike(
            affirmationRef: affirmations[i].reference,
            text: affirmations[i].text,
            existing: existing(affirmations[i]),
            animationTarget: 'forYou-$i',
          ),
        );
      },
    );
  }

  /// Mission ouverte depuis l'accueil : son avancement s'affiche sur les
  /// affirmations.
  DailyMission? _lectureMission;

  /// Les catégories du capybara, par-dessus les affirmations.
  Future<void> _openCategories({bool mission = false}) async {
    final favoris = await openCategories(context, mission: mission);
    if (favoris && mounted) _showFeed(_Feed.favorites);
  }

  Widget _buildForYouFeed(_ThemeLook look, List<FavoritesRecord> favorites) {
    return StreamBuilder<List<AffirmationRecord>>(
      stream: _forYouAffirmations(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final affirmations = _shuffled(snapshot.data!);
        if (affirmations.isEmpty) {
          return _EmptyFeed(
            look: look,
            text: 'Aucune affirmation pour le moment dans tes catégories.',
          );
        }
        return PageView.builder(
          controller: _forYouController,
          scrollDirection: Axis.vertical,
          onPageChanged: (_) {
            _stopLikeAnimation();
            // Mission « Lire 10 affirmations » : une par affirmation passée.
            unawaited(recordMission(context, DailyMission.readAffirmations));
            UserStats.increment('content.affirmationsRead');
          },
          itemBuilder: (context, index) {
            final affirmation = affirmations[index % affirmations.length];
            final existing = favorites
                .where((f) => f.affirmationRef == affirmation.reference)
                .toList();
            final meta = categoryMetaFor(affirmation.category);
            return _AffirmationCard(
              look: look,
              text: affirmation.text,
              label: meta?.label,
              image: meta?.image,
              liked: existing.isNotEmpty,
              showLike: true,
              likeAnimationId: _likeAnimationFor('forYou-$index'),
              onLike: () => _toggleLike(
                affirmationRef: affirmation.reference,
                text: affirmation.text,
                existing: existing,
                animationTarget: 'forYou-$index',
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFavoritesFeed(_ThemeLook look, List<FavoritesRecord> favorites) {
    if (favorites.isEmpty) {
      return const Center(child: NolikeyetWidget());
    }
    return PageView.builder(
      controller: _favoritesController,
      scrollDirection: Axis.vertical,
      onPageChanged: (_) {
        _stopLikeAnimation();
        unawaited(recordMission(context, DailyMission.favorites));
        UserStats.increment('content.favoritesRead');
      },
      itemBuilder: (context, index) {
        final favorite = favorites[index % favorites.length];
        return _AffirmationCard(
          look: look,
          text: favorite.text,
          label: kFavoritesLabel,
          image: kFavoritesImage,
          liked: true,
          showLike: true,
          likeAnimationId: _likeAnimationFor('favorites-$index'),
          onLike: () => _toggleLike(
            affirmationRef: favorite.affirmationRef,
            text: favorite.text,
            existing: [favorite],
            animationTarget: 'favorites-$index',
          ),
        );
      },
    );
  }
}

/// Une affirmation du fil : catégorie (mascotte + libellé) en haut, texte
/// au centre de l'écran et cœur en dessous.
///
/// Le texte est encadré par deux emplacements de même hauteur : celui du
/// dessus accueille l'animation du like (ou une icône), celui du dessous le
/// cœur et la flèche. Le texte reste ainsi exactement centré.
class _AffirmationCard extends StatelessWidget {
  const _AffirmationCard({
    required this.look,
    required this.text,
    required this.liked,
    required this.showLike,
    required this.onLike,
    this.label,
    this.image,
    this.caption,
    this.aboveText,
    this.likeAnimationId,
    this.headerVisible = true,
    this.likeVisible = true,
    this.showChevron = false,
    this.pulseLike = false,
    this.textScale = 1.0,
    this.animateChevron = false,
  });

  final _ThemeLook look;
  final String text;
  final bool liked;
  final bool showLike;
  final VoidCallback onLike;

  /// Catégorie affichée en haut (mascotte + libellé).
  final String? label;
  final String? image;

  /// Petit texte en haut, à la place de la catégorie.
  final String? caption;

  /// Élément juste au-dessus du texte (ex. icône de l'introduction).
  final Widget? aboveText;

  /// Non nul pendant l'animation du like.
  final int? likeAnimationId;

  /// Apparition en fondu de la catégorie et du cœur.
  final bool headerVisible;
  final bool likeVisible;

  /// Flèche « fais défiler » de l'introduction.
  final bool showChevron;

  /// Cœur qui bat pour inciter au like (introduction).
  final bool pulseLike;

  /// Taille du texte par rapport au style du thème.
  final double textScale;

  /// La flèche rebondit pour inciter à faire défiler.
  final bool animateChevron;

  Widget _chevron() {
    final icon = CustomPaint(
      size: const Size(33.0, 24.0),
      painter: _ThinChevronsPainter(look.text),
    );
    if (!animateChevron) {
      return icon;
    }
    return icon
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .moveY(
          begin: 3.0,
          end: -5.0,
          duration: 750.ms,
          curve: Curves.easeInOut,
        );
  }

  static const double _slotHeight = 110.0;

  @override
  Widget build(BuildContext context) {
    Widget? top;
    if (caption != null) {
      top = Padding(
        padding: const EdgeInsets.only(top: 40.0),
        child: Text(
          caption!,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(color: look.text, fontSize: 13.5),
        ),
      );
    } else if (image != null) {
      top = Padding(
        padding: const EdgeInsets.only(top: 24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AnimatedMascot(image: image!),
            const SizedBox(height: 4.0),
            Text(
              label ?? '',
              style: GoogleFonts.poppins(
                color: look.text,
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    Widget? aboveSlot;
    if (likeAnimationId != null) {
      aboveSlot = _LikeBurst(key: ValueKey(likeAnimationId), color: look.text);
    } else if (aboveText != null) {
      aboveSlot = aboveText;
    }

    return Stack(
      children: [
        if (showChevron)
          Align(
            alignment: const Alignment(0.0, 0.78),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _chevron(),
                const SizedBox(height: 22.0),
                // Place de l'ancien texte d'aide : la flèche ne bouge pas.
                const SizedBox(height: 20.0),
              ],
            ),
          ),
        if (top != null)
          Align(
            alignment: Alignment.topCenter,
            child: _FadeIn(visible: headerVisible, child: top),
          ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: _slotHeight,
                  child: aboveSlot == null
                      ? null
                      : likeAnimationId != null
                          // L'animation du like peut dépasser vers le haut.
                          ? OverflowBox(
                              maxWidth: 200.0,
                              maxHeight: 200.0,
                              alignment: Alignment.bottomCenter,
                              child: aboveSlot,
                            )
                          : Align(
                              alignment: Alignment.bottomCenter,
                              child: aboveSlot,
                            ),
                ),
                Text(
                  accord(text),
                  textAlign: TextAlign.center,
                  style: look.affirmationStyle.copyWith(
                    fontSize:
                        (look.affirmationStyle.fontSize ?? 20.0) * textScale,
                  ),
                ),
                SizedBox(
                  height: _slotHeight,
                  child: Stack(
                    children: [
                      if (showLike)
                        Align(
                          alignment: const Alignment(0.0, -0.05),
                          child: _FadeIn(
                            visible: likeVisible,
                            child: IconButton(
                              onPressed: onLike,
                              icon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                        scale: animation, child: child),
                                child: _HeartBeat(
                                  key: ValueKey(liked),
                                  enabled: pulseLike && !liked,
                                  child: Icon(
                                    liked
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: look.text,
                                    size: 32.0,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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

/// Double flèche vers le bas en traits fins.
class _ThinChevronsPainter extends CustomPainter {
  const _ThinChevronsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    // Deux chevrons pointés vers le haut : on fait défiler vers le haut.
    for (final top in [h * 0.08, h * 0.45]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.04, top + h * 0.42)
          ..lineTo(w * 0.5, top)
          ..lineTo(w * 0.96, top + h * 0.42),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ThinChevronsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Battement de cœur : deux pulsations rapides puis une pause, en boucle.
class _HeartBeat extends StatelessWidget {
  const _HeartBeat({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  static double _scaleAt(double t) {
    // Sur un cycle de 1,4 s : pulsation forte, pulsation légère, repos.
    double pulse(double start, double length, double amplitude) {
      if (t < start || t > start + length) {
        return 0.0;
      }
      final x = (t - start) / length;
      return amplitude * sin(pi * x);
    }

    return 1.0 + pulse(0.0, 0.18, 0.22) + pulse(0.2, 0.16, 0.12);
  }

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return child;
    }
    return child.animate(onPlay: (controller) => controller.repeat()).custom(
          duration: 1400.ms,
          builder: (context, value, child) =>
              Transform.scale(scale: _scaleAt(value), child: child),
        );
  }
}

/// Premier écran de l'introduction : « Bienvenue dans Phil'O ! » sur le
/// ciel, et un doigt qui montre qu'il faut faire défiler vers le haut.
class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const PhilWelcomeTitle(),
        Align(
          alignment: const Alignment(0.0, 0.72),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Le doigt glisse vers le haut, puis recommence.
              const Text('👆', style: TextStyle(fontSize: 46.0))
                  .animate(delay: 1400.ms, onPlay: (c) => c.repeat())
                  .fadeIn(duration: 250.ms)
                  .moveY(
                      begin: 40.0,
                      end: -30.0,
                      duration: 1300.ms,
                      curve: Curves.easeInOutCubic)
                  .then(delay: 100.ms)
                  .fadeOut(duration: 300.ms)
                  .then(delay: 500.ms),
              const SizedBox(height: 18.0),
              Text(
                'Scroll pour découvrir',
                style: GoogleFonts.poppins(
                  color: FlutterFlowTheme.of(context).secondary,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                ),
              ).animate(delay: 1400.ms).fadeIn(duration: 600.ms),
            ],
          ),
        ),
      ],
    );
  }
}

/// Apparition et disparition en fondu ; invisible, l'élément ne réagit pas
/// au toucher.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOut,
        child: child,
      ),
    );
  }
}

/// Animation du cœur au like, recolorée avec la couleur du texte de
/// l'affirmation (quel que soit le thème).
class _LikeBurst extends StatelessWidget {
  const _LikeBurst({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      'assets/jsons/Like.json',
      width: 150.0,
      height: 150.0,
      repeat: false,
      delegates: LottieDelegates(
        values: [
          ValueDelegate.color(const ['**'], value: color),
          ValueDelegate.strokeColor(const ['**'], value: color),
        ],
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed({required this.look, required this.text});

  final _ThemeLook look;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40.0),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(color: look.text, fontSize: 15.0),
        ),
      ),
    );
  }
}

/// Couleurs, police et fond de la page selon le thème choisi par
/// l'utilisateur (`currentheme`, voir `lib/components/app_themes.dart`).
class _ThemeLook {
  const _ThemeLook({
    required this.background,
    required this.decoration,
    required this.text,
    required this.affirmationStyle,
  });

  final Color background;
  final BoxDecoration decoration;
  final Color text;
  final TextStyle affirmationStyle;

  /// Taille des affirmations (police Motter Corpus ; les autres polices
  /// sont ajustées dans `PhilTheme.textStyle`).
  static const double affirmationSize = 20.0;

  /// Écrans de l'introduction, sur le ciel nuageux : texte foncé.
  factory _ThemeLook.sky(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    return _ThemeLook(
      background: kHomeSky,
      decoration: const BoxDecoration(color: kHomeSky),
      text: ink,
      affirmationStyle: GoogleFonts.poppins(
        color: ink,
        fontSize: 24.0,
        fontWeight: FontWeight.w800,
        height: 1.3,
      ),
    );
  }

  factory _ThemeLook.of(BuildContext context) {
    final theme =
        philThemeById(valueOrDefault(currentUserDocument?.currentheme, ''));
    return _ThemeLook(
      background: theme.color ??
          theme.gradient?.first ??
          FlutterFlowTheme.of(context).primary,
      decoration: theme.decoration(),
      text: theme.textColor,
      affirmationStyle: theme.textStyle(affirmationSize),
    );
  }
}

/// Mascotte d'une carte du fil : elle apparaît avec un petit rebond, puis
/// flotte et se balance doucement tant que la carte est affichée.
class _AnimatedMascot extends StatelessWidget {
  const _AnimatedMascot({required this.image});

  final String image;

  static const _size = 56.0;
  static const _idle = Duration(milliseconds: 1600);

  @override
  Widget build(BuildContext context) {
    final mascot = Image.asset(image, width: _size, height: _size);
    // Réglage « Réduire les animations » d'iOS : mascotte fixe.
    if (MediaQuery.of(context).disableAnimations) {
      return mascot;
    }
    return mascot
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .moveY(begin: -2.5, end: 2.5, duration: _idle, curve: Curves.easeInOut)
        .rotate(
          begin: -0.012,
          end: 0.012,
          duration: _idle * 1.3,
          curve: Curves.easeInOut,
        )
        .animate()
        .fadeIn(duration: 250.ms)
        .scaleXY(
          begin: 0.6,
          end: 1.0,
          duration: 500.ms,
          curve: Curves.easeOutBack,
        );
  }
}
