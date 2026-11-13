import '/custom_code/phil_haptics.dart';
import '/components/splash_image.dart';
import '/backend/grammatical_gender.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/notification_settings.dart';
import '/components/hold_to_trigger.dart';
import '/components/ios_time_picker.dart';
import '/components/onboarding_comparison.dart';
import '/components/onboarding_progress_chart.dart';
import '/components/onboarding_answer.dart';
import '/components/onboarding_progress_header.dart';
import '/components/onboarding_streak_day1.dart';
import '/components/onboarding_welcome.dart';
import '/components/phil_speech.dart';
import '/flutter_flow/tester_mode.dart';
import '/backend/schema/enums/enums.dart';
import '/components/app_themes.dart';
import '/components/breathing_celebration_widget.dart';
import '/components/breathing_session.dart';
import '/components/onboarding_paywall.dart';
import '/components/onboarding_worries.dart';
import '/components/plan_preparation_widget.dart';
import '/components/study_stat_widget.dart';
import '/components/theme_grid.dart';
import '/flutter_flow/flutter_flow_animations.dart';
import '/flutter_flow/flutter_flow_count_controller.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'dart:async';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/custom_functions.dart' as functions;
import '/flutter_flow/permissions_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import '/index.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import '/backend/user_stats.dart';
import '/custom_code/widget_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signature/signature.dart';
import 'inscription_model.dart';
import 'intro_story.dart';
import 'onboarding_steps.dart';
export 'inscription_model.dart';

/// Index de la page du paywall (« Comment fonctionne l'essai gratuit ? »).
/// Chaque étape correspond à une page du PageView (voir [OnboardingStep]).
final int kPaywallStep = OnboardingStep.paywall.index;

const String kPremiumEntitlement = 'accespremium';

/// Debug uniquement : ouvre l'onboarding directement sur une étape, pour
/// tester un écran sans refaire tout le parcours.
/// Ex. : flutter run --dart-define=ONBOARDING_STEP=18 (numéro = index dans
/// [OnboardingStep], ici la respiration)
const int kDebugOnboardingStep = int.fromEnvironment('ONBOARDING_STEP');

/// Réponses enregistrées dans le suivi (`UserStats.onboardingAnswer`) :
/// identifiants stables, libellés dans firebase/public/index.html.
String _ageAnswer(int? q4) => switch (q4) {
      1 => '13-24',
      2 => '25-34',
      3 => '35-49',
      4 => '50+',
      _ => 'unknown',
    };

String _afterBreathingAnswer(int? q14) => switch (q14) {
      1 => 'calm',
      2 => 'surprised',
      3 => 'energized',
      4 => 'sceptical',
      _ => 'unknown',
    };

/// Index de la page de l'exercice de respiration.
final int kBreathingStep = OnboardingStep.breathing.index;

/// Marges de l'exercice de respiration et de son écran d'attente (les
/// mêmes, pour que les cercles ne bougent pas au démarrage).
const _kBreathingPadding = EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 8.0);

/// Fondu de sortie de l'exercice de respiration.
const _kBreathingFade = Duration(milliseconds: 280);

/// Index de la page « On prépare ton plan ».
final int kPlanStep = OnboardingStep.plan.index;

/// Index de la dernière page du PageView de l'onboarding.
final int kLastOnboardingStep = OnboardingStep.values.length - 1;

class InscriptionWidget extends StatefulWidget {
  const InscriptionWidget({super.key});

  static String routeName = 'inscription';
  static String routePath = '/inscription';

  /// Rejouer l'onboarding depuis le début avec le compte actuel (geste
  /// secret du Profil). Lu et remis à `false` à l'ouverture de l'écran.
  static bool replayRequested = false;

  @override
  State<InscriptionWidget> createState() => _InscriptionWidgetState();
}

class _InscriptionWidgetState extends State<InscriptionWidget>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late InscriptionModel _model;

  /// Faux tant qu'on ne sait pas sur quel écran ouvrir l'onboarding
  /// (reprise d'une progression) : on affiche l'écran de démarrage.
  bool _ready = false;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  final animationsMap = <String, AnimationInfo>{};

  /// Onboarding rejoué par un utilisateur qui l'a déjà terminé : même
  /// compte, rien n'est enregistré comme progression (en fermant l'app, il
  /// retrouve l'app), et un abonné ne repaie pas au paywall.
  bool _replaying = false;

  /// Introduction animée (intro_story.dart), avant le premier écran.
  bool _showIntro = false;

  @override
  void initState() {
    super.initState();
    // Lu avant d'être remis à zéro.
    _replaying = InscriptionWidget.replayRequested;
    InscriptionWidget.replayRequested = false;
    _model = createModel(context, () => InscriptionModel());
    WidgetsBinding.instance.addObserver(this);

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'inscription'});
    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      if (_replaying) {
        // Depuis le premier écran, sans reprise.
        await _clearProgress();
      } else if (kDebugMode && kDebugOnboardingStep > 0) {
        // Lancement direct sur une étape (sur la respiration, on montre la
        // fin de l'exercice).
        unawaited(_debugJumpToStep(kDebugOnboardingStep, skipBreathing: true));
      } else if (!await _restoreProgress()) {
        await _resumeAtPaywallIfNeeded();
      }
      // L'écran de départ est connu : on affiche l'onboarding directement
      // dessus, sans passer par le premier écran. Depuis le début, on
      // commence par l'introduction animée.
      safeSetState(() {
        _ready = true;
        _showIntro = (_model.etape ?? 0) == OnboardingStep.welcome.index &&
            !(kDebugMode && kDebugOnboardingStep > 0);
      });
      await actions.initAppsFlyer();
    });

    _model.textFieldprenomTextController ??= TextEditingController();
    _model.textFieldprenomFocusNode ??= FocusNode();

    _model.textController2 ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();

    _model.switchValue1 = false;
    _model.switchValue2 = false;
    animationsMap.addAll({
      'textOnPageLoadAnimation6': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 500.0.ms,
            duration: 2000.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation8': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 500.0.ms,
            duration: 2000.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation9': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 500.0.ms,
            duration: 2000.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation10': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 3000.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 3000.0.ms,
            duration: 2000.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'containerOnPageLoadAnimation6': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 0.0.ms,
            duration: 2000.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'containerOnPageLoadAnimation7': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 2000.0.ms,
            duration: 2000.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'containerOnPageLoadAnimation8': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 0.0.ms,
            duration: 600.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation19': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 10000.0.ms,
            duration: 1000.0.ms,
            begin: 1.0,
            end: 0.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation20': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 12000.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 12000.0.ms,
            duration: 500.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 20000.0.ms,
            duration: 500.0.ms,
            begin: 1.0,
            end: 0.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation21': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 21000.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 21000.0.ms,
            duration: 500.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation22': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 3200.0.ms,
            duration: 600.0.ms,
            begin: 1.0,
            end: 0.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation23': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 3800.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 3800.0.ms,
            duration: 600.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 5400.0.ms,
            duration: 600.0.ms,
            begin: 1.0,
            end: 0.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation24': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 6000.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 6000.0.ms,
            duration: 600.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 7600.0.ms,
            duration: 600.0.ms,
            begin: 1.0,
            end: 0.0,
          ),
        ],
      ),
      'textOnPageLoadAnimation25': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 8200.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 8200.0.ms,
            duration: 600.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
      'containerOnPageLoadAnimation9': AnimationInfo(
        trigger: AnimationTrigger.onPageLoad,
        effectsBuilder: () => [
          VisibilityEffect(duration: 2400.ms),
          FadeEffect(
            curve: Curves.easeInOut,
            delay: 2400.0.ms,
            duration: 600.0.ms,
            begin: 0.0,
            end: 1.0,
          ),
        ],
      ),
    });
    setupAnimations(
      animationsMap.values.where((anim) =>
          anim.trigger == AnimationTrigger.onActionTrigger ||
          !anim.applyInitialState),
      this,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {
          _model.textController2?.text = 'Je souhaite ';
        }));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _model.dispose();

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // L'app passe en arrière-plan ou va être fermée : on enregistre aussi
    // les réponses de l'écran en cours.
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _saveProgress();
    }
  }

  // ---------------------------------------------------------------------------
  // Sauvegarde de la progression
  //
  // Si l'utilisateur quitte l'app pendant l'onboarding, il revient exactement
  // sur l'écran qu'il a quitté, avec toutes ses réponses. La progression est
  // enregistrée sur le téléphone, liée au compte (anonyme) de l'utilisateur.

  static const _progressKey = 'onboarding_progress_v1';

  /// Écrans dont le bouton « Continuer » s'active après un délai.
  static final _timedSteps = {
    OnboardingStep.greeting.index,
    OnboardingStep.understood.index,
    OnboardingStep.howToUse.index,
  };

  Map<String, dynamic> _progressSnapshot() => {
        'uid': currentUserUid,
        'version': kOnboardingStepsVersion,
        'etape': _model.etape,
        // Le nom survit aux changements d'ordre des étapes.
        'etapeName': OnboardingStep.values[_model.etape ?? 0].name,
        'isclick': _model.isclick,
        'etapereach': _model.etapereach,
        'prenom': _model.prenom,
        'prenomField': _model.textFieldprenomTextController?.text,
        'themeselected': _model.themeselected,
        'darkmodel': _model.darkmodel,
        'respifini': _model.respifini,
        'q2': _model.q2,
        'q3': _model.q3,
        'q4': _model.q4,
        'q6': _model.q6,
        'q7': _model.q7,
        'q9': _model.q9,
        'q10': _model.q10,
        'q14': _model.q14,
        'q15': _model.q15,
        'worries': _model.worries,
        'q16': _model.q16,
        'q17': _model.q17,
        'q18': _model.q18,
        'q19': _model.q19.map((s) => s.name).toList(),
        'q40': _model.q40,
        'q41': _model.q41,
        'q42': _model.q42,
        'q43': _model.q43,
        'q44': _model.q44,
        'count': _model.countControllerValue,
        'start': _model.datePicked1?.millisecondsSinceEpoch,
        'end': _model.datePicked2?.millisecondsSinceEpoch,
        'objectifs': _model.textController2?.text,
        'slider': _model.sliderValue,
        'rating': _model.ratingBarValue2,
        'switch1': _model.switchValue1,
        'switch2': _model.switchValue2,
      };

  Future<void> _saveProgress() async {
    // Rien à reprendre avant la création du compte (écran 0).
    if (_replaying || !loggedIn || (_model.etape ?? 0) == 0) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_progressKey, jsonEncode(_progressSnapshot()));
    } catch (e) {}
  }

  Future<void> _clearProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_progressKey);
    } catch (_) {}
  }

  /// Reprend l'onboarding là où il a été quitté. Retourne `false` s'il n'y a
  /// rien à reprendre pour ce compte.
  Future<bool> _restoreProgress() async {
    if (!loggedIn) {
      return false;
    }
    final Map<String, dynamic> data;
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_progressKey);
      if (json == null) {
        return false;
      }
      data = jsonDecode(json) as Map<String, dynamic>;
    } catch (e) {
      return false;
    }
    var step = (data['etape'] as num?)?.toInt() ?? 0;
    // Progression enregistrée avec une ancienne numérotation : on la ramène
    // à la version 3, puis on retrouve l'étape par son nom.
    final version = (data['version'] as num?)?.toInt() ?? 1;
    // Version 1 : avant la page « Avec ou sans Phil'O » (14 en version 2).
    if (version < 2 && step >= 14) {
      step += 1;
    }
    // Version 2 : avant le graphique de progression (23 en version 3).
    if (version < 3 && step >= 23) {
      step += 1;
    }
    final name = data['etapeName'] as String?;
    if (name != null) {
      step = onboardingStepFromName(name).index;
    } else if (version < 4) {
      step = onboardingStepFromV3(step).index;
    } else {
      step = onboardingStepFromV4(step).index;
    }
    if (data['uid'] != currentUserUid || step <= 0 || !mounted) {
      return false;
    }

    int? asInt(String key) => (data[key] as num?)?.toInt();
    double? asDouble(String key) => (data[key] as num?)?.toDouble();
    DateTime? asDate(String key) => data[key] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(asInt(key)!);

    _model.etapereach = asInt('etapereach') ?? _model.etapereach;
    _model.prenom = data['prenom'] as String? ?? _model.prenom;
    _model.textFieldprenomTextController?.text =
        data['prenomField'] as String? ?? '';
    _model.themeselected = data['themeselected'] as String? ?? 'base1';
    _model.darkmodel = data['darkmodel'] as bool? ?? false;
    _model.respifini = data['respifini'] as bool? ?? false;
    _model.q2 = asInt('q2') ?? 0;
    _model.q3 = asInt('q3') ?? 0;
    setOnboardingGender(_genderFromAnswer(_model.q3));
    _model.q4 = asInt('q4') ?? 0;
    _model.q6 = asInt('q6') ?? 0;
    _model.q7 = asInt('q7') ?? 0;
    _model.q9 = asInt('q9') ?? 0;
    _model.q10 = asInt('q10') ?? 0;
    _model.q14 = asInt('q14') ?? 0;
    _model.q15 = asInt('q15') ?? 0;
    _model.worries =
        (data['worries'] as List?)?.whereType<String>().toList() ?? [];
    _model.q16 = asInt('q16') ?? 0;
    _model.q17 = asInt('q17') ?? 0;
    _model.q18 = asInt('q18') ?? 0;
    _model.q19 = ((data['q19'] as List?) ?? const [])
        .whereType<String>()
        .map((name) => Soujets.values.asNameMap()[name])
        .whereType<Soujets>()
        .toList();
    _model.q40 = asInt('q40') ?? 0;
    _model.q41 = asInt('q41') ?? 0;
    _model.q42 = asInt('q42') ?? 0;
    _model.q43 = asInt('q43') ?? 0;
    _model.q44 = asInt('q44') ?? 0;
    _model.countControllerValue = asInt('count');
    _model.datePicked1 = asDate('start');
    _model.datePicked2 = asDate('end');
    final objectifs = data['objectifs'] as String?;
    if (objectifs != null && objectifs.isNotEmpty) {
      _model.textController2?.text = objectifs;
    }
    _model.sliderValue = asDouble('slider');
    _model.ratingBarValue2 = asDouble('rating');
    _model.switchValue1 = data['switch1'] as bool? ?? false;
    _model.switchValue2 = data['switch2'] as bool? ?? false;

    _model.etape = step;
    // Écrans de question : le bouton reste désactivé tant que l'utilisateur
    // n'a pas répondu. Écrans de transition (bouton activé après quelques
    // secondes) : on le réactive directement.
    _model.isclick =
        _timedSteps.contains(step) ? true : data['isclick'] as bool? ?? true;
    safeSetState(() {});
    _goToStep(step);

    // Écrans animés : on rejoue leur déroulé depuis le début.
    if (step == kBreathingStep) {
      _prepareBreathing();
    } else if (step == kPlanStep) {
      unawaited(_runPlanPreparation());
    }
    return true;
  }

  /// Ligne du « Plan pour … » : coche dans un cercle puis le texte, qui
  /// passe à la ligne sous l'icône.
  Widget _planItem(String text) {
    final color = FlutterFlowTheme.of(context).secondary;
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 6.0),
              child: Icon(Icons.task_alt_rounded, color: color, size: 19.0),
            ),
          ),
          TextSpan(text: text),
        ],
      ),
      style: GoogleFonts.poppins(
        color: color,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.5,
      ),
    );
  }

  /// Paywall : achat du paquet [package] de l'offre courante ; `true` si
  /// l'abonnement est actif (déjà abonné quand l'onboarding est rejoué).
  /// Écran d'achat ouvert : `plans`, ou l'offre réduite depuis `cardTop`,
  /// `cardBottom` ou `lastChance` (suivi des achats par origine).
  String _purchaseSource = 'plans';

  Future<bool> _buyPackage(String package) async {
    if (_hasPremiumAccess()) {
      return true;
    }
    final plan = paywallPlanKey(package);
    // Offre de la boutique pas chargée (hors ligne, ou abonnement pas encore
    // créé sur Google Play) : l'achat échouerait sans rien dire.
    if (revenue_cat.paywallOffering?.getPackage(package) == null) {
      UserStats.increment('paywall.offerUnavailable');
      UserStats.increment('paywall.purchase.unavailable.$plan');
      unawaited(revenue_cat.loadOfferings());
      await showPhilConfirmDialog(
        context,
        title: 'Offre indisponible',
        message: 'L\'offre n\'a pas pu être chargée. '
            'Vérifie ta connexion internet et réessaie dans un instant.',
        confirmLabel: 'OK',
        cancelLabel: 'Fermer',
      );
      return false;
    }
    UserStats.increment('paywall.ctaTaps');
    UserStats.increment('paywall.purchase.taps.$plan');
    UserStats.increment('paywall.purchase.tapsFrom.$_purchaseSource');
    final bought = await revenue_cat.purchasePackage(package);
    // Essai démarré ou abonnement acheté, ou achat annulé / refusé par la
    // boutique.
    if (bought) {
      unawaited(UserStats.once('paywall.trialStartedAt'));
      unawaited(UserStats.set({
        'paywall.package': package,
        'paywall.purchaseSource': _purchaseSource,
      }));
      UserStats.increment('paywall.purchase.done.$plan');
      await currentUserReference!
          .update(createUsersRecordData(hasPurchased: true));
    } else {
      UserStats.increment('paywall.purchaseCancelledOrFailed');
      UserStats.increment('paywall.purchase.cancelled.$plan');
    }
    return bought;
  }

  /// Après l'achat : écran suivant de l'onboarding.
  Future<void> _leavePaywall() async {
    _model.dadpurchase = true;
    _exitPaywall(canContinue: false);
    await Future.delayed(const Duration(milliseconds: 2000));
    _model.isclick = true;
    safeSetState(() {});
  }

  PaywallLinks get _paywallLinks => PaywallLinks(
        onRestore: _restorePurchases,
        onTerms: () => launchURL(isiOS
            ? 'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/a4zk250wyub8/_Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_Apple_(CGU)_(1).pdf'
            : 'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/rw4o9r6l6ooy/Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_App_(CGU)_(1).pdf'),
        onPrivacy: () => launchURL(isiOS
            ? 'https://sites.google.com/view/philo-privacy-policy-french-en/home'
            : 'https://sites.google.com/view/philo-privacypolicy-french-eng/home'),
      );

  /// « Commencer mon parcours » : abonnements annuel et hebdomadaire.
  Future<void> _openPlans() async {
    PhilHaptics.mediumImpact();
    UserStats.increment('paywall.plansViews');
    _purchaseSource = 'plans';
    final bought = await showPaywallScreen(
      context,
      PaywallPlansScreen(onPurchase: _buyPackage, links: _paywallLinks),
    );
    if (bought && mounted) {
      await _leavePaywall();
    }
  }

  /// « Profiter de l'offre » : offre réduite, jusqu'à [deadline].
  Future<void> _openOffer(DateTime deadline, String source) async {
    PhilHaptics.mediumImpact();
    UserStats.increment('paywall.offerViews');
    UserStats.increment('paywall.offerOpenedFrom.$source');
    _purchaseSource = source;
    final bought = await showPaywallScreen(
      context,
      PaywallOfferScreen(
        deadline: deadline,
        onPurchase: _buyPackage,
        links: _paywallLinks,
      ),
    );
    if (bought && mounted) {
      await _leavePaywall();
    }
  }

  /// Paywall : « Restaurer mes achats ». Un abonnement retrouvé fait passer
  /// le paywall comme un achat.
  Future<void> _restorePurchases() async {
    PhilHaptics.lightImpact();
    UserStats.increment('paywall.restoreTaps');
    await revenue_cat.restorePurchases();
    if (!mounted) {
      return;
    }
    if (revenue_cat.activeEntitlementIds.contains(kPremiumEntitlement)) {
      unawaited(UserStats.set({'paywall.restored': true}));
      _model.dadpurchase = true;
      await currentUserReference!
          .update(createUsersRecordData(hasPurchased: true));
      _exitPaywall(canContinue: true);
    } else {
      await showPhilConfirmDialog(
        context,
        title: 'Aucun achat trouvé',
        message: isiOS
            ? 'Aucun abonnement n\'est associé à ton compte Apple.'
            : 'Aucun abonnement n\'est associé à ton compte Google Play.',
        confirmLabel: 'OK',
        cancelLabel: 'Fermer',
      );
    }
  }

  /// Versions de test : maintenir le cadenas du paywall 3 s passe le
  /// paywall et active le premium sur ce téléphone (voir `_TesterUnlock`).
  Future<void> _unlockAsTester() async {
    if (_model.etape != kPaywallStep) {
      return;
    }
    PhilHaptics.heavyImpact();
    // Pour exclure les testeurs des chiffres.
    unawaited(UserStats.set({'paywall.testerUnlock': true}));
    await revenue_cat.enableTesterPremium();
    _model.dadpurchase = true;
    _exitPaywall(canContinue: true);
  }

  /// Affiche l'écran [step]. Avant le premier affichage du PageView, on crée
  /// directement le contrôleur sur cette page.
  void _goToStep(int step) {
    final controller = _model.paywallyController;
    if (controller != null && controller.hasClients) {
      controller.jumpToPage(step);
    } else {
      _model.paywallyController = PageController(initialPage: step);
    }
  }

  /// Étapes qu'on ne peut pas rejouer en revenant en arrière (exercice,
  /// préparation du plan, demande système des notifications).
  static const _noReturnSteps = {
    OnboardingStep.welcome,
    OnboardingStep.breathing,
    OnboardingStep.notificationPermission,
    OnboardingStep.plan,
  };

  bool get _canGoBack {
    final step = _model.etape ?? 0;
    return step > 0 &&
        !_model.isNavigating &&
        onboardingSectionOf(OnboardingStep.values[step]) != null &&
        !_noReturnSteps.contains(OnboardingStep.values[step - 1]);
  }

  /// Retour à l'étape précédente : sa réponse est déjà donnée, « Continuer »
  /// est donc actif.
  Future<void> _goBack() async {
    if (!_canGoBack) {
      return;
    }
    _model.etape = _model.etape! - 1;
    _model.isclick = true;
    // De retour sur les soucis : on peut de nouveau les modifier.
    _worriesAnswered = false;
    safeSetState(() {});
    await _model.paywallyController?.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.ease,
    );
  }

  /// Si l'utilisateur a déjà atteint le paywall lors d'une session
  /// précédente sans s'abonner, on le ramène directement dessus au lieu de
  /// recommencer tout l'onboarding. S'il a déjà terminé, on l'envoie dans
  /// l'app.
  Future<void> _resumeAtPaywallIfNeeded() async {
    if (!loggedIn || currentUserReference == null) {
      return;
    }
    final UsersRecord userDoc;
    try {
      userDoc = await UsersRecord.getDocumentOnce(currentUserReference!)
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return;
    }
    if (userDoc.comptefini) {
      // Compte déjà terminé (abonnement pris) : on ne refait pas
      // l'onboarding, on entre dans l'app.
      if (mounted) {
        SwipePageWidget.onboardingJustFinished = true;
        context.goNamed(SwipePageWidget.routeName);
      }
      return;
    }
    // Près de la fin (dès les avis des utilisateurs), on reprend directement
    // sur le paywall. Le seuil est assez bas pour couvrir les comptes
    // enregistrés avec les numérotations précédentes, où l'écran juste avant
    // le paywall portait un numéro plus petit (37 puis 38).
    if (userDoc.onboardstep < OnboardingStep.socialProof.index) {
      return;
    }
    if (userDoc.displayName.isNotEmpty) {
      _model.prenom = userDoc.displayName;
    }
    // Abonné mais l'app a été fermée avant la fin : on passe à l'écran suivant.
    final step = userDoc.hasPurchased || _hasPremiumAccess()
        ? kPaywallStep + 1
        : kPaywallStep;
    _model.etape = step;
    _model.isclick = true;
    safeSetState(() {});
    _goToStep(step);
  }

  Future<void> _debugJumpToStep(int step, {bool skipBreathing = false}) async {
    // Les étapes écrivent dans le document utilisateur : il faut un compte.
    if (!loggedIn) {
      await authManager.signInAnonymously(context);
    }
    if (_model.prenom == null || _model.prenom == 'prenom') {
      _model.prenom = 'Antoine';
    }
    _model.etape = step;
    _model.isclick = true;
    safeSetState(() {});
    _goToStep(step);
    if (step == kBreathingStep) {
      if (skipBreathing) {
        _breathingStarted = true;
        await _finishBreathing();
      } else {
        _prepareBreathing();
      }
    } else if (step == kPlanStep) {
      await _runPlanPreparation();
    }
  }

  int _planRun = 0;

  /// Préparation du plan : le cercle avance par paliers (environ 28 s),
  /// puis la carte « Ton plan est prêt ! » s'affiche et le bouton
  /// « Continuer » s'active 3 s plus tard.
  Future<void> _runPlanPreparation() async {
    final run = ++_planRun;
    bool stillOnPlan() =>
        mounted && run == _planRun && _model.etape == kPlanStep;

    // La jauge avance en continu (jamais d'écran figé) pendant 14 s, puis
    // « Continuer » s'active 1,5 s après le plan prêt.
    const duration = Duration(milliseconds: 14000);
    const tick = Duration(milliseconds: 50);
    _model.isclick = false;
    _model.planevol = 0.0;
    safeSetState(() {});
    final stopwatch = Stopwatch()..start();
    // Prochaine étape de la liste à cocher (une vibration à chaque coche).
    var nextStep = 0;
    const thresholds = PlanPreparationWidget.stepThresholds;
    while (stopwatch.elapsed < duration) {
      await Future.delayed(tick);
      if (!stillOnPlan()) {
        return;
      }
      final t = stopwatch.elapsedMilliseconds / duration.inMilliseconds;
      _model.planevol = Curves.easeInOut.transform(t.clamp(0.0, 1.0));
      while (nextStep < thresholds.length &&
          _model.planevol! >= thresholds[nextStep]) {
        PhilHaptics.mediumImpact();
        nextStep++;
      }
      safeSetState(() {});
    }
    _model.planevol = 1.0;
    safeSetState(() {});
    // Plan prêt : vibration de fête.
    PhilHaptics.celebrate();
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!stillOnPlan()) {
      return;
    }
    _model.isclick = true;
    safeSetState(() {});
  }

  /// Objectif choisi à la question « Que voudrais-tu améliorer en priorité ? ».
  String _planObjective() {
    switch (_model.q10) {
      case 2:
        return 'Améliorer ton dialogue intérieur';
      case 3:
        return 'Améliorer ta relation aux autres';
      case 4:
        return 'Retrouver ta motivation';
      default:
        return 'Prendre confiance en toi';
    }
  }

  /// Sortie de l'exercice de respiration en cours : son contenu s'efface et
  /// le fond redevient rose avant que l'écran suivant arrive.
  bool _leavingBreathing = false;

  /// Écran des soucis : ciel en haut, herbe en bas (onboarding_worries.dart).
  bool get _showsWorries => _model.etape == OnboardingStep.worries.index;

  /// Paywall : collines en haut, herbe en bas (onboarding_paywall.dart).
  bool get _showsPaywall => _model.etape == kPaywallStep;

  /// Durée du fondu entre l'onboarding et le paywall, dans les deux sens.
  static const _paywallFade = Duration(milliseconds: 450);

  /// Le paywall en plein écran, par-dessus l'onboarding : il apparaît et
  /// disparaît en fondu, sans que la page en dessous change de taille.
  Widget _buildPaywallOverlay() => AnimatedSwitcher(
        duration: _paywallFade,
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: _showsPaywall
            ? ColoredBox(
                key: const ValueKey('paywall'),
                color: isiOS ? kWorriesSky : kPaywallGrass,
                child: isiOS
                    ? _buildTrialPaywall()
                    : OnboardingPaywall(
                        firstName: _model.prenom ?? '',
                        worries: _model.worries,
                        unlockIcon: (icon) => _TesterUnlock(
                            onUnlock: _unlockAsTester, child: icon),
                        onStart: _openPlans,
                        onOffer: _openOffer,
                      ),
              )
            : const SizedBox.shrink(key: ValueKey('onboarding')),
      );

  /// iPhone : l'écran « Comment fonctionne l'essai gratuit ? » et
  /// l'abonnement annuel avec son essai.
  Widget _buildTrialPaywall() => TrialPaywall(
        reminder: _model.switchValue1 ?? false,
        onReminderChanged: (value) {
          unawaited(UserStats.set({'paywall.reminderOn': value}));
          safeSetState(() => _model.switchValue1 = value);
        },
        unlockIcon: (icon) =>
            _TesterUnlock(onUnlock: _unlockAsTester, child: icon),
        onPurchase: (package) async {
          _purchaseSource = 'trialPage';
          final bought = await _buyPackage(package);
          if (bought && mounted) {
            await _leavePaywall();
          }
          return bought;
        },
        links: _paywallLinks,
      );

  /// Arrivée sur le paywall depuis l'étape précédente : le paywall apparaît
  /// en fondu par-dessus, puis la page passe en dessous sans animation.
  Future<void> _enterPaywall() async {
    _model.etape = kPaywallStep;
    _model.isclick = true;
    safeSetState(() {});
    await Future.delayed(_paywallFade);
    if (mounted) {
      _model.paywallyController?.jumpToPage(kPaywallStep);
    }
  }

  /// Sortie du paywall : la page suivante est placée dessous, puis le
  /// paywall s'efface en fondu.
  void _exitPaywall({required bool canContinue}) {
    _model.etape = kPaywallStep + 1;
    _model.isclick = canContinue;
    safeSetState(() {});
    _model.paywallyController?.jumpToPage(kPaywallStep + 1);
  }

  /// Écran des soucis : « Continuer » a été touché une fois, Phil' répond
  /// (« Beaucoup de personnes… ») avant l'écran suivant.
  bool _worriesAnswered = false;

  void _toggleWorry(String worry) {
    PhilHaptics.mediumImpact();
    final selected = !_model.worries.contains(worry);
    _model.worries = selected
        ? [..._model.worries, worry]
        : _model.worries.where((w) => w != worry).toList();
    _model.isclick = _model.worries.isNotEmpty;
    logFirebaseEvent('onboarding_worry',
        parameters: {'worry': worry, 'selected': selected.toString()});
    safeSetState(() {});
    _saveProgress();
  }

  /// Exercice de respiration affiché (et pas en train de s'effacer).
  bool get _showsBreathing =>
      _model.etape == kBreathingStep && !_leavingBreathing;

  /// L'utilisateur a touché « Tap pour commencer » : le cercle, les textes
  /// et les vibrations démarrent à ce moment-là.
  bool _breathingStarted = false;

  /// Arrivée sur l'exercice : écran d'attente jusqu'au toucher.
  void _prepareBreathing() {
    _breathingRun++;
    _model.canclickas = false;
    _model.showBreathingCelebration = false;
    safeSetState(() => _breathingStarted = false);
  }

  void _startBreathing() {
    if (_breathingStarted) {
      return;
    }
    PhilHaptics.mediumImpact();
    _model.canclickas = false;
    _model.showBreathingCelebration = false;
    safeSetState(() => _breathingStarted = true);
  }

  // Incrémenté à chaque lancement de l'exercice, pour qu'un ancien minuteur
  // n'affiche pas la fin d'un exercice relancé entre-temps.
  int _breathingRun = 0;

  /// Fin de l'exercice de respiration (`BreathingSession`, ou saut en
  /// debug) : la carte « Bravo » apparaît, les feux d'artifice 1 s plus tard
  /// (géré par la carte) et le bouton « Continuer » 2 s après eux.
  Future<void> _finishBreathing() async {
    final run = ++_breathingRun;
    bool stillOnExercise() =>
        mounted && run == _breathingRun && _model.etape == kBreathingStep;

    _model.canclickas = false;
    _model.showBreathingCelebration = false;
    safeSetState(() {});

    _model.showBreathingCelebration = true;
    PhilHaptics.celebrate();
    safeSetState(() {});

    await Future.delayed(const Duration(milliseconds: 3000));
    if (!stillOnExercise()) {
      return;
    }
    _model.canclickas = true;
    safeSetState(() {});
  }

  /// Debug uniquement : flèches « ‹ › » pour passer d'un écran à l'autre.
  Widget _buildDebugStepNavigator() {
    final step = _model.etape ?? 0;
    Widget arrow(IconData icon, int target) => InkWell(
          onTap: target < 0 || target > kLastOnboardingStep
              ? null
              : () => _debugJumpToStep(target),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Icon(icon, color: Colors.white, size: 26.0),
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(Icons.chevron_left, step - 1),
          Text(
            '$step',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.0,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          arrow(Icons.chevron_right, step + 1),
        ],
      ),
    );
  }

  /// [time] ramenée au jour de [day] (les roues comparent date et heure).
  static DateTime _sameDay(DateTime day, DateTime time) =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute);

  /// Valeur de `users.genre` pour la réponse « Quel est ton genre ? ».
  static String? _genderFromAnswer(int? answer) => switch (answer) {
        1 => kGenderFemale,
        2 => kGenderMale,
        3 => kGenderOther,
        _ => null,
      };

  /// Questions : « Continuer » reste désactivé jusqu'à la réponse.
  static const _questionSteps = {
    OnboardingStep.discoverySource,
    OnboardingStep.gender,
    OnboardingStep.firstName,
    OnboardingStep.age,
    OnboardingStep.relationship,
    OnboardingStep.job,
    OnboardingStep.religion,
    OnboardingStep.zodiac,
    OnboardingStep.stuck,
    OnboardingStep.stuckFeeling,
    OnboardingStep.triedToChange,
    OnboardingStep.methods,
    OnboardingStep.methodsOutcome,
    OnboardingStep.worries,
    OnboardingStep.dailyFeeling,
    OnboardingStep.priority,
    OnboardingStep.afterBreathing,
    OnboardingStep.topics,
  };

  /// Écrans où Phil' parle : « Continuer » s'active dès qu'il a fini sa
  /// phrase ([_onSpeechDone]).
  static const _speechSteps = {
    OnboardingStep.greeting,
    OnboardingStep.understood,
    OnboardingStep.howToUse,
  };

  void _onSpeechDone(OnboardingStep step) {
    if (mounted && _model.etape == step.index) {
      safeSetState(() => _model.isclick = true);
    }
  }

  /// Écrans qui gèrent eux-mêmes leur bouton.
  static const _selfManagedSteps = {
    OnboardingStep.welcome,
    OnboardingStep.breathing,
    OnboardingStep.plan,
    OnboardingStep.afterPurchase,
    OnboardingStep.limitedAccess,
  };

  /// Phil' a fini de se présenter sur l'écran d'accueil.
  bool _welcomeDone = false;

  bool get _hidesContinue =>
      _model.etape == OnboardingStep.welcome.index && !_welcomeDone;

  /// État de « Continuer » à l'arrivée sur une étape. Il dépend de l'étape
  /// elle-même et non de l'écran d'avant, pour que l'ordre des étapes puisse
  /// changer. Les autres écrans (à lire) ont le bouton actif tout de suite.
  void _onArrive(int page) {
    if (page < 0 || page >= OnboardingStep.values.length) {
      return;
    }
    final step = OnboardingStep.values[page];
    // Suivi dans Firestore : étapes atteintes, affichages du paywall.
    unawaited(UserStats.onboardingStep(page, step.name));
    if (step == OnboardingStep.paywall) {
      UserStats.increment('paywall.views');
    }
    // Étape d'avant : les images du paywall se chargent pendant ce temps.
    if (step == OnboardingStep.socialProof) {
      unawaited(precachePaywallImages(context));
    }
    if (_selfManagedSteps.contains(step)) {
      return;
    }
    _model.isclick =
        !_questionSteps.contains(step) && !_speechSteps.contains(step);
    safeSetState(() {});
  }

  bool _hasPremiumAccess() =>
      _model.dadpurchase == true ||
      valueOrDefault<bool>(currentUserDocument?.hasPurchased, false) ||
      revenue_cat.activeEntitlementIds.contains(kPremiumEntitlement);

  /// « jeremy » -> « Jeremy », « marie-claire » -> « Marie-Claire ».
  static String _capitalizeFirstName(String input) => input
      .trim()
      .split(' ')
      .where((word) => word.isNotEmpty)
      .map((word) => word
          .split('-')
          .map((part) =>
              part.isEmpty ? part : part[0].toUpperCase() + part.substring(1))
          .join('-'))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      // Même image que l'écran de démarrage (voir FFRoute dans nav.dart).
      return const SplashImage();
    }
    if (_showIntro) {
      return PhilIntroStory(
        onStart: () => safeSetState(() => _showIntro = false),
      );
    }
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: PopScope(
        canPop: false,
        child: Scaffold(
          key: scaffoldKey,
          backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
          body: AnimatedContainer(
            duration: _kBreathingFade,
            decoration: BoxDecoration(
              // Exercice de respiration : fond sombre de la séance
              // (breathing_session.dart).
              color: _showsBreathing
                  ? kBreathingNightTop
                  : _showsWorries
                      ? kWorriesSky
                      : FlutterFlowTheme.of(context).primary,
            ),
            child: Stack(
              children: [
                Align(
                  alignment: AlignmentDirectional(0.0, 0.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      // Le paywall s'affiche par-dessus (voir plus bas) : rien
                      // ne change ici, pour que le fondu reste net.
                      Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                            20.0,
                            MediaQuery.paddingOf(context).top + 6.0,
                            24.0,
                            12.0),
                        child: OnboardingProgressHeader(
                          step: OnboardingStep.values[_model.etape ?? 0],
                          onBack: _canGoBack ? _goBack : null,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          height: 500.0,
                          child: PageView(
                            physics: const NeverScrollableScrollPhysics(),
                            controller: _model.paywallyController ??=
                                PageController(initialPage: 0),
                            // Chaque changement d'écran enregistre la
                            // progression.
                            onPageChanged: (page) {
                              _saveProgress();
                              // Après « Continuer » (pas lors d'une reprise).
                              if (_model.isNavigating) {
                                _onArrive(page);
                              }
                            },
                            scrollDirection: Axis.horizontal,
                            children: [
                              // OnboardingStep.welcome
                              // Écran 0 : carrousel de présentation de l'app.
                              OnboardingWelcome(
                                onFinished: () =>
                                    safeSetState(() => _welcomeDone = true),
                              ),
                              // OnboardingStep.discoverySource
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(),
                                            child: Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      30.0, 0.0, 30.0, 0.0),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  PhilQuestionHeader(
                                                    padding: EdgeInsets.zero,
                                                    text:
                                                        'Comment as-tu entendu parler de Phil\'O ?',
                                                  ),
                                                  Text(
                                                    'Sélectionnez une option pour continuer',
                                                    textAlign: TextAlign.center,
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .raleway(
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                ].divide(
                                                    SizedBox(height: 16.0)),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              decoration: BoxDecoration(),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q2 = 1;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q2 == 1,
                                                        label: 'TikTok'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q2 = 2;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q2 == 2,
                                                        label: 'Instagram'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q2 = 3;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q2 == 3,
                                                        label: isiOS
                                                            ? 'App Store'
                                                            : 'Google Play Store'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q2 = 4;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q2 == 4,
                                                        label: 'Ami/Famille'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q2 = 5;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q2 == 5,
                                                        label: 'Autre'),
                                                  ),
                                                ].divide(SizedBox(
                                                    height:
                                                        kOnboardingAnswerGap)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // OnboardingStep.gender
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text: 'Quel est ton genre ?',
                                            ),
                                            Text(
                                              'Pour t’envoyer des affirmations qui te correspondent vraiment',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q3 = 1;
                                                setOnboardingGender(
                                                    _genderFromAnswer(1));
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q3 == 1,
                                                  label: 'Femme'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q3 = 2;
                                                setOnboardingGender(
                                                    _genderFromAnswer(2));
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q3 == 2,
                                                  label: 'Homme'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q3 = 3;
                                                setOnboardingGender(
                                                    _genderFromAnswer(3));
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q3 == 3,
                                                  label: 'Autre'),
                                            ),
                                          ].divide(SizedBox(
                                              height: kOnboardingAnswerGap)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.firstName
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Salut ! Moi c\'est *Phil\'* ! Comment tu t\'appelles ?',
                                            ),
                                            Text(
                                              'Ton nom',
                                              textAlign: TextAlign.center,
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.raleway(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(32.0),
                                              ),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 1.0,
                                                                0.0, 0.0),
                                                    child: Container(
                                                      width: MediaQuery.sizeOf(
                                                                  context)
                                                              .width *
                                                          0.7,
                                                      child: TextFormField(
                                                        controller: _model
                                                            .textFieldprenomTextController,
                                                        focusNode: _model
                                                            .textFieldprenomFocusNode,
                                                        onChanged: (_) =>
                                                            EasyDebounce
                                                                .debounce(
                                                          '_model.textFieldprenomTextController',
                                                          Duration(
                                                              milliseconds:
                                                                  2000),
                                                          () async {
                                                            _model.isclick =
                                                                true;
                                                            safeSetState(() {});
                                                          },
                                                        ),
                                                        autofocus: false,
                                                        enabled: true,
                                                        obscureText: false,
                                                        decoration:
                                                            InputDecoration(
                                                          isDense: true,
                                                          labelStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .override(
                                                                    font: GoogleFonts
                                                                        .raleway(
                                                                      fontWeight: FlutterFlowTheme.of(
                                                                              context)
                                                                          .labelMedium
                                                                          .fontWeight,
                                                                      fontStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .labelMedium
                                                                          .fontStyle,
                                                                    ),
                                                                    color: FlutterFlowTheme.of(
                                                                            context)
                                                                        .secondary,
                                                                    fontSize:
                                                                        18.0,
                                                                    letterSpacing:
                                                                        0.0,
                                                                    fontWeight: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelMedium
                                                                        .fontWeight,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelMedium
                                                                        .fontStyle,
                                                                  ),
                                                          hintText: 'Nom',
                                                          hintStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .override(
                                                                    font: GoogleFonts
                                                                        .raleway(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      fontStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .labelMedium
                                                                          .fontStyle,
                                                                    ),
                                                                    color: FlutterFlowTheme.of(
                                                                            context)
                                                                        .secondary,
                                                                    fontSize:
                                                                        18.0,
                                                                    letterSpacing:
                                                                        0.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelMedium
                                                                        .fontStyle,
                                                                  ),
                                                          enabledBorder:
                                                              OutlineInputBorder(
                                                            borderSide:
                                                                BorderSide(
                                                              color: Color(
                                                                  0x00000000),
                                                              width: 1.0,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8.0),
                                                          ),
                                                          focusedBorder:
                                                              OutlineInputBorder(
                                                            borderSide:
                                                                BorderSide(
                                                              color: Color(
                                                                  0x00000000),
                                                              width: 1.0,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8.0),
                                                          ),
                                                          errorBorder:
                                                              OutlineInputBorder(
                                                            borderSide:
                                                                BorderSide(
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .error,
                                                              width: 1.0,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8.0),
                                                          ),
                                                          focusedErrorBorder:
                                                              OutlineInputBorder(
                                                            borderSide:
                                                                BorderSide(
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .error,
                                                              width: 1.0,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        8.0),
                                                          ),
                                                        ),
                                                        style:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .override(
                                                                  font: GoogleFonts
                                                                      .raleway(
                                                                    fontWeight: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontWeight,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  fontSize:
                                                                      18.0,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                        cursorColor:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .primaryText,
                                                        enableInteractiveSelection:
                                                            true,
                                                        validator: _model
                                                            .textFieldprenomTextControllerValidator
                                                            .asValidator(
                                                                context),
                                                      ),
                                                    ),
                                                  ),
                                                  Container(
                                                    width: MediaQuery.sizeOf(
                                                                context)
                                                            .width *
                                                        0.7,
                                                    height: 2.0,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .secondary,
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
                                ),
                              ),
                              // OnboardingStep.age
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text: 'Tu as quel âge ?',
                                            ),
                                            Text(
                                              'Pour te proposer des affirmations adaptées \nà ta période de vie',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q4 = 1;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q4 == 1,
                                                  label: '13 - 24 ans'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q4 = 2;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q4 == 2,
                                                  label: '25 - 34 ans'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q4 = 3;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q4 == 3,
                                                  label: '35 -49 ans'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q4 = 4;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q4 == 4,
                                                  label: '50 ans et +'),
                                            ),
                                          ].divide(SizedBox(
                                              height: kOnboardingAnswerGap)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.relationship
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(),
                                            child: Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      30.0, 0.0, 30.0, 0.0),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  PhilQuestionHeader(
                                                    padding: EdgeInsets.zero,
                                                    text:
                                                        'Obtiens des affirmations selon ta situation relationnelle',
                                                  ),
                                                  Text(
                                                    'Choisis l\'option qui décrit le mieux ta situation',
                                                    textAlign: TextAlign.center,
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .raleway(
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                ].divide(
                                                    SizedBox(height: 16.0)),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              decoration: BoxDecoration(),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q40 = 1;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q40 == 1,
                                                        label:
                                                            'Dans une relation heureuse'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q40 = 2;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q40 == 2,
                                                        label:
                                                            'C\'est compliqué'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q40 = 3;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q40 == 3,
                                                        label: 'Célibataire'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q40 = 4;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q40 == 4,
                                                        label: accord(
                                                            'Ouvert·e aux rencontres')),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q40 = 5;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q40 == 5,
                                                        label:
                                                            'Pas intéressé par ce sujet'),
                                                  ),
                                                ].divide(SizedBox(
                                                    height:
                                                        kOnboardingAnswerGap)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // OnboardingStep.job
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(),
                                            child: Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      30.0, 0.0, 30.0, 0.0),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  PhilQuestionHeader(
                                                    padding: EdgeInsets.zero,
                                                    text:
                                                        'Quelle est ta situation professionelle ?',
                                                  ),
                                                  Text(
                                                    'Sélectionne l\'option qui la décrit la mieux',
                                                    textAlign: TextAlign.center,
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .raleway(
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                ].divide(
                                                    SizedBox(height: 16.0)),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              decoration: BoxDecoration(),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q41 = 1;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q41 == 1,
                                                        label: 'Étudiant'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q41 = 2;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q41 == 2,
                                                        label:
                                                            'À la recherche d\'un emploi'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q41 = 3;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q41 == 3,
                                                        label: 'Employé'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q41 = 4;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q41 == 4,
                                                        label: 'Retraité'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q41 = 5;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q41 == 5,
                                                        label:
                                                            'Parent au foyer'),
                                                  ),
                                                  InkWell(
                                                    splashColor:
                                                        Colors.transparent,
                                                    focusColor:
                                                        Colors.transparent,
                                                    hoverColor:
                                                        Colors.transparent,
                                                    highlightColor:
                                                        Colors.transparent,
                                                    onTap: () async {
                                                      PhilHaptics
                                                          .mediumImpact();
                                                      _model.q41 = 6;
                                                      safeSetState(() {});
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                    },
                                                    child: OnboardingAnswerBox(
                                                        selected:
                                                            _model.q41 == 6,
                                                        label: 'Autre'),
                                                  ),
                                                ].divide(SizedBox(
                                                    height:
                                                        kOnboardingAnswerGap)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // OnboardingStep.religion
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text: 'Es-tu religieux ?',
                                            ),
                                            Text(
                                              'Utilisé pour adapter vos affirmations à vos croyances',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q42 = 1;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q42 == 1,
                                                  label: 'Oui'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q42 = 2;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q42 == 2,
                                                  label: 'Non'),
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              highlightColor:
                                                  Colors.transparent,
                                              onTap: () async {
                                                PhilHaptics.mediumImpact();
                                                _model.q42 = 3;
                                                safeSetState(() {});
                                                _model.isclick = true;
                                                safeSetState(() {});
                                              },
                                              child: OnboardingAnswerBox(
                                                  selected: _model.q42 == 3,
                                                  label:
                                                      'Spirituel mais pas religieux'),
                                            ),
                                          ].divide(SizedBox(
                                              height: kOnboardingAnswerGap)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.zodiac
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Quel est ton signe astrologique ?',
                                            ),
                                            Text(
                                              'Cette information sera utilisée pour personnaliser vos affirmations',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 12.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: SingleChildScrollView(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.max,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 1;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 1,
                                                      label: 'Capricorne'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 2;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 2,
                                                      label: 'Verseau'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 3;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 3,
                                                      label: 'Poisson'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 4;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 4,
                                                      label: 'Bélier'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 5;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 5,
                                                      label: 'Taureau'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 6;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 6,
                                                      label: 'Gémeaux'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 7;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 7,
                                                      label: 'Cancer'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 8;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 8,
                                                      label: 'Lion'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 9;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected: _model.q43 == 9,
                                                      label: 'Vierge'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 10;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected:
                                                          _model.q43 == 10,
                                                      label: 'Balance'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 11;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected:
                                                          _model.q43 == 11,
                                                      label: 'Scorpion'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 12;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected:
                                                          _model.q43 == 12,
                                                      label: 'Sagittaire'),
                                                ),
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    PhilHaptics.mediumImpact();
                                                    _model.q43 = 13;
                                                    safeSetState(() {});
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  },
                                                  child: OnboardingAnswerBox(
                                                      selected:
                                                          _model.q43 == 13,
                                                      label:
                                                          'Je ne crois pas en l\'astrologie'),
                                                ),
                                              ].divide(SizedBox(
                                                  height:
                                                      kOnboardingAnswerGap)),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.greeting
                              PhilSpeechScene(
                                text:
                                    'Ravi de te rencontrer *${_model.prenom ?? ''}* !',
                                onDone: () =>
                                    _onSpeechDone(OnboardingStep.greeting),
                              ),
                              // OnboardingStep.stuck
                              Container(
                                decoration: BoxDecoration(),
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      30.0, 0.0, 30.0, 0.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Est ce que tu as parfois l\'impression de ne pas réussir à avancer dans ta vie ?',
                                            ),
                                            Text(
                                              'Un peu comme un élastique qui te retenait',
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 8.0)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q6 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q6 == 1,
                                                    label: 'Oui, souvent'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q6 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q6 == 2,
                                                    label:
                                                        'Parfois, sur un certains aspects'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q6 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q6 == 3,
                                                    label:
                                                        'Non, mais je veux progresser'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // OnboardingStep.stuckFeeling
                              Container(
                                decoration: BoxDecoration(),
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      30.0, 0.0, 30.0, 0.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Qu\'est ce que tu ressens à l\'idée de ne jamais réussir à avancer ?',
                                            ),
                                            Text(
                                              'Sois le plus honnête possible',
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 8.0)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q7 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q7 == 1,
                                                    label: 'Ça me fait peur'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q7 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q7 == 2,
                                                    label:
                                                        'Ça me met en colêre'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q7 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q7 == 3,
                                                    label:
                                                        'J\'évite d\'y penser'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // OnboardingStep.triedToChange
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          16.0, 0.0, 22.0, 0.0),
                                      child: PhilQuestionHeader(
                                        padding: EdgeInsets.zero,
                                        text:
                                            'Est-ce que tu as déjà essayé d\'évoluer ou de changer ?',
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 32.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q15 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q15 == 1,
                                                    label:
                                                        'Oui, plein de fois'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q15 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q15 == 2,
                                                    label:
                                                        'Quelques tentatives'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q15 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q15 == 3,
                                                    label:
                                                        'Pas vraiment, c\'est nouveau'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 8.0)),
                                ),
                              ),
                              // OnboardingStep.methods
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          16.0, 0.0, 22.0, 0.0),
                                      child: PhilQuestionHeader(
                                        padding: EdgeInsets.zero,
                                        text:
                                            'Quelle méthode as-tu déjà utilisée ?',
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 6.0),
                                              child: Text(
                                                'Plusieurs réponses possibles',
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.raleway(
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondaryText,
                                                  fontSize: 13.0,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 20.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q16 =
                                                      (_model.q16 ?? 0) ^
                                                          (1 << 0);
                                                  _model.isclick =
                                                      _model.q16 != 0;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected:
                                                        ((_model.q16 ?? 0) &
                                                                (1 << 0)) !=
                                                            0,
                                                    label:
                                                        'Affirmations / visualisation'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q16 =
                                                      (_model.q16 ?? 0) ^
                                                          (1 << 1);
                                                  _model.isclick =
                                                      _model.q16 != 0;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected:
                                                        ((_model.q16 ?? 0) &
                                                                (1 << 1)) !=
                                                            0,
                                                    label: 'Méditation / yoga'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q16 =
                                                      (_model.q16 ?? 0) ^
                                                          (1 << 2);
                                                  _model.isclick =
                                                      _model.q16 != 0;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected:
                                                        ((_model.q16 ?? 0) &
                                                                (1 << 2)) !=
                                                            0,
                                                    label:
                                                        'Journaling / écriture'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q16 =
                                                      (_model.q16 ?? 0) ^
                                                          (1 << 3);
                                                  _model.isclick =
                                                      _model.q16 != 0;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected:
                                                        ((_model.q16 ?? 0) &
                                                                (1 << 3)) !=
                                                            0,
                                                    label:
                                                        'Sport / alimentation'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q16 =
                                                      (_model.q16 ?? 0) ^
                                                          (1 << 4);
                                                  _model.isclick =
                                                      _model.q16 != 0;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected:
                                                        ((_model.q16 ?? 0) &
                                                                (1 << 4)) !=
                                                            0,
                                                    label: 'Thérapie'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.methodsOutcome
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          16.0, 0.0, 22.0, 0.0),
                                      child: PhilQuestionHeader(
                                        padding: EdgeInsets.zero,
                                        text:
                                            'Et qu\'est-ce qu\'il s\'est passé ?',
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 32.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q17 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q17 == 1,
                                                    label:
                                                        'J\'ai lâché au bout de quelques jours'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q17 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q17 == 2,
                                                    label:
                                                        'Ça marchait, puis j\'ai arreté'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q17 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q17 == 3,
                                                    label:
                                                        'Pas ou peu de résultat'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q17 = 4;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q17 == 4,
                                                    label: 'Autre'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.worries
                              OnboardingWorries(
                                selected: _model.worries,
                                onToggle: _toggleWorry,
                                responded: _worriesAnswered,
                                onResponseDone: () {
                                  if (_model.etape ==
                                      OnboardingStep.worries.index) {
                                    safeSetState(() => _model.isclick = true);
                                  }
                                },
                              ),
                              // OnboardingStep.dailyFeeling
                              Container(
                                decoration: BoxDecoration(),
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      30.0, 0.0, 30.0, 0.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Comment aimerais-tu te sentir chaque jour, la plupart du temps ?',
                                            ),
                                            Text(
                                              'Choisis le plus parlant pour toi',
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 8.0)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q9 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q9 == 1,
                                                    label: 'Plus en paix'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q9 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q9 == 2,
                                                    label: 'Plus confiant'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q9 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q9 == 3,
                                                    label: 'Plus libre'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q9 = 4;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q9 == 4,
                                                    label: 'Plus d\'énergie'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // OnboardingStep.priority
                              Container(
                                decoration: BoxDecoration(),
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      30.0, 0.0, 30.0, 0.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Que voudrais-tu améliorer à partir de maintenant ?',
                                            ),
                                          ].divide(SizedBox(height: 8.0)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q10 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q10 == 1,
                                                    label:
                                                        'Ma confiance en moi'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q10 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q10 == 2,
                                                    label:
                                                        'Mon dialogue intérieur'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q10 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q10 == 3,
                                                    label:
                                                        'Ma relation aux autres'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q10 = 4;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q10 == 4,
                                                    label:
                                                        'Ma motivation, me dépasser'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // OnboardingStep.understood
                              PhilSpeechScene(
                                text:
                                    'C\'est très clair *${_model.prenom ?? ''}*',
                                onDone: () =>
                                    _onSpeechDone(OnboardingStep.understood),
                              ),
                              // OnboardingStep.comparison
                              const OnboardingComparison(),
                              // OnboardingStep.howToUse
                              PhilSpeechScene(
                                text:
                                    'Pour te montrer comment utiliser l\'application, je t\'ai '
                                    'préparé un *petit exercice* rien que pour toi',
                                onDone: () =>
                                    _onSpeechDone(OnboardingStep.howToUse),
                              ),
                              // OnboardingStep.breathing
                              // S'efface avant l'écran suivant (voir _leavingBreathing).
                              AnimatedOpacity(
                                opacity: _leavingBreathing ? 0.0 : 1.0,
                                duration: _kBreathingFade,
                                // Le contenu n'est construit qu'au départ :
                                // ses animations démarrent à ce moment-là.
                                child: !_breathingStarted
                                    ? BreathingStartPrompt(
                                        onStart: _startBreathing,
                                        padding: _kBreathingPadding,
                                      )
                                    // Même séance que la Pratique du jour :
                                    // 6 cycles de cohérence cardiaque (1 min).
                                    : BreathingSession(
                                        rhythm: kBreathingRhythms.first,
                                        cycles: 6,
                                        affirmations: const [
                                          'Je m\'accorde ce moment pour moi.',
                                          'Je suis en paix avec moi-même.',
                                          'Je mérite d\'être heureux·se.',
                                        ].map(accord).toList(),
                                        onFinished: () =>
                                            unawaited(_finishBreathing()),
                                        padding: _kBreathingPadding,
                                      ),
                              ),
                              // OnboardingStep.afterBreathing
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          16.0, 0.0, 22.0, 0.0),
                                      child: PhilQuestionHeader(
                                        padding: EdgeInsets.zero,
                                        text:
                                            'Comment te sens - tu après cette expérience ?',
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 32.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q14 = 1;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q14 == 1,
                                                    label: 'Apaisé'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q14 = 2;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q14 == 2,
                                                    label: 'Surpris'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q14 = 3;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q14 == 3,
                                                    label: 'Energisé'),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  _model.q14 = 4;
                                                  _model.isclick = true;
                                                  safeSetState(() {});
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q14 == 4,
                                                    label: 'Sceptique'),
                                              ),
                                            ].divide(SizedBox(
                                                height: kOnboardingAnswerGap)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 8.0)),
                                ),
                              ),
                              // OnboardingStep.progressChart
                              const OnboardingProgressChart(),
                              // OnboardingStep.topics
                              Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                    30.0, 0.0, 30.0, 0.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          PhilQuestionHeader(
                                            padding: EdgeInsets.zero,
                                            text:
                                                'Quels sujets t\'intéressent ?',
                                          ),
                                          Text(
                                            'Tu peux en sélectionner plusieurs',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.raleway(
                                                    fontWeight:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontWeight,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  letterSpacing: 0.0,
                                                  fontWeight:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontWeight,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ].divide(SizedBox(height: 16.0)),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 32.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          alignment:
                                              AlignmentDirectional(0.0, 0.0),
                                          child: GridView(
                                            padding: EdgeInsets.zero,
                                            gridDelegate:
                                                SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              crossAxisSpacing: 12.0,
                                              mainAxisSpacing:
                                                  kOnboardingAnswerGap,
                                              mainAxisExtent: 56.0,
                                            ),
                                            shrinkWrap: true,
                                            scrollDirection: Axis.vertical,
                                            children: [
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.confiance)) {
                                                    _model.removeFromQ19(
                                                        Soujets.confiance);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.confiance);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.confiance),
                                                    label: 'Confiance en soi',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.amour)) {
                                                    _model.removeFromQ19(
                                                        Soujets.amour);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.amour);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.amour),
                                                    label: 'Amour de soi',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.motivation)) {
                                                    _model.removeFromQ19(
                                                        Soujets.motivation);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.motivation);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.motivation),
                                                    label: 'Motivation',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.objectif)) {
                                                    _model.removeFromQ19(
                                                        Soujets.objectif);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.objectif);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.objectif),
                                                    label: 'Objectifs',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.reussite)) {
                                                    _model.removeFromQ19(
                                                        Soujets.reussite);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.reussite);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.reussite),
                                                    label: 'Réussite',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.relation)) {
                                                    _model.removeFromQ19(
                                                        Soujets.relation);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.relation);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.relation),
                                                    label: 'Relations',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.positif)) {
                                                    _model.removeFromQ19(
                                                        Soujets.positif);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.positif);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.positif),
                                                    label: 'Positivité',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.serein)) {
                                                    _model.removeFromQ19(
                                                        Soujets.serein);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.serein);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.serein),
                                                    label: 'Sérénité',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.apaisement)) {
                                                    _model.removeFromQ19(
                                                        Soujets.apaisement);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.apaisement);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.apaisement),
                                                    label: 'Apaisement',
                                                    chip: true),
                                              ),
                                              InkWell(
                                                splashColor: Colors.transparent,
                                                focusColor: Colors.transparent,
                                                hoverColor: Colors.transparent,
                                                highlightColor:
                                                    Colors.transparent,
                                                onTap: () async {
                                                  PhilHaptics.mediumImpact();
                                                  if (_model.q19.contains(
                                                      Soujets.ambition)) {
                                                    _model.removeFromQ19(
                                                        Soujets.ambition);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.addToQ19(
                                                        Soujets.ambition);
                                                    _model.isclick = true;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                child: OnboardingAnswerBox(
                                                    selected: _model.q19
                                                        .contains(
                                                            Soujets.ambition),
                                                    label: 'Ambition',
                                                    chip: true),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.theme
                              Container(
                                decoration: BoxDecoration(),
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      30.0, 0.0, 30.0, 0.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            Text(
                                              'Avec quel thème souhaites tu commencer ?',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    fontSize: 20.0,
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w800,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                            Text(
                                              'Choisissez parmi une large sélection de thèmes ou créez le votre ultérieurement',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.poppins(
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    color: Color(0xFF80878C),
                                                    letterSpacing: 0.0,
                                                    fontWeight:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontWeight,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 5.0)),
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          height: 500.0,
                                          decoration: BoxDecoration(),
                                          child: ThemeGrid(
                                            themes: kPhilThemes,
                                            selectedId:
                                                _model.themeselected ?? 'base1',
                                            // Couronne sur les thèmes premium,
                                            // mais le choix reste possible : ils
                                            // sont inclus dans l'essai.
                                            isPremium: revenue_cat
                                                .activeEntitlementIds
                                                .contains(kPremiumEntitlement),
                                            onSelect: (theme) {
                                              PhilHaptics.selectionClick();
                                              _model.themeselected = theme.id;
                                              _model.darkmodel = theme.isDark;
                                              safeSetState(() {});
                                            },
                                          ),
                                        ),
                                      ),
                                    ].divide(SizedBox(height: 16.0)),
                                  ),
                                ),
                              ),
                              // OnboardingStep.notificationSettings
                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      width: 100.0,
                                      height: 100.0,
                                      decoration: BoxDecoration(
                                        image: DecorationImage(
                                          fit: BoxFit.cover,
                                          image: Image.asset(
                                            'assets/images/Untitled_design_(75).png',
                                          ).image,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(),
                                      child: Align(
                                        alignment:
                                            AlignmentDirectional(0.0, 0.0),
                                        child: Text(
                                          'Combien d\'affirmations souhaites tu recevoir par jours ?',
                                          textAlign: TextAlign.center,
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.raleway(
                                                  fontWeight: FontWeight.w800,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .secondary,
                                                fontSize: 20.0,
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w800,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(),
                                        child: Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  30.0, 0.0, 30.0, 0.0),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                decoration: BoxDecoration(),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.max,
                                                  children: [
                                                    Container(
                                                      decoration:
                                                          BoxDecoration(),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.max,
                                                        children: [
                                                          Text(
                                                            'Affirmation quotidiennes',
                                                            style: FlutterFlowTheme
                                                                    .of(context)
                                                                .bodyMedium
                                                                .override(
                                                                  font: GoogleFonts
                                                                      .raleway(
                                                                    fontWeight: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontWeight,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  fontSize:
                                                                      16.0,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                          ),
                                                          Padding(
                                                            padding:
                                                                EdgeInsetsDirectional
                                                                    .fromSTEB(
                                                                        0.0,
                                                                        20.0,
                                                                        0.0,
                                                                        0.0),
                                                            child: Container(
                                                              width: 120.0,
                                                              height: 40.0,
                                                              decoration:
                                                                  BoxDecoration(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            8.0),
                                                                shape: BoxShape
                                                                    .rectangle,
                                                              ),
                                                              child:
                                                                  FlutterFlowCountController(
                                                                decrementIconBuilder:
                                                                    (enabled) =>
                                                                        Icon(
                                                                  Icons
                                                                      .remove_rounded,
                                                                  color: enabled
                                                                      ? FlutterFlowTheme.of(
                                                                              context)
                                                                          .secondaryText
                                                                      : FlutterFlowTheme.of(
                                                                              context)
                                                                          .alternate,
                                                                  size: 30.0,
                                                                ),
                                                                incrementIconBuilder:
                                                                    (enabled) =>
                                                                        Icon(
                                                                  Icons
                                                                      .add_rounded,
                                                                  color: enabled
                                                                      ? FlutterFlowTheme.of(
                                                                              context)
                                                                          .secondary
                                                                      : FlutterFlowTheme.of(
                                                                              context)
                                                                          .alternate,
                                                                  size: 30.0,
                                                                ),
                                                                countBuilder:
                                                                    (count) =>
                                                                        Text(
                                                                  count
                                                                      .toString(),
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .titleLarge
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .interTight(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .titleLarge
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .titleLarge
                                                                              .fontStyle,
                                                                        ),
                                                                        fontSize:
                                                                            30.0,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .titleLarge
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .titleLarge
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                                count: _model
                                                                    .countControllerValue ??= 5,
                                                                updateCount: (count) =>
                                                                    safeSetState(() =>
                                                                        _model.countControllerValue =
                                                                            count),
                                                                stepSize: 1,
                                                                minimum: 0,
                                                                maximum: 10,
                                                                contentPadding:
                                                                    EdgeInsetsDirectional
                                                                        .fromSTEB(
                                                                            12.0,
                                                                            0.0,
                                                                            12.0,
                                                                            0.0),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    Container(
                                                      decoration:
                                                          BoxDecoration(),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.max,
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        children: [
                                                          Container(
                                                            width: 100.0,
                                                            decoration:
                                                                BoxDecoration(),
                                                            child: Column(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              children: [
                                                                Text(
                                                                  'Commence à ',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .raleway(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                                InkWell(
                                                                  splashColor:
                                                                      Colors
                                                                          .transparent,
                                                                  focusColor: Colors
                                                                      .transparent,
                                                                  hoverColor: Colors
                                                                      .transparent,
                                                                  highlightColor:
                                                                      Colors
                                                                          .transparent,
                                                                  onTap:
                                                                      () async {
                                                                    // Roue d'iOS ; l'heure de début reste avant l'heure de fin.
                                                                    final start = _model
                                                                            .datePicked1 ??
                                                                        functions
                                                                            .currentat8AM()!;
                                                                    final end = _model
                                                                            .datePicked2 ??
                                                                        functions
                                                                            .currentat9PM()!;
                                                                    final picked =
                                                                        await showIosTimePicker(
                                                                      context,
                                                                      title:
                                                                          'Commence à',
                                                                      initial:
                                                                          start,
                                                                      maximum: _sameDay(
                                                                              start,
                                                                              end)
                                                                          .subtract(
                                                                              const Duration(minutes: 1)),
                                                                    );
                                                                    if (picked !=
                                                                        null) {
                                                                      safeSetState(() =>
                                                                          _model.datePicked1 =
                                                                              picked);
                                                                    }
                                                                  },
                                                                  child:
                                                                      Container(
                                                                    width:
                                                                        150.0,
                                                                    height:
                                                                        30.0,
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      color: FlutterFlowTheme.of(
                                                                              context)
                                                                          .action,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              24.0),
                                                                    ),
                                                                    child:
                                                                        Align(
                                                                      alignment:
                                                                          AlignmentDirectional(
                                                                              0.0,
                                                                              0.0),
                                                                      child:
                                                                          Text(
                                                                        valueOrDefault<
                                                                            String>(
                                                                          dateTimeFormat(
                                                                            "Hm",
                                                                            _model.datePicked1,
                                                                            locale:
                                                                                FFLocalizations.of(context).languageCode,
                                                                          ),
                                                                          '8:00',
                                                                        ),
                                                                        style: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .override(
                                                                              font: GoogleFonts.raleway(
                                                                                fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                              ),
                                                                              color: FlutterFlowTheme.of(context).secondaryBackground,
                                                                              fontSize: 16.0,
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                              fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                            ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ].divide(SizedBox(
                                                                  height:
                                                                      12.0)),
                                                            ),
                                                          ),
                                                          Container(
                                                            width: 100.0,
                                                            decoration:
                                                                BoxDecoration(),
                                                            child: Column(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              children: [
                                                                Align(
                                                                  alignment:
                                                                      AlignmentDirectional(
                                                                          0.0,
                                                                          -1.0),
                                                                  child: Text(
                                                                    'Se termine à',
                                                                    style: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .override(
                                                                          font:
                                                                              GoogleFonts.raleway(
                                                                            fontWeight:
                                                                                FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                          ),
                                                                          letterSpacing:
                                                                              0.0,
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                  ),
                                                                ),
                                                                InkWell(
                                                                  splashColor:
                                                                      Colors
                                                                          .transparent,
                                                                  focusColor: Colors
                                                                      .transparent,
                                                                  hoverColor: Colors
                                                                      .transparent,
                                                                  highlightColor:
                                                                      Colors
                                                                          .transparent,
                                                                  onTap:
                                                                      () async {
                                                                    final start = _model
                                                                            .datePicked1 ??
                                                                        functions
                                                                            .currentat8AM()!;
                                                                    final end = _model
                                                                            .datePicked2 ??
                                                                        functions
                                                                            .currentat9PM()!;
                                                                    final picked =
                                                                        await showIosTimePicker(
                                                                      context,
                                                                      title:
                                                                          'Se termine à',
                                                                      initial:
                                                                          end,
                                                                      minimum: _sameDay(
                                                                              end,
                                                                              start)
                                                                          .add(const Duration(
                                                                              minutes: 1)),
                                                                    );
                                                                    if (picked !=
                                                                        null) {
                                                                      safeSetState(() =>
                                                                          _model.datePicked2 =
                                                                              picked);
                                                                    }
                                                                  },
                                                                  child:
                                                                      Container(
                                                                    width:
                                                                        150.0,
                                                                    height:
                                                                        30.0,
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      color: FlutterFlowTheme.of(
                                                                              context)
                                                                          .action,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              24.0),
                                                                    ),
                                                                    child:
                                                                        Align(
                                                                      alignment:
                                                                          AlignmentDirectional(
                                                                              0.0,
                                                                              0.0),
                                                                      child:
                                                                          Text(
                                                                        valueOrDefault<
                                                                            String>(
                                                                          dateTimeFormat(
                                                                            "Hm",
                                                                            _model.datePicked2,
                                                                            locale:
                                                                                FFLocalizations.of(context).languageCode,
                                                                          ),
                                                                          '21:00',
                                                                        ),
                                                                        style: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .override(
                                                                              font: GoogleFonts.raleway(
                                                                                fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                              ),
                                                                              color: FlutterFlowTheme.of(context).secondaryBackground,
                                                                              fontSize: 16.0,
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                              fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                            ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ].divide(SizedBox(
                                                                  height:
                                                                      12.0)),
                                                            ),
                                                          ),
                                                        ].divide(SizedBox(
                                                            width: 50.0)),
                                                      ),
                                                    ),
                                                  ].divide(
                                                      SizedBox(height: 30.0)),
                                                ),
                                              ),
                                            ].divide(SizedBox(height: 30.0)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.notificationPermission
                              Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                    30.0, 0.0, 30.0, 0.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                            width: 100.0,
                                            height: 100.0,
                                            decoration: BoxDecoration(
                                              image: DecorationImage(
                                                fit: BoxFit.cover,
                                                image: Image.asset(
                                                  'assets/images/Untitled_design_(58).png',
                                                ).image,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            'Autorise nous à te rappeler l\'essentiel',
                                            textAlign: TextAlign.center,
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.raleway(
                                                    fontWeight: FontWeight.w800,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondary,
                                                  fontSize: 20.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w800,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryBackground,
                                              borderRadius:
                                                  BorderRadius.circular(12.0),
                                            ),
                                            child: Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      16.0, 8.0, 16.0, 8.0),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  Container(
                                                    width: 50.0,
                                                    height: 50.0,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      image: DecorationImage(
                                                        fit: BoxFit.cover,
                                                        image: Image.asset(
                                                          'assets/images/Untitled_design_(68).png',
                                                        ).image,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8.0),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: FlutterFlowTheme
                                                                .of(context)
                                                            .secondaryBackground,
                                                      ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Container(
                                                            decoration:
                                                                BoxDecoration(
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .secondaryBackground,
                                                            ),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                Text(
                                                                  'Phil\'O',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .raleway(
                                                                          fontWeight:
                                                                              FontWeight.bold,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight:
                                                                            FontWeight.bold,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                                Text(
                                                                  'maintenant',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .raleway(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        color: Color(
                                                                            0xFFAE9F99),
                                                                        fontSize:
                                                                            10.0,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          Align(
                                                            alignment:
                                                                AlignmentDirectional(
                                                                    -1.0, 0.0),
                                                            child: Container(
                                                              decoration:
                                                                  BoxDecoration(),
                                                              child: Text(
                                                                'je choisis de vivre en mode détente.',
                                                                style: FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .override(
                                                                      font: GoogleFonts
                                                                          .raleway(
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                      letterSpacing:
                                                                          0.0,
                                                                      fontWeight: FlutterFlowTheme.of(
                                                                              context)
                                                                          .bodyMedium
                                                                          .fontWeight,
                                                                      fontStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .bodyMedium
                                                                          .fontStyle,
                                                                    ),
                                                              ),
                                                            ),
                                                          ),
                                                        ].divide(SizedBox(
                                                            height: 8.0)),
                                                      ),
                                                    ),
                                                  ),
                                                ].divide(SizedBox(width: 16.0)),
                                              ),
                                            ),
                                          ).animateOnPageLoad(animationsMap[
                                              'containerOnPageLoadAnimation6']!),
                                          Container(
                                            decoration: BoxDecoration(
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryBackground,
                                              borderRadius:
                                                  BorderRadius.circular(12.0),
                                            ),
                                            child: Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      16.0, 8.0, 16.0, 8.0),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  Container(
                                                    width: 50.0,
                                                    height: 50.0,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      image: DecorationImage(
                                                        fit: BoxFit.cover,
                                                        image: Image.asset(
                                                          'assets/images/Untitled_design_(63).png',
                                                        ).image,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8.0),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: FlutterFlowTheme
                                                                .of(context)
                                                            .secondaryBackground,
                                                      ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Container(
                                                            decoration:
                                                                BoxDecoration(
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .secondaryBackground,
                                                            ),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                Text(
                                                                  'Phil\'O',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .raleway(
                                                                          fontWeight:
                                                                              FontWeight.bold,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight:
                                                                            FontWeight.bold,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                                Text(
                                                                  'maintenant',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .raleway(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        color: Color(
                                                                            0xFFAE9F99),
                                                                        fontSize:
                                                                            10.0,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          Align(
                                                            alignment:
                                                                AlignmentDirectional(
                                                                    -1.0, 0.0),
                                                            child: Container(
                                                              decoration:
                                                                  BoxDecoration(),
                                                              child: Text(
                                                                accord(
                                                                    'Je mérite d\'être heureux·se.'),
                                                                style: FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .override(
                                                                      font: GoogleFonts
                                                                          .raleway(
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                      letterSpacing:
                                                                          0.0,
                                                                      fontWeight: FlutterFlowTheme.of(
                                                                              context)
                                                                          .bodyMedium
                                                                          .fontWeight,
                                                                      fontStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .bodyMedium
                                                                          .fontStyle,
                                                                    ),
                                                              ),
                                                            ),
                                                          ),
                                                        ].divide(SizedBox(
                                                            height: 8.0)),
                                                      ),
                                                    ),
                                                  ),
                                                ].divide(SizedBox(width: 16.0)),
                                              ),
                                            ),
                                          ).animateOnPageLoad(animationsMap[
                                              'containerOnPageLoadAnimation7']!),
                                        ].divide(SizedBox(height: 13.0)),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 42.0)),
                                ),
                              ),
                              // OnboardingStep.streakDay1
                              const OnboardingStreakDay1(),
                              // OnboardingStep.goals
                              Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                    30.0, 0.0, 30.0, 0.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          if (!(_model.textFieldFocusNode
                                                  ?.hasFocus ??
                                              false))
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Quels sont tes objectifs aujourd\'hui ? ',
                                            ),
                                          Text(
                                            'Nous t\'enverrons des affirmations personnalisés en fonction de tes objectifs',
                                            textAlign: TextAlign.center,
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.raleway(
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondary,
                                                  fontSize: 16.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ].divide(SizedBox(height: 8.0)),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: MediaQuery.sizeOf(context)
                                                      .width *
                                                  0.8,
                                              child: TextFormField(
                                                controller:
                                                    _model.textController2,
                                                focusNode:
                                                    _model.textFieldFocusNode,
                                                onChanged: (_) =>
                                                    EasyDebounce.debounce(
                                                  '_model.textController2',
                                                  Duration(milliseconds: 1000),
                                                  () => safeSetState(() {}),
                                                ),
                                                autofocus: false,
                                                enabled: true,
                                                obscureText: false,
                                                decoration: InputDecoration(
                                                  isDense: true,
                                                  labelStyle: FlutterFlowTheme
                                                          .of(context)
                                                      .labelMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontStyle,
                                                      ),
                                                  hintText: 'Je souhaite ...',
                                                  hintStyle: FlutterFlowTheme
                                                          .of(context)
                                                      .labelMedium
                                                      .override(
                                                        font: GoogleFonts.inter(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontStyle,
                                                      ),
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .secondary,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18.0),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .secondary,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18.0),
                                                  ),
                                                  errorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .error,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18.0),
                                                  ),
                                                  focusedErrorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .error,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18.0),
                                                  ),
                                                  filled: true,
                                                  fillColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .primary,
                                                ),
                                                style: FlutterFlowTheme.of(
                                                        context)
                                                    .bodyMedium
                                                    .override(
                                                      font: GoogleFonts.poppins(
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .secondary,
                                                      letterSpacing: 0.0,
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                maxLines: 5,
                                                maxLength: 250,
                                                cursorColor:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                enableInteractiveSelection:
                                                    true,
                                                validator: _model
                                                    .textController2Validator
                                                    .asValidator(context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 36.0)),
                                ),
                              ),
                              // OnboardingStep.determination
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            30.0, 0.0, 30.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            PhilQuestionHeader(
                                              padding: EdgeInsets.zero,
                                              text:
                                                  'Ta détermination pour atteindre ces objectifs avec Phil\'O ?',
                                            ),
                                            Text(
                                              'Note ta détermination /10',
                                              textAlign: TextAlign.center,
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodyMedium
                                                  .override(
                                                    font: GoogleFonts.raleway(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                    fontSize: 18.0,
                                                    letterSpacing: 0.0,
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ].divide(SizedBox(height: 16.0)),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 24.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Stack(
                                                children: [
                                                  if ((formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '1') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '2') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '3') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '4') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '0'))
                                                    Container(
                                                      width: 100.0,
                                                      height: 100.0,
                                                      decoration: BoxDecoration(
                                                        image: DecorationImage(
                                                          fit: BoxFit.cover,
                                                          image: Image.asset(
                                                            'assets/images/Untitled_design_(83).png',
                                                          ).image,
                                                        ),
                                                      ),
                                                    ),
                                                  if ((formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '5') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '6') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '7'))
                                                    Container(
                                                      width: 100.0,
                                                      height: 100.0,
                                                      decoration: BoxDecoration(
                                                        image: DecorationImage(
                                                          fit: BoxFit.cover,
                                                          image: Image.asset(
                                                            'assets/images/Untitled_design_(84).png',
                                                          ).image,
                                                        ),
                                                      ),
                                                    ),
                                                  if ((formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '8') ||
                                                      (formatNumber(
                                                            _model.sliderValue,
                                                            formatType:
                                                                FormatType
                                                                    .custom,
                                                            format: '0',
                                                            locale: '',
                                                          ) ==
                                                          '9'))
                                                    Container(
                                                      width: 100.0,
                                                      height: 100.0,
                                                      decoration: BoxDecoration(
                                                        image: DecorationImage(
                                                          fit: BoxFit.cover,
                                                          image: Image.asset(
                                                            'assets/images/Untitled_design_(86).png',
                                                          ).image,
                                                        ),
                                                      ),
                                                    ),
                                                  if (formatNumber(
                                                        _model.sliderValue,
                                                        formatType:
                                                            FormatType.custom,
                                                        format: '0',
                                                        locale: '',
                                                      ) ==
                                                      '10')
                                                    Container(
                                                      width: 100.0,
                                                      height: 100.0,
                                                      decoration: BoxDecoration(
                                                        image: DecorationImage(
                                                          fit: BoxFit.cover,
                                                          image: Image.asset(
                                                            'assets/images/Untitled_design_(89).png',
                                                          ).image,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              Text(
                                                valueOrDefault<String>(
                                                  '${valueOrDefault<String>(
                                                    formatNumber(
                                                      _model.sliderValue,
                                                      formatType:
                                                          FormatType.custom,
                                                      format: '',
                                                      locale: '',
                                                    ),
                                                    '5',
                                                  )} /10',
                                                  '1',
                                                ),
                                                style:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .override(
                                                          fontFamily:
                                                              'Motter Corpus',
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .secondary,
                                                          fontSize: 40.0,
                                                          letterSpacing: 0.0,
                                                        ),
                                              ),
                                              Container(
                                                width: 250.0,
                                                child: Slider.adaptive(
                                                  activeColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .action,
                                                  inactiveColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .alternate,
                                                  min: 0.0,
                                                  max: 10.0,
                                                  value: _model.sliderValue ??=
                                                      1.0,
                                                  divisions: 10,
                                                  onChanged: (newValue) {
                                                    safeSetState(() =>
                                                        _model.sliderValue =
                                                            newValue);
                                                  },
                                                ),
                                              ),
                                            ].divide(SizedBox(height: 36.0)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.study
                              StudyStatWidget(),
                              // OnboardingStep.plan
                              PlanPreparationWidget(
                                progress: _model.planevol ?? 0.0,
                                prenom: _model.prenom ?? '',
                                objective: _planObjective(),
                                dailyCount: _model.countControllerValue ?? 5,
                                startHour: _model.datePicked1?.hour ?? 8,
                                endHour: _model.datePicked2?.hour ?? 21,
                              ),
                              // OnboardingStep.encouragement
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Allez ${_model.prenom},',
                                        style: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .override(
                                              font: GoogleFonts.raleway(
                                                fontWeight: FontWeight.w800,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondary,
                                              fontSize: 20.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.w800,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                      ),
                                      Text(
                                        ' on passe à l\'action !',
                                        style: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .override(
                                              font: GoogleFonts.raleway(
                                                fontWeight: FontWeight.w800,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondary,
                                              fontSize: 20.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.w800,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    decoration: BoxDecoration(),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Container(
                                          width: 100.0,
                                          height: 100.0,
                                          decoration: BoxDecoration(
                                            image: DecorationImage(
                                              fit: BoxFit.cover,
                                              image: Image.asset(
                                                'assets/images/Untitled_design_(93).png',
                                              ).image,
                                            ),
                                          ),
                                        ),
                                        Material(
                                          color: Colors.transparent,
                                          elevation: 2.0,
                                          child: Container(
                                            width: MediaQuery.sizeOf(context)
                                                    .width *
                                                0.8,
                                            decoration: BoxDecoration(
                                              color: Color(0xFFFFEDAD),
                                            ),
                                            child: Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      12.0, 24.0, 12.0, 54.0),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    'Plan pour ${_model.prenom}',
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .poppins(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .secondary,
                                                          fontSize: 18.0,
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 12.0,
                                                                0.0, 0.0),
                                                    child: Container(
                                                      decoration:
                                                          BoxDecoration(),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.max,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          for (final item in [
                                                            'Liker 10 affirmations dans ton feed',
                                                            'Créer ta première manifestation',
                                                            'Installer le widget sur ton $widgetScreenName',
                                                            '2 séances d\'affirmations personnalisées pour réussir tes objectifs',
                                                            'Des changements réels et durables',
                                                          ])
                                                            _planItem(item),
                                                        ].divide(SizedBox(
                                                            height: 24.0)),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ].divide(SizedBox(height: 25.0)),
                              ),
                              // OnboardingStep.dailyAffirmations
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Text(
                                            'Tu recevras des affirmations',
                                            textAlign: TextAlign.center,
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondary,
                                                  fontSize: 20.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                  lineHeight: 2.0,
                                                ),
                                          ),
                                          Text(
                                            'personnalisées',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .tertiary,
                                                  fontSize: 20.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                          Text(
                                            'sur ton écran tous les jours',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondary,
                                                  fontSize: 20.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: FlutterFlowTheme.of(context)
                                              .primary,
                                        ),
                                        // Même image sur iPhone et Android.
                                        child: Image.asset(
                                          'assets/images/widget_lockscreen_preview.png',
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 16.0)),
                                ),
                              ),
                              // OnboardingStep.commitment
                              Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                    16.0, 0.0, 16.0, 0.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          AutoSizeText(
                                            valueOrDefault<String>(
                                              '${_model.prenom}, faisons un engagement',
                                              'prenom',
                                            ),
                                            maxLines: 1,
                                            minFontSize: 15.0,
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.bold,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondary,
                                                  fontSize: 22.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.bold,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                          Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 16.0, 0.0, 0.0),
                                            child: Container(
                                              decoration: BoxDecoration(),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'À partir d\'aujourd\'hui, je m\'engage à :',
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .poppins(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .secondary,
                                                          fontSize: 16.0,
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 12.0,
                                                                0.0, 0.0),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.max,
                                                      children: [
                                                        Icon(
                                                          Icons.check_circle,
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .tertiary,
                                                          size: 20.0,
                                                        ),
                                                        Text(
                                                          'Prendre soin activement de mon bien-être',
                                                          style: FlutterFlowTheme
                                                                  .of(context)
                                                              .bodyMedium
                                                              .override(
                                                                font: GoogleFonts
                                                                    .poppins(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                                color: FlutterFlowTheme.of(
                                                                        context)
                                                                    .secondary,
                                                                fontSize: 13.0,
                                                                letterSpacing:
                                                                    0.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                                fontStyle: FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                              ),
                                                        ),
                                                      ].divide(
                                                          SizedBox(width: 6.0)),
                                                    ),
                                                  ),
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      Icon(
                                                        Icons.check_circle,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .tertiary,
                                                        size: 20.0,
                                                      ),
                                                      Text(
                                                        'Reprendre le contrôle sur mes émotions négatives',
                                                        style:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .override(
                                                                  font: GoogleFonts
                                                                      .poppins(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  fontSize:
                                                                      13.0,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                      ),
                                                    ].divide(
                                                        SizedBox(width: 6.0)),
                                                  ),
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      Icon(
                                                        Icons.check_circle,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .tertiary,
                                                        size: 20.0,
                                                      ),
                                                      Text(
                                                        accord(
                                                            'Me sentir moins inquiet·e'),
                                                        style:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .override(
                                                                  font: GoogleFonts
                                                                      .poppins(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  fontSize:
                                                                      13.0,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                      ),
                                                    ].divide(
                                                        SizedBox(width: 6.0)),
                                                  ),
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    children: [
                                                      Icon(
                                                        Icons.check_circle,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .tertiary,
                                                        size: 20.0,
                                                      ),
                                                      Text(
                                                        'Devenir la meilleure version de moi-même',
                                                        style:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .override(
                                                                  font: GoogleFonts
                                                                      .poppins(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  fontSize:
                                                                      13.0,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                      ),
                                                    ].divide(
                                                        SizedBox(width: 6.0)),
                                                  ),
                                                ].divide(
                                                    SizedBox(height: 20.0)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Text(
                                            'Et je fais confiance à Phil\'O pour me guider et m\'aider à tenir mes objectifs',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w500,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondary,
                                                  fontSize: 14.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.w500,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                          Stack(
                                            children: [
                                              ClipRect(
                                                child: Signature(
                                                  controller: _model
                                                          .signatureController ??=
                                                      SignatureController(
                                                    penStrokeWidth: 3.0,
                                                    penColor:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .secondary,
                                                    exportBackgroundColor:
                                                        Color(0xFFE45B1D),
                                                  ),
                                                  backgroundColor:
                                                      Color(0xFFFCE6DB),
                                                  height: 140.0,
                                                ),
                                              ),
                                              Padding(
                                                padding: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        8.0, 8.0, 0.0, 0.0),
                                                child: Text(
                                                  'Signe ton prénom avec ton doigt',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        color:
                                                            Color(0xB2853917),
                                                        fontSize: 12.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '* Ta signature ne sera pas enregistrée',
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.poppins(
                                                    fontWeight:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontWeight,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: Color(0xFFA9938C),
                                                  fontSize: 12.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontWeight,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ].divide(SizedBox(height: 12.0)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // OnboardingStep.socialProof
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        24.0, 0.0, 24.0, 0.0),
                                    child: Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            16.0, 0.0, 16.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          children: [
                                            Material(
                                              color: Colors.transparent,
                                              elevation: 2.0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(24.0),
                                              ),
                                              child: Container(
                                                width: 100.0,
                                                height: 100.0,
                                                decoration: BoxDecoration(
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .primary,
                                                  image: DecorationImage(
                                                    fit: BoxFit.cover,
                                                    // Icône de l'app.
                                                    image: Image.asset(
                                                      'assets/images/app_launcher_icon.png',
                                                    ).image,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          24.0),
                                                ),
                                              ),
                                            ),
                                            Container(
                                              decoration: BoxDecoration(),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.max,
                                                children: [
                                                  Text(
                                                    '+ 87% des utilisateurs',
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .poppins(
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .tertiary,
                                                          fontSize: 24.0,
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                  Text(
                                                    'disent avoir repris confiance en eux grâce à Phil\'O',
                                                    textAlign: TextAlign.center,
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .bodyMedium
                                                        .override(
                                                          font: GoogleFonts
                                                              .poppins(
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .secondary,
                                                          fontSize: 18.0,
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ].divide(SizedBox(height: 24.0)),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    decoration: BoxDecoration(),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        RatingBar.builder(
                                          onRatingUpdate: (newValue) =>
                                              safeSetState(() => _model
                                                  .ratingBarValue2 = newValue),
                                          itemBuilder: (context, index) => Icon(
                                            Icons.star_rounded,
                                            color: FlutterFlowTheme.of(context)
                                                .secondary,
                                          ),
                                          direction: Axis.horizontal,
                                          initialRating:
                                              _model.ratingBarValue2 ??= 5.0,
                                          unratedColor:
                                              FlutterFlowTheme.of(context)
                                                  .accent1,
                                          itemCount: 5,
                                          itemSize: 30.0,
                                          glowColor:
                                              FlutterFlowTheme.of(context)
                                                  .secondary,
                                        ),
                                        Text(
                                          'Notée 4,8/5',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.poppins(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .secondary,
                                                fontSize: 16.0,
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ].divide(SizedBox(height: 6.0)),
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        30.0, 0.0, 30.0, 0.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(12.0),
                                      ),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            12.0, 12.0, 12.0, 12.0),
                                        child: Stack(
                                          alignment:
                                              AlignmentDirectional(0.0, 0.0),
                                          children: [
                                            Text(
                                              '\"Cette app a changé mon quotidien !\"\nAdèle',
                                              textAlign: TextAlign.center,
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                            ).animateOnPageLoad(animationsMap[
                                                'textOnPageLoadAnimation22']!),
                                            Text(
                                              '\"Les affirmations que je reçois m\'aide à surmonter les journées difficiles\"\nThomas',
                                              textAlign: TextAlign.center,
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FontWeight.normal,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.normal,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                            ).animateOnPageLoad(animationsMap[
                                                'textOnPageLoadAnimation23']!),
                                            Text(
                                              '\"J\'ai gagné en sérennité  tous les jours !\"\nEmma',
                                              textAlign: TextAlign.center,
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                            ).animateOnPageLoad(animationsMap[
                                                'textOnPageLoadAnimation24']!),
                                            Text(
                                              '\"Un changement durable de ma pensée\"\nLucie',
                                              textAlign: TextAlign.center,
                                              style:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                            ).animateOnPageLoad(animationsMap[
                                                'textOnPageLoadAnimation25']!),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // OnboardingStep.offer (iPhone seulement)
                              // Phil' et son cadeau, posés sur une arche blanche.
                              Stack(
                                children: [
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                      height: 230.0,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.elliptical(400.0, 200.0),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const PhilSpeechScene(
                                    text:
                                        'Nous t\'offrons *7 jours d\'essai* gratuit seulement '
                                        'pour toi !',
                                    mascot:
                                        'assets/images/Untitled_design_(82).png',
                                    mascotSize: 230.0,
                                  ),
                                ],
                              ),
                              // OnboardingStep.trialReminder (iPhone seulement)
                              // Même forme que l'écran de l'essai gratuit.
                              Stack(
                                children: [
                                  Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Container(
                                      height: 230.0,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.elliptical(400.0, 200.0),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const PhilSpeechScene(
                                    text:
                                        'On te prévient *2 jours* avant la fin de ton essai',
                                    mascot:
                                        'assets/images/Untitled_design_(81).png',
                                    mascotSize: 230.0,
                                  ),
                                ],
                              ),
                              // OnboardingStep.paywall
                              // Affiché par-dessus tout l'onboarding, en
                              // fondu (voir _buildPaywallOverlay).
                              const SizedBox.shrink(),
                              // OnboardingStep.afterPurchase
                              // Même forme que « C'est très clair ».
                              PhilSpeechScene(
                                text:
                                    '*${_model.prenom ?? ''}*, c\'est parti !',
                              ),
                              // OnboardingStep.limitedAccess
                              Container(
                                decoration: BoxDecoration(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 0.0, 16.0, 0.0),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.max,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                InkWell(
                                                  splashColor:
                                                      Colors.transparent,
                                                  focusColor:
                                                      Colors.transparent,
                                                  hoverColor:
                                                      Colors.transparent,
                                                  highlightColor:
                                                      Colors.transparent,
                                                  onTap: () async {
                                                    var confirmDialogResponse =
                                                        await showPhilConfirmDialog(
                                                                context,
                                                                title: accord(
                                                                    'Es-tu sûr·e ?'),
                                                                message:
                                                                    'Tes préférences seront ignorées si tu continues en accès limité gratuit.',
                                                                cancelLabel:
                                                                    'Retour',
                                                                confirmLabel:
                                                                    'Oui') ??
                                                            false;
                                                    if (confirmDialogResponse) {
                                                      _model.etape =
                                                          _model.etape! + 1;
                                                      _model.isclick = false;
                                                      safeSetState(() {});
                                                      await _model
                                                          .paywallyController
                                                          ?.nextPage(
                                                        duration: Duration(
                                                            milliseconds: 300),
                                                        curve: Curves.ease,
                                                      );
                                                      unawaited(
                                                        () async {
                                                          await currentUserReference!
                                                              .update(
                                                                  createUsersRecordData(
                                                            onboardstep:
                                                                OnboardingStep
                                                                    .dailyAffirmations
                                                                    .index,
                                                          ));
                                                        }(),
                                                      );
                                                      await Future.delayed(
                                                        Duration(
                                                          milliseconds: 3000,
                                                        ),
                                                      );
                                                      _model.isclick = true;
                                                      safeSetState(() {});
                                                      logFirebaseEvent(
                                                        'onboarding_step',
                                                        parameters: {
                                                          'step': '25',
                                                          'step_name':
                                                              'paywall',
                                                        },
                                                      );
                                                    }
                                                  },
                                                  child: Icon(
                                                    Icons.close,
                                                    color: Color(0xFF9F9287),
                                                    size: 23.0,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            width: 100.0,
                                            height: 100.0,
                                            decoration: BoxDecoration(
                                              image: DecorationImage(
                                                fit: BoxFit.cover,
                                                image: Image.asset(
                                                  'assets/images/Untitled_design_(86).png',
                                                ).image,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            decoration: BoxDecoration(),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Text(
                                                  '7 jours d\'essai gratuit',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .tertiary,
                                                        fontSize: 20.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                                Text(
                                                  'puis 49,99€/an',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 25.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ].divide(SizedBox(height: 20.0)),
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            16.0, 0.0, 0.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Icon(
                                                  Icons.check_circle,
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .tertiary,
                                                  size: 24.0,
                                                ),
                                                Text(
                                                  'Personnalisation plus puissante grâce à l\'IA',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 13.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ].divide(SizedBox(width: 6.0)),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Icon(
                                                  Icons.check_circle,
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .tertiary,
                                                  size: 24.0,
                                                ),
                                                Text(
                                                  'Plus d\'affirmations qui vous touchent',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 13.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ].divide(SizedBox(width: 6.0)),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Icon(
                                                  Icons.check_circle,
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .tertiary,
                                                  size: 24.0,
                                                ),
                                                Text(
                                                  'Des catégories pour chaque situation',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 13.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ].divide(SizedBox(width: 6.0)),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Icon(
                                                  Icons.check_circle,
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .tertiary,
                                                  size: 24.0,
                                                ),
                                                Text(
                                                  'Tous les thèmes débloqués',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font:
                                                            GoogleFonts.poppins(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        fontSize: 13.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ].divide(SizedBox(width: 6.0)),
                                            ),
                                          ].divide(SizedBox(height: 18.0)),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    16.0, 0.0, 16.0, 0.0),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryBackground,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        100.0),
                                              ),
                                              child: Container(
                                                height: 60.0,
                                                decoration: BoxDecoration(
                                                  color: Color(0xFFFFFDFD),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          32.0),
                                                ),
                                                child: Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(16.0, 16.0,
                                                          16.0, 16.0),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.max,
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .center,
                                                    children: [
                                                      Container(
                                                        decoration:
                                                            BoxDecoration(),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.max,
                                                          children: [
                                                            Icon(
                                                              Icons
                                                                  .notifications_none,
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .primaryText,
                                                              size: 24.0,
                                                            ),
                                                            Text(
                                                              'Rappel avant la fin de l\'essai',
                                                              style: FlutterFlowTheme
                                                                      .of(context)
                                                                  .bodyMedium
                                                                  .override(
                                                                    font: GoogleFonts
                                                                        .poppins(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w500,
                                                                      fontStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .bodyMedium
                                                                          .fontStyle,
                                                                    ),
                                                                    color: FlutterFlowTheme.of(
                                                                            context)
                                                                        .primaryText,
                                                                    fontSize:
                                                                        13.0,
                                                                    letterSpacing:
                                                                        0.0,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .fontStyle,
                                                                  ),
                                                            ),
                                                          ].divide(SizedBox(
                                                              width: 8.0)),
                                                        ),
                                                      ),
                                                      Container(
                                                        width: 50.0,
                                                        height: 28.0,
                                                        decoration:
                                                            BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      14.0),
                                                        ),
                                                        child: Switch.adaptive(
                                                          value: _model
                                                              .switchValue2!,
                                                          onChanged:
                                                              (newValue) async {
                                                            safeSetState(() =>
                                                                _model.switchValue2 =
                                                                    newValue);
                                                          },
                                                          activeColor:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .primaryBackground,
                                                          activeTrackColor:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .success,
                                                          inactiveTrackColor:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .alternate,
                                                          inactiveThumbColor:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .secondaryBackground,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.max,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.check,
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                size: 24.0,
                                              ),
                                              Text(
                                                'Aucun paiement maintenant. Annule quand tu veux ',
                                                style: FlutterFlowTheme.of(
                                                        context)
                                                    .bodyMedium
                                                    .override(
                                                      font: GoogleFonts.poppins(
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                      fontSize: 13.0,
                                                      letterSpacing: 0.0,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            decoration: BoxDecoration(),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.max,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    InkWell(
                                                      splashColor:
                                                          Colors.transparent,
                                                      focusColor:
                                                          Colors.transparent,
                                                      hoverColor:
                                                          Colors.transparent,
                                                      highlightColor:
                                                          Colors.transparent,
                                                      onTap: () async {
                                                        if (isiOS) {
                                                          await launchURL(
                                                              'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/a4zk250wyub8/_Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_Apple_(CGU)_(1).pdf');
                                                        } else {
                                                          await launchURL(
                                                              'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/rw4o9r6l6ooy/Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_App_(CGU)_(1).pdf');
                                                        }
                                                      },
                                                      child: Text(
                                                        'CGU',
                                                        style:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelSmall
                                                                .override(
                                                                  font:
                                                                      GoogleFonts
                                                                          .inter(
                                                                    fontWeight: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelSmall
                                                                        .fontWeight,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelSmall
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelSmall
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelSmall
                                                                      .fontStyle,
                                                                ),
                                                      ),
                                                    ),
                                                    Text(
                                                      'Restaurer',
                                                      style:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelSmall
                                                              .override(
                                                                font:
                                                                    GoogleFonts
                                                                        .inter(
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelSmall
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelSmall
                                                                      .fontStyle,
                                                                ),
                                                                color: FlutterFlowTheme.of(
                                                                        context)
                                                                    .secondary,
                                                                letterSpacing:
                                                                    0.0,
                                                                fontWeight: FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelSmall
                                                                    .fontWeight,
                                                                fontStyle: FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelSmall
                                                                    .fontStyle,
                                                              ),
                                                    ),
                                                    InkWell(
                                                      splashColor:
                                                          Colors.transparent,
                                                      focusColor:
                                                          Colors.transparent,
                                                      hoverColor:
                                                          Colors.transparent,
                                                      highlightColor:
                                                          Colors.transparent,
                                                      onTap: () async {
                                                        if (isiOS) {
                                                          await launchURL(
                                                              'https://sites.google.com/view/philo-privacy-policy-french-en/home');
                                                        } else {
                                                          await launchURL(
                                                              'https://sites.google.com/view/philo-privacypolicy-french-eng/home');
                                                        }
                                                      },
                                                      child: Text(
                                                        'Privacy',
                                                        style:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelSmall
                                                                .override(
                                                                  font:
                                                                      GoogleFonts
                                                                          .inter(
                                                                    fontWeight: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelSmall
                                                                        .fontWeight,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .labelSmall
                                                                        .fontStyle,
                                                                  ),
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .secondary,
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelSmall
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelSmall
                                                                      .fontStyle,
                                                                ),
                                                      ),
                                                    ),
                                                  ].divide(
                                                      SizedBox(width: 16.0)),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ].divide(SizedBox(height: 20.0)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: _kBreathingFade,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          // Pendant la respiration, prolonge le bas du fond de
                          // la séance.
                          color: _showsBreathing
                              ? kBreathingNightBottom
                              : _showsWorries
                                  ? kWorriesGrass
                                  : FlutterFlowTheme.of(context).primary,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            if (_model.etape != OnboardingStep.breathing.index)
                              AnimatedOpacity(
                                // Accueil : « Continuer » apparaît quand Phil' a fini de parler.
                                opacity: _hidesContinue ? 0.0 : 1.0,
                                duration: const Duration(milliseconds: 300),
                                child: IgnorePointer(
                                  ignoring: _hidesContinue,
                                  child: Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        0.0, 24.0, 0.0, 50.0),
                                    child: InkWell(
                                      splashColor: Colors.transparent,
                                      focusColor: Colors.transparent,
                                      hoverColor: Colors.transparent,
                                      highlightColor: Colors.transparent,
                                      onTap: () async {
                                        if (_model.isNavigating) {
                                          return;
                                        }
                                        _model.isNavigating = true;
                                        try {
                                          if (_model.isclick!) {
                                            // Léger : la réponse a déjà vibré.
                                            PhilHaptics.lightImpact();
                                            if (_model.etape ==
                                                OnboardingStep.welcome.index) {
                                              // On réutilise le compte existant si
                                              // l'utilisateur revient dans
                                              // l'onboarding, au lieu d'en créer un
                                              // nouveau à chaque fois.
                                              if (!loggedIn) {
                                                GoRouter.of(context)
                                                    .prepareAuthEvent();
                                                final user = await authManager
                                                    .signInAnonymously(context);
                                                if (user == null) {
                                                  return;
                                                }
                                              }
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .welcome.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '1',
                                                  'step_name': 'welcome',
                                                },
                                              );
                                              logFirebaseEvent('firstep');
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .discoverySource.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .discoverySource.index,
                                                    widgetMode: 'general',
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '1',
                                                  'step_name': 'media',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.gender.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 2;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  final genre =
                                                      _genderFromAnswer(
                                                          _model.q3);
                                                  await currentUserReference!
                                                      .update({
                                                    ...createUsersRecordData(
                                                      onboardstep:
                                                          OnboardingStep
                                                              .gender.index,
                                                    ),
                                                    // Accords des textes de l'app.
                                                    if (genre != null)
                                                      'genre': genre,
                                                  });
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '3',
                                                  'step_name': 'genre',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.age.index) {
                                              unawaited(
                                                  UserStats.onboardingAnswer(
                                                      'age',
                                                      _ageAnswer(_model.q4)));
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 3;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .age.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .firstName.index) {
                                              await actions.hideKeyboard();
                                              _model.etape = _model.etape! + 1;
                                              _model.prenom =
                                                  _capitalizeFirstName(_model
                                                      .textFieldprenomTextController
                                                      .text);
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 4;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  // Le prénom est enregistré pour
                                                  // pouvoir l'afficher si
                                                  // l'utilisateur revient sur le
                                                  // paywall plus tard.
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .firstName.index,
                                                    displayName: _model.prenom,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '2',
                                                  'step_name': 'prenom',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .relationship.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 3;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .relationship.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.job.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 3;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .job.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.religion.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 3;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .religion.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.zodiac.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              _model.isclick = false;
                                              _model.etapereach = 3;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .zodiac.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.greeting.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .greeting.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '5',
                                                  'step_name': 'bienvenu',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.stuck.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .stuck.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '6',
                                                  'step_name': 'avancer',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .stuckFeeling.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .stuckFeeling.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .dailyFeeling.index) {
                                              _model.etape = _model.etape! + 1;
                                              // Page suivante sans question.
                                              _model.isclick = true;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .dailyFeeling.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '9',
                                                  'step_name': 'sentir',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .comparison.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .comparison.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '9b',
                                                  'step_name': 'avec_sans',
                                                },
                                              );
                                            } else if (_model.etape == OnboardingStep.worries.index &&
                                                !_worriesAnswered) {
                                              // Premier appui : Phil' répond
                                              // sur le même écran ; « Continuer »
                                              // revient quand il a fini.
                                              _model.isclick = false;
                                              safeSetState(() =>
                                                  _worriesAnswered = true);
                                              logFirebaseEvent(
                                                'onboarding_worries',
                                                parameters: {
                                                  'worries':
                                                      _model.worries.join(', '),
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.worries.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .worries.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '8b',
                                                  'step_name': 'worries',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.priority.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .priority.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .understood.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .understood.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.howToUse.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              _prepareBreathing();
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .howToUse.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '12',
                                                  'step_name': 'consigne',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .breathing.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .breathing.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .afterBreathing.index) {
                                              unawaited(
                                                  UserStats.onboardingAnswer(
                                                      'afterBreathing',
                                                      _afterBreathingAnswer(
                                                          _model.q14)));
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              // Juste après l'exercice, la
                                              // personne vient de vivre un bon
                                              // moment : c'est là qu'on demande
                                              // une note : fenêtre de l'App Store
                                              // sur iPhone (3 fois par an au
                                              // plus), du Play Store sur Android.
                                              unawaited(
                                                  actions.showInAppReview());
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .afterBreathing.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '14',
                                                  'step_name': 'senstu',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .triedToChange.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .triedToChange.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.methods.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .methods.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .methodsOutcome.index) {
                                              _model.etape = _model.etape! + 1;
                                              // Page suivante sans question.
                                              _model.isclick = true;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .methodsOutcome.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .progressChart.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .progressChart.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '13b',
                                                  'step_name': 'graphique',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.topics.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .topics.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.theme.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );

                                              await currentUserReference!
                                                  .update(createUsersRecordData(
                                                createdTime:
                                                    getCurrentTimestamp,
                                                accountfinished: true,
                                                currentheme:
                                                    _model.themeselected,
                                                darkmode: _model.darkmodel,
                                              ));
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .theme.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '20',
                                                  'step_name': 'theme',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .notificationSettings
                                                    .index) {
                                              // Les heures affichées par défaut
                                              // (8:00 et 21:00) doivent aussi être
                                              // enregistrées : sans elles, aucune
                                              // notification n'est programmée.
                                              await saveNotificationSettings(
                                                NotificationSettings.defaults
                                                    .copyWith(
                                                  dailyCount: _model
                                                      .countControllerValue,
                                                  start: minutesOfDay(
                                                      _model.datePicked1),
                                                  end: minutesOfDay(
                                                      _model.datePicked2),
                                                ),
                                              );
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .notificationSettings
                                                        .index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '21',
                                                  'step_name': 'notifs',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .notificationPermission
                                                    .index) {
                                              await requestPermission(
                                                  notificationsPermission);
                                              if (await getPermissionStatus(
                                                  notificationsPermission)) {
                                                await currentUserReference!
                                                    .update(
                                                        createUsersRecordData(
                                                  notificationsEnabled: true,
                                                ));
                                              } else {
                                                await currentUserReference!
                                                    .update(
                                                        createUsersRecordData(
                                                  notificationsEnabled: false,
                                                ));
                                              }

                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .notificationPermission
                                                        .index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '22',
                                                  'step_name': 'autorise',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .streakDay1.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = true;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );

                                              await currentUserReference!
                                                  .update(createUsersRecordData(
                                                currentstreak: 1,
                                              ));
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .streakDay1.index,
                                                  ));
                                                }(),
                                              );
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '23',
                                                  'step_name': 'streaky',
                                                },
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.goals.index) {
                                              if (_model.textController2.text !=
                                                  'Je souhaite ') {
                                                await actions.hideKeyboard();
                                                _model.etape =
                                                    _model.etape! + 1;
                                                _model.isclick = false;
                                                safeSetState(() {});
                                                await _model.paywallyController
                                                    ?.nextPage(
                                                  duration: Duration(
                                                      milliseconds: 300),
                                                  curve: Curves.ease,
                                                );
                                                unawaited(
                                                  () async {
                                                    await currentUserReference!
                                                        .update(
                                                            createUsersRecordData(
                                                      onboardstep:
                                                          OnboardingStep
                                                              .goals.index,
                                                      objectifss: _model
                                                          .textController2.text,
                                                    ));
                                                  }(),
                                                );
                                              }
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .determination.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .determination.index,
                                                    determin:
                                                        _model.sliderValue,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.study.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = false;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .study.index,
                                                  ));
                                                }(),
                                              );
                                              await _runPlanPreparation();
                                            } else if (_model.etape ==
                                                OnboardingStep.plan.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .encouragement.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .encouragement.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .encouragement.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .dailyAffirmations.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .dailyAffirmations
                                                        .index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .commitment.index) {
                                              _model.etape = _model.etape! + 1;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .commitment.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .socialProof.index) {
                                              // iPhone : les deux écrans de
                                              // l'essai gratuit, puis le
                                              // paywall.
                                              if (isiOS) {
                                                _model.etape =
                                                    _model.etape! + 1;
                                                _model.isclick = true;
                                                safeSetState(() {});
                                                await _model.paywallyController
                                                    ?.nextPage(
                                                  duration: Duration(
                                                      milliseconds: 300),
                                                  curve: Curves.ease,
                                                );
                                              } else {
                                                await _enterPaywall();
                                              }
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .socialProof.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.offer.index) {
                                              _model.etape = _model.etape! + 1;
                                              _model.isclick = true;
                                              safeSetState(() {});
                                              await _model.paywallyController
                                                  ?.nextPage(
                                                duration:
                                                    Duration(milliseconds: 300),
                                                curve: Curves.ease,
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .trialReminder.index) {
                                              await _enterPaywall();
                                              unawaited(
                                                () async {
                                                  await currentUserReference!
                                                      .update(
                                                          createUsersRecordData(
                                                    onboardstep: OnboardingStep
                                                        .trialReminder.index,
                                                  ));
                                                }(),
                                              );
                                            } else if (_model.etape ==
                                                OnboardingStep.paywall.index) {
                                              await _openPlans();
                                            } else if (_model.etape ==
                                                OnboardingStep
                                                    .afterPurchase.index) {
                                              // Hard paywall : on n'entre dans
                                              // l'app qu'après avoir démarré l'essai
                                              // ou acheté l'abonnement.
                                              if (!_hasPremiumAccess()) {
                                                _model.etape = kPaywallStep;
                                                _model.isclick = true;
                                                safeSetState(() {});
                                                _model.paywallyController
                                                    ?.jumpToPage(kPaywallStep);
                                                return;
                                              }
                                              // Une seule fois par compte (pas
                                              // quand l'onboarding est rejoué).
                                              if (!_replaying) {
                                                unawaited(
                                                  () async {
                                                    await actions
                                                        .trackOnboardingCompleted();
                                                  }(),
                                                );
                                              }
                                              logFirebaseEvent(
                                                'onboarding_step',
                                                parameters: {
                                                  'step': '26',
                                                  'step_name': 'last',
                                                },
                                              );

                                              await currentUserReference!
                                                  .update(createUsersRecordData(
                                                comptefini: true,
                                                onboardstep: OnboardingStep
                                                    .afterPurchase.index,
                                              ));
                                              await _clearProgress();
                                              unawaited(UserStats
                                                  .onboardingCompleted());

                                              SwipePageWidget
                                                      .onboardingJustFinished =
                                                  true;
                                              context.pushNamedAuth(
                                                SwipePageWidget.routeName,
                                                context.mounted,
                                                extra: <String, dynamic>{
                                                  '__transition_info__':
                                                      TransitionInfo(
                                                    hasTransition: true,
                                                    transitionType:
                                                        PageTransitionType.fade,
                                                    duration: Duration(
                                                        milliseconds: 0),
                                                  ),
                                                },
                                              );
                                            }
                                          }
                                        } finally {
                                          _model.isNavigating = false;
                                        }

                                        safeSetState(() {});
                                      },
                                      child: Container(
                                        width: OnboardingAnswerBox.widthOf(
                                            context),
                                        height: kPhilButtonHeight,
                                        decoration: BoxDecoration(
                                          color: () {
                                            if ((_model.etape ==
                                                    OnboardingStep
                                                        .goals.index) &&
                                                (_model.textController2.text ==
                                                    'Je souhaite ')) {
                                              return FlutterFlowTheme.of(
                                                      context)
                                                  .actionDisabled;
                                            } else if ((_model.etape !=
                                                    OnboardingStep
                                                        .paywall.index) &&
                                                _model.isclick!) {
                                              return FlutterFlowTheme.of(
                                                      context)
                                                  .action;
                                            } else if ((_model.etape ==
                                                    OnboardingStep
                                                        .paywall.index) &&
                                                _model.isclick!) {
                                              return FlutterFlowTheme.of(
                                                      context)
                                                  .action;
                                            } else {
                                              return FlutterFlowTheme.of(
                                                      context)
                                                  .actionDisabled;
                                            }
                                          }(),
                                          borderRadius: BorderRadius.circular(
                                              kPhilButtonRadius),
                                        ),
                                        child: Align(
                                          alignment:
                                              AlignmentDirectional(0.0, 0.0),
                                          child: Text(
                                            () {
                                              if (_model.etape ==
                                                  OnboardingStep
                                                      .paywall.index) {
                                                return 'Démarrer l\'essai gratuit';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .notificationPermission
                                                      .index) {
                                                return 'Autoriser les notifications';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .streakDay1.index) {
                                                return 'Continuer à être génial';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .welcome.index) {
                                                return 'Continuer';
                                              } else if (_model.etape ==
                                                  OnboardingStep.goals.index) {
                                                return 'Enregistrer mes objectifs';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .encouragement.index) {
                                                return 'Je passe à l\'action';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .dailyAffirmations
                                                      .index) {
                                                return 'Compris !';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .commitment.index) {
                                                return 'Je m\'engage';
                                              } else if (_model.etape ==
                                                  OnboardingStep
                                                      .socialProof.index) {
                                                return 'Moi aussi, je le veux ! ';
                                              } else {
                                                return 'Continuer';
                                              }
                                            }(),
                                            style: FlutterFlowTheme.of(context)
                                                .bodyMedium
                                                .override(
                                                  font: GoogleFonts.raleway(
                                                    fontWeight: FontWeight.bold,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .bodyMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .primary,
                                                  fontSize: 20.0,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.bold,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ).animateOnPageLoad(animationsMap[
                                        'containerOnPageLoadAnimation9']!),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned.fill(child: _buildPaywallOverlay()),
                if (kTesterTools)
                  Positioned(
                    bottom: 6.0,
                    left: 0.0,
                    right: 0.0,
                    child: Center(child: _buildDebugStepNavigator()),
                  ),
                // Hors du PageView pour que les feux d'artifice puissent
                // dépasser au-dessus de la carte sans être coupés.
                if (_model.etape == OnboardingStep.breathing.index &&
                    _model.showBreathingCelebration)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 63.0,
                    left: 0.0,
                    right: 0.0,
                    child: AnimatedOpacity(
                      opacity: _leavingBreathing ? 0.0 : 1.0,
                      duration: _kBreathingFade,
                      child: BreathingCelebrationWidget(
                        prenom: _model.prenom ?? '',
                      ),
                    ),
                  ),
                if (_model.etape == kBreathingStep && _model.canclickas!)
                  Align(
                    alignment: AlignmentDirectional(0.0, 1.0),
                    child: Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(0.0, 20.0, 0.0, 50.0),
                      child: InkWell(
                        splashColor: Colors.transparent,
                        focusColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        onTap: () async {
                          if (_model.canclickas!) {
                            // Un seul passage : un double tap sautait sinon
                            // l'écran suivant.
                            _model.canclickas = false;
                            // D'abord le cercle et les textes s'effacent et
                            // le fond redevient rose, puis l'écran suivant
                            // arrive : sinon le cercle reste visible pendant
                            // le glissement.
                            safeSetState(() => _leavingBreathing = true);
                            await Future.delayed(_kBreathingFade);
                            _model.etape = _model.etape! + 1;
                            _model.isclick = false;
                            safeSetState(() {});
                            await _model.paywallyController?.nextPage(
                              duration: Duration(milliseconds: 300),
                              curve: Curves.ease,
                            );
                            safeSetState(() => _leavingBreathing = false);
                          }
                        },
                        child: Container(
                          width: OnboardingAnswerBox.widthOf(context),
                          height: kPhilButtonHeight,
                          decoration: BoxDecoration(
                            color: FlutterFlowTheme.of(context).action,
                            borderRadius:
                                BorderRadius.circular(kPhilButtonRadius),
                          ),
                          child: Align(
                            alignment: AlignmentDirectional(0.0, 0.0),
                            child: Text(
                              () {
                                if (_model.etape ==
                                    OnboardingStep.afterPurchase.index) {
                                  return 'Démarrer l\'essai gratuit';
                                } else if (_model.etape ==
                                    OnboardingStep
                                        .notificationPermission.index) {
                                  return 'Autoriser les notifications';
                                } else if (_model.etape ==
                                    OnboardingStep.streakDay1.index) {
                                  return 'Continuer à être génial';
                                } else if (_model.etape ==
                                    OnboardingStep.welcome.index) {
                                  return 'Continuer';
                                } else if (_model.etape ==
                                    OnboardingStep.goals.index) {
                                  return 'Enregistrer mes objectifs';
                                } else if (_model.etape ==
                                    OnboardingStep.commitment.index) {
                                  return 'Je m\'engage';
                                } else {
                                  return 'Continuer';
                                }
                              }(),
                              style: FlutterFlowTheme.of(context)
                                  .bodyMedium
                                  .override(
                                    font: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                                    color: Colors.white,
                                    fontSize: 20.0,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.w600,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                            ),
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                          .slideY(
                              begin: 0.4,
                              end: 0.0,
                              duration: 600.ms,
                              curve: Curves.easeOutCubic),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Geste secret des versions de test (`kTesterTools`) : un appui maintenu
/// 3 secondes déclenche [onUnlock]. Absent de la version publiée
/// (App Store, TestFlight), où l'enfant est affiché tel quel.
class _TesterUnlock extends StatelessWidget {
  const _TesterUnlock({required this.onUnlock, required this.child});

  final VoidCallback onUnlock;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      kTesterTools ? HoldToTrigger(onTrigger: onUnlock, child: child) : child;
}
