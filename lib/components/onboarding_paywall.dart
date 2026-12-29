import 'dart:async';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/grammatical_gender.dart';
import '/backend/user_stats.dart';
import '/components/capy/premium.dart';
import '/components/onboarding_worries.dart' show OnboardingHills;
import '/components/paywall_proof.dart';
import '/components/phil_style.dart';
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import '/flutter_flow/tester_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:purchases_flutter/purchases_flutter.dart'
    show PeriodUnit, StoreProduct;
import 'package:shared_preferences/shared_preferences.dart';

/// Ciel du haut de l'écran (celui du paysage de l'accueil).
const kPaywallSky = Color(0xFFC5EFFB);

/// Herbe du paysage ensoleillé de l'accueil (bas de
/// `accueil_soleil_collines.webp`) : fond de la page du paywall.
const kPaywallGrass = Color(0xFFA0C139);

const _sunnySky = 'assets/images/accueil_soleil_ciel.webp';
const _sunnyHills = 'assets/images/accueil_soleil_collines.webp';

/// Hauteur / largeur des images du paysage ensoleillé (941 × 1670).
const _sunnyRatio = 1670.0 / 941.0;

/// Paquets de l'offre courante de RevenueCat. L'hebdomadaire et l'offre
/// réduite ne s'affichent que s'ils existent dans l'offre.
const kAnnualPackage = '\$rc_annual';
const kWeeklyPackage = '\$rc_weekly';
const kPromoPackage = 'promo';

/// Suivi du paywall dans `users/{uid}.stats.paywall` (tableau de bord,
/// section « Comportement sur le paywall ») : `paywall.<event>`.
void _track(String event) => UserStats.increment('paywall.$event');

/// Nom court d'un paquet pour le suivi (`annual`, `weekly`, `promo`).
String paywallPlanKey(String package) => switch (package) {
      kAnnualPackage => 'annual',
      kWeeklyPackage => 'weekly',
      kPromoPackage => 'promo',
      _ => 'other',
    };

/// D'où l'offre réduite a été ouverte : carte de la page (`cardTop`,
/// `cardBottom`) ou pop-up « Dernière chance » (`lastChance`).
typedef PaywallOfferOpener = void Function(DateTime deadline, String source);

/// Durée de l'offre réduite, à partir du premier affichage du paywall. Elle
/// ne recommence jamais : passé ce délai, l'offre n'est plus proposée.
const _offerDuration = Duration(minutes: 5);
const _offerDeadlineKey = 'paywall_offer_deadline';

/// « Dernière chance » : 5 secondes après la fin du compte à rebours, une
/// pop-up propose une seule fois de revoir l'offre, pour une nouvelle durée
/// [_offerDuration].
const _lastChanceDelay = Duration(seconds: 5);
const _lastChanceKey = 'paywall_offer_last_chance';

/// Vert foncé posé sur les collines de l'écran des abonnements.
const _deepGrass = Color(0xFF5E8A1C);

/// Ombre des textes blancs sur l'herbe de l'écran des abonnements.
const _strongShadow = [
  Shadow(color: Color(0x80284000), blurRadius: 10.0, offset: Offset(0, 1.5)),
];

const _philWatering = 'assets/images/mascotte_arrosoir.png';
const _philThinking = 'assets/images/mascotte_pensif.png';
const _philNotes = 'assets/images/Untitled_design_(64).png';
const _philWaving = 'assets/images/Untitled_design_(61).png';
const _philRain = 'assets/images/Untitled_design_(95).png';
const _philHero = 'assets/images/Untitled_design_(89).png';
const _philGift = 'assets/images/mascotte_cadeau.png';

revenue_cat.Package? _package(String id) =>
    revenue_cat.paywallOffering?.getPackage(id);

/// Ce que le paywall affiche d'un abonnement : celui du store, ou un aperçu
/// ([_previewPlans]) tant qu'il n'existe pas encore.
class _Plan {
  const _Plan(this.price, this.currency, {this.trialDays});

  _Plan.fromStore(StoreProduct product)
      : price = product.price,
        currency = product.currencyCode,
        trialDays = _trialDays(product);

  final double price;
  final String currency;
  final int? trialDays;

  String get priceString => _money(price, currency);
}

/// Prix prévus, affichés avec les outils de test ([kTesterTools]) quand un
/// abonnement n'existe pas encore sur le store (ex. l'hebdomadaire sur
/// l'App Store) ; l'achat répond alors « Offre indisponible ».
const _previewPlans = {
  kAnnualPackage: _Plan(59.99, 'EUR'),
  kWeeklyPackage: _Plan(8.99, 'EUR'),
  kPromoPackage: _Plan(39.99, 'EUR', trialDays: 3),
};

_Plan? _plan(String id) {
  final product = _package(id)?.storeProduct;
  if (product != null) {
    return _Plan.fromStore(product);
  }
  return kTesterTools ? _previewPlans[id] : null;
}

/// Prix au format français, dans la devise du store (ex. « 0,96 € »).
String _money(double value, String currency) =>
    NumberFormat.simpleCurrency(locale: 'fr', name: currency).format(value);

/// Durée de l'essai gratuit du produit en jours, `null` s'il n'en a pas ou
/// si l'utilisateur l'a déjà utilisé. iPhone : offre d'introduction à 0 ;
/// Android : phase gratuite (seulement si Google Play la propose).
int? _trialDays(StoreProduct product) {
  int days(PeriodUnit unit, int count) => switch (unit) {
        PeriodUnit.day => count,
        PeriodUnit.week => count * 7,
        PeriodUnit.month => count * 30,
        PeriodUnit.year => count * 365,
        PeriodUnit.unknown => count,
      };
  final intro = product.introductoryPrice;
  // Essai déjà utilisé : pas d'essai, le prix plein s'affiche.
  if (!revenue_cat.trialAvailable(product)) {
    return null;
  }
  if (intro != null && intro.price == 0) {
    return days(intro.periodUnit, intro.periodNumberOfUnits);
  }
  final free = product.defaultOption?.freePhase?.billingPeriod;
  return free == null ? null : days(free.unit, free.value);
}

String _trialLabel(int days) =>
    days == 30 ? '1 mois' : '$days jour${days > 1 ? 's' : ''}';

/// Fin de l'offre réduite : fixée au premier appel, puis toujours la même.
/// Avec les outils de test, une offre expirée recommence, pour la revoir.
Future<DateTime> paywallOfferDeadline() async {
  final fallback = DateTime.now().add(_offerDuration);
  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = DateTime.tryParse(prefs.getString(_offerDeadlineKey) ?? '');
    if (stored != null && !(kTesterTools && stored.isBefore(DateTime.now()))) {
      return stored;
    }
    await prefs.setString(_offerDeadlineKey, fallback.toIso8601String());
    // Version de test : l'offre recommence, la dernière chance aussi.
    await prefs.remove(_lastChanceKey);
  } catch (_) {}
  return fallback;
}

/// La dernière chance n'a pas encore été proposée.
Future<bool> _lastChanceAvailable() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_lastChanceKey) ?? false);
  } catch (_) {
    return false;
  }
}

/// Dernière chance proposée : elle ne le sera plus. Acceptée ([accepted]),
/// l'offre repart pour [_offerDuration] (nouvelle fin enregistrée).
Future<DateTime?> _endLastChance({required bool accepted}) async {
  final deadline = accepted ? DateTime.now().add(_offerDuration) : null;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lastChanceKey, true);
    if (deadline != null) {
      await prefs.setString(_offerDeadlineKey, deadline.toIso8601String());
    }
  } catch (_) {}
  return deadline;
}

/// Paywall de l'onboarding ([OnboardingStep.paywall]) : une page à faire
/// défiler sur l'herbe du paysage ensoleillé (programme sur 4 semaines, « Sans / Avec Phil'O », questions,
/// offre réduite) et un bouton fixe en bas. Le bouton ouvre les abonnements
/// ([onStart]), « Profiter de l'offre » l'offre réduite ([onOffer]).
class OnboardingPaywall extends StatefulWidget {
  const OnboardingPaywall({
    super.key,
    required this.firstName,
    required this.worries,
    required this.unlockIcon,
    required this.onStart,
    required this.onOffer,
    this.onPurchase,
    this.links,
    this.onBought,
  });

  /// Écran du capybara : l'achat se fait sur la page même.
  final PaywallPurchase? onPurchase;
  final PaywallLinks? links;
  final VoidCallback? onBought;

  final String firstName;

  /// Soucis choisis à l'onboarding ([OnboardingStep.worries]).
  final List<String> worries;

  /// Coche « programme prêt » (enveloppée par l'écran pour le raccourci
  /// des versions de test).
  final Widget Function(Widget icon) unlockIcon;
  final VoidCallback onStart;
  final PaywallOfferOpener onOffer;

  @override
  State<OnboardingPaywall> createState() => _OnboardingPaywallState();
}

/// Images du haut de la page, chargées avant de l'afficher.
const _heroImages = [
  _sunnySky,
  _sunnyHills,
  _philWatering,
  'assets/images/arrosoir.png',
  'assets/images/pot_semaine_1.png',
  'assets/images/pot_semaine_2.png',
  'assets/images/pot_semaine_3.png',
  'assets/images/pot_semaine_4.png',
];

/// Charge les images du paywall et de ses écrans d'achat. L'onboarding
/// l'appelle une étape avant pour que l'arrivée sur le paywall soit fluide.
Future<void> precachePaywallImages(BuildContext context) => Future.wait([
      for (final image in [
        ..._heroImages,
        _philGift,
        'assets/images/paywall_ecran_accueil.jpg',
        'assets/images/paywall_ecran_affirmation.jpg',
        'assets/images/paywall_ecran_respiration.jpg',
        'assets/images/paywall_ecran_widget_nuages.jpg',
        'assets/images/paywall_ecran_widget_plage.jpg',
      ])
        precacheImage(AssetImage(image), context).catchError((_) {}),
    ]);

/// Le reste de la page apparaît après Phil' et le titre.
const _restDelay = Duration(milliseconds: 1100);

class _OnboardingPaywallState extends State<OnboardingPaywall> {
  DateTime? _deadline;

  /// Images du haut chargées : sans ça, le paysage et Phil' s'affichent
  /// par morceaux.
  bool _ready = false;
  bool _loading = false;

  Timer? _lastChanceTimer;
  Timer? _expiryTimer;

  /// Le bas de la page a été atteint (suivi une fois par affichage).
  bool _reachedEnd = false;

  @override
  void initState() {
    super.initState();
    paywallOfferDeadline().then((deadline) {
      if (mounted) {
        setState(() => _deadline = deadline);
        _scheduleLastChance();
      }
    });
    // Capybara : les abonnements sont déjà sur la page.
    if (_capy) {
      UserStats.increment('paywall.plansViews');
    }
  }

  bool get _capy => _capyPremium && widget.onPurchase != null;

  /// Écran du capybara : Phil' couronné et les abonnements, sans croix.
  /// L'offre réduite, son compte à rebours et la « Dernière chance »
  /// gardent leurs règles.
  Widget _buildCapy(BuildContext context) {
    final annual = _plan(kAnnualPackage);
    final promo = _plan(kPromoPackage);
    return CapyPaywall(
      onPurchase: widget.onPurchase!,
      links: widget.links!,
      fermable: false,
      surPlace: true,
      onAchete: widget.onBought,
      autourDePhil: widget.unlockIcon,
      enTete: _offerAvailable
          ? CapyOffreReduite(
              echeance: _deadline!,
              reduction:
                  annual != null && promo != null && annual.price > promo.price
                      ? '-${((1 - promo.price / annual.price) * 100).floor()}'
                          '\u00a0%'
                      : null,
              onTap: () {
                _track('offerCardTaps.top');
                widget.onOffer(_deadline!, 'cardTop');
              },
            )
          : null,
    );
  }

  @override
  void dispose() {
    _lastChanceTimer?.cancel();
    _expiryTimer?.cancel();
    super.dispose();
  }

  /// Pop-up « Dernière chance », 5 secondes après la fin d'une offre encore
  /// en cours (pas si elle avait déjà expiré à l'ouverture du paywall).
  void _scheduleLastChance() {
    final deadline = _deadline;
    if (deadline == null || !deadline.isAfter(DateTime.now())) {
      return;
    }
    _lastChanceTimer?.cancel();
    _lastChanceTimer = Timer(
      deadline.difference(DateTime.now()) + _lastChanceDelay,
      _showLastChance,
    );
    _expiryTimer?.cancel();
    _expiryTimer = Timer(
      deadline.difference(DateTime.now()),
      () => _track('offerExpired'),
    );
  }

  Future<void> _showLastChance() async {
    if (!mounted || _plan(kPromoPackage) == null) {
      return;
    }
    // Un écran d'achat est encore ouvert : on attend qu'il se ferme.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
      _lastChanceTimer = Timer(const Duration(seconds: 1), _showLastChance);
      return;
    }
    if (!await _lastChanceAvailable() || !mounted) {
      return;
    }
    UserStats.increment('paywall.lastChanceViews');
    PhilHaptics.mediumImpact();
    final trial = _plan(kPromoPackage)?.trialDays;
    final again = _capy
        ? await showCapyDerniereChance(
            context,
            texte: trial != null
                ? 'On te la laisse une dernière fois : '
                    '${_trialLabel(trial)} gratuits pour essayer Phil\'O.'
                : 'On te la laisse une dernière fois, rien que pour toi.',
          )
        : await showDialog<bool>(
            context: context,
            barrierColor: Colors.black.withValues(alpha: 0.55),
            builder: (_) => _LastChanceDialog(trial: trial),
          );
    // Qu'elle soit acceptée ou non, la dernière chance n'est proposée
    // qu'une fois.
    final deadline = await _endLastChance(accepted: again ?? false);
    if (!mounted) {
      return;
    }
    if (deadline != null) {
      UserStats.increment('paywall.lastChanceAccepted');
      setState(() => _deadline = deadline);
      // La nouvelle offre peut expirer à son tour (sans nouvelle pop-up).
      _expiryTimer?.cancel();
      _expiryTimer = Timer(
        deadline.difference(DateTime.now()),
        () => _track('offerExpired'),
      );
      widget.onOffer(deadline, 'lastChance');
    } else {
      _track('lastChanceDeclined');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) {
      return;
    }
    _loading = true;
    precachePaywallImages(context).whenComplete(() {
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }

  bool get _offerAvailable =>
      _deadline != null &&
      _deadline!.isAfter(DateTime.now()) &&
      _plan(kPromoPackage) != null;

  @override
  Widget build(BuildContext context) {
    if (_capy) return _buildCapy(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final annual = _plan(kAnnualPackage);
    Widget? offer(String position) => _offerAvailable
        ? _Section(
            child: _OfferCard(
              deadline: _deadline!,
              onTap: () {
                _track('offerCardTaps.$position');
                widget.onOffer(
                    _deadline!, 'card${position == 'top' ? 'Top' : 'Bottom'}');
              },
              onExpired: () => setState(() {}),
            ),
          )
        : null;
    final offerTop = offer('top');
    final offerBottom = offer('bottom');

    if (!_ready) {
      return const ColoredBox(color: kPaywallGrass);
    }

    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: kPaywallGrass)),
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) {
            if (!_reachedEnd && notification.metrics.extentAfter < 80.0) {
              _reachedEnd = true;
              _track('scrolledToEnd');
            }
            return false;
          },
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: 120.0 + bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Hero(firstName: widget.firstName),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (kPaywallRating != null || kPaywallUsers != null)
                      const _Laurels(),
                    _ProgramReady(
                      worries: widget.worries,
                      unlockIcon: widget.unlockIcon,
                    ),
                    const _Weeks(),
                    if (offerTop != null) offerTop,
                    const _TwoPaths(),
                    if (kPaywallTestimonials.isNotEmpty) const _Testimonials(),
                    _Faq(annual: annual),
                    const _FourWeeksQuestion(),
                    if (offerBottom != null) offerBottom,
                  ],
                )
                    .animate()
                    .fadeIn(delay: _restDelay, duration: 500.ms)
                    .moveY(begin: 24.0, end: 0.0, curve: Curves.easeOutCubic),
              ],
            ),
          ),
        ),
        // Bouton fixe, au-dessus d'un fondu du fond.
        Positioned(
          left: 0.0,
          right: 0.0,
          bottom: 0.0,
          child: Container(
            padding: EdgeInsets.fromLTRB(24.0, 28.0, 24.0, bottom + 16.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.35],
                colors: [kPaywallGrass.withValues(alpha: 0.0), kPaywallGrass],
              ),
            ),
            child: PhilButton(
              label: 'Commencer mon parcours',
              onTap: () {
                _track('startTaps');
                widget.onStart();
              },
            ),
          ).animate().fadeIn(delay: _restDelay, duration: 500.ms),
        ),
      ],
    );
  }
}

/// « Dernière chance » : Phil' et son cadeau, revoir l'offre ou non merci.
class _LastChanceDialog extends StatelessWidget {
  const _LastChanceDialog({required this.trial});

  final int? trial;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final trialDays = trial;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(_philGift, height: 120.0),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22.0, 20.0, 22.0, 10.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30.0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: theme.action,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Text(
                    'DERNIÈRE CHANCE',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 10.0),
                Text('Ton offre vient d\'expirer…',
                    textAlign: TextAlign.center,
                    style: _title(context, size: 21.0)),
                const SizedBox(height: 6.0),
                Text(
                  trialDays != null
                      ? 'On te la laisse une dernière fois : '
                          '${_trialLabel(trialDays)} gratuits pour essayer '
                          'Phil\'O.'
                      : 'On te la laisse une dernière fois, rien que pour '
                          'toi.',
                  textAlign: TextAlign.center,
                  style: _body(context, size: 14.0),
                ),
                const SizedBox(height: 18.0),
                PhilButton(
                  label: 'Revoir l\'offre',
                  icon: Icons.card_giftcard_rounded,
                  onTap: () => Navigator.of(context).pop(true),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'Non merci',
                    style: GoogleFonts.poppins(
                      color: theme.secondary.withValues(alpha: 0.55),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().scaleXY(
        begin: 0.85, end: 1.0, curve: Curves.easeOutBack, duration: 400.ms);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.child, this.top = 36.0});

  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20.0, top, 20.0, 0.0),
        child: child,
      );
}

TextStyle _title(BuildContext context, {double size = 26.0}) =>
    GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary,
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1.15,
    );

/// Titre posé sur l'herbe (hors des cartes).
TextStyle _grassTitle(BuildContext context, {double size = 26.0}) =>
    _title(context, size: size).copyWith(
      color: Colors.white,
      shadows: const [Shadow(color: Color(0x33476200), blurRadius: 8.0)],
    );

TextStyle _body(BuildContext context,
        {double size = 14.0, double alpha = 0.75}) =>
    GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary.withValues(alpha: alpha),
      fontSize: size,
      fontWeight: FontWeight.w500,
      height: 1.45,
    );

/// Paysage ensoleillé de l'accueil, Phil' qui s'arrose la tête sur la
/// colline, l'herbe qui continue en fond de page, puis le titre.
class _Hero extends StatelessWidget {
  const _Hero({required this.firstName});

  final String firstName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, constraints) {
          final width = constraints.maxWidth;
          // Crête de la colline de devant : 41 % de la hauteur de l'image.
          final crest = width * _sunnyRatio * 0.41;
          final philWidth = width * 0.46;
          final philHeight = philWidth * 695.0 / 720.0;
          return SizedBox(
            height: crest + width * 0.12,
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (final image in [_sunnySky, _sunnyHills])
                  Positioned(
                    top: 0.0,
                    left: 0.0,
                    width: width,
                    height: width * _sunnyRatio,
                    child: Image.asset(image, fit: BoxFit.fill),
                  ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  height: width * 0.25,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          kPaywallGrass.withValues(alpha: 0.0),
                          kPaywallGrass,
                        ],
                      ),
                    ),
                  ),
                ),
                // Le trait du sol de l'image (à 87 % de sa hauteur) posé
                // juste sous la crête de la colline de devant.
                Positioned(
                  top: crest + width * 0.04 - philHeight * 0.87,
                  left: (width - philWidth) / 2,
                  width: philWidth,
                  child: Image.asset(_philWatering)
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .moveY(
                          begin: 16.0,
                          end: 0.0,
                          curve: Curves.easeOutBack,
                          duration: 600.ms),
                ),
              ],
            ),
          );
        }),
        _Section(
          top: 0.0,
          child: Text(
            firstName.isEmpty
                ? 'Pendant 4 semaines, arrose ton esprit de belles pensées.'
                : 'Pendant 4 semaines, arrose ton esprit de belles pensées, '
                    '$firstName.',
            textAlign: TextAlign.center,
            style: _grassTitle(context, size: 23.0),
          )
              .animate()
              .fadeIn(delay: 500.ms, duration: 500.ms)
              .moveY(begin: 10.0, end: 0.0),
        ),
      ],
    );
  }
}

/// Vraie note de l'App Store et vrai nombre d'utilisateurs
/// (paywall_proof.dart).
class _Laurels extends StatelessWidget {
  const _Laurels();

  @override
  Widget build(BuildContext context) {
    Widget laurel(String value, String label) => Expanded(
          child: Column(
            children: [
              Text(value, style: _grassTitle(context, size: 30.0)),
              Text(label.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: _body(context, size: 11.0).copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w700)),
            ],
          ),
        );
    return _Section(
      top: 24.0,
      child: Row(
        children: [
          if (kPaywallRating != null)
            laurel(
                '${kPaywallRating!.toStringAsFixed(1).replaceAll('.', ',')} ★',
                kPaywallRatingCount != null
                    ? 'sur $kPaywallRatingCount avis'
                    : 'note App Store'),
          if (kPaywallUsers != null) laurel(kPaywallUsers!, 'utilisateurs'),
        ],
      ),
    );
  }
}

/// Coche, « Ton programme personnalisé est prêt », date de l'objectif dans
/// 4 semaines et soucis choisis à l'onboarding, puis les 4 pots.
class _ProgramReady extends StatelessWidget {
  const _ProgramReady({required this.worries, required this.unlockIcon});

  final List<String> worries;
  final Widget Function(Widget icon) unlockIcon;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final date = dateTimeFormat(
      'd MMMM y',
      DateTime.now().add(const Duration(days: 28)),
      locale: 'fr',
    );
    return _Section(
      top: 0.0,
      child: Column(
        children: [
          const _GrassDivider(),
          unlockIcon(Container(
            width: 48.0,
            height: 48.0,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                color: kPaywallGrass, size: 30.0),
          )),
          const SizedBox(height: 14.0),
          Text(
            'Ton programme personnalisé est prêt',
            textAlign: TextAlign.center,
            style: _grassTitle(context, size: 18.0),
          ),
          const SizedBox(height: 4.0),
          Text('Ton objectif, le',
              style: _body(context, size: 14.0)
                  .copyWith(color: Colors.white.withValues(alpha: 0.92))),
          const SizedBox(height: 10.0),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 22.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(100.0),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 12.0,
                    offset: Offset(0.0, 4.0)),
              ],
            ),
            child: Text(
              date,
              style: GoogleFonts.poppins(
                color: theme.action,
                fontSize: 20.0,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (worries.isNotEmpty) ...[
            const SizedBox(height: 16.0),
            Text('Pour t\'aider avec :',
                style: _body(context, size: 13.0)
                    .copyWith(color: Colors.white.withValues(alpha: 0.92))),
            const SizedBox(height: 8.0),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6.0,
              runSpacing: 6.0,
              children: [
                for (final worry in worries.take(4))
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 5.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text(
                      worry,
                      style: GoogleFonts.poppins(
                        color: theme.action,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 36.0),
          Text(
            'Comment tu te sentiras dans 4 semaines ?',
            textAlign: TextAlign.center,
            style: _grassTitle(context, size: 20.0),
          ),
          const SizedBox(height: 16.0),
          const _GrowthRow(),
        ],
      ),
    );
  }
}

/// Trait fin entre deux parties posées sur l'herbe.
class _GrassDivider extends StatelessWidget {
  const _GrassDivider();

  @override
  Widget build(BuildContext context) => Container(
        height: 1.0,
        margin: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 28.0),
        color: Colors.white.withValues(alpha: 0.45),
      );
}

/// Les 4 pots en colonnes égales, de la pousse à la plante en fleurs, avec
/// l'arrosoir au-dessus du premier, des flèches entre eux et l'étiquette de
/// chaque semaine dessous.
class _GrowthRow extends StatelessWidget {
  const _GrowthRow();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final column = constraints.maxWidth / 4;
      // Hauteur du plus grand pot (semaine 4, 255 × 360).
      final potHeight = column * 0.92 * 360.0 / 255.0;
      final firstPot = potHeight * _weeks.first.heightFactor;
      const canWidth = 64.0;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, week) in _weeks.indexed)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: potHeight,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Image.asset(week.image,
                              height: potHeight * week.heightFactor),
                        ),
                      )
                          .animate(delay: (150 * index).ms)
                          .fadeIn(duration: 400.ms)
                          .moveY(begin: 10.0, end: 0.0),
                      const SizedBox(height: 8.0),
                      Container(
                        width: column - 10.0,
                        height: 26.0,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(100.0),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Semaine ${index + 1}',
                            style: GoogleFonts.poppins(
                              color: FlutterFlowTheme.of(context).secondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          // Flèches entre les pots, à mi-hauteur des pots.
          for (var i = 1; i < _weeks.length; i++)
            Positioned(
              left: column * i - 8.0,
              top: potHeight - firstPot * 0.45,
              child: const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white, size: 16.0),
            ),
          // L'arrosoir verse au-dessus du premier pot.
          Positioned(
            left: column / 2 - canWidth * 0.95,
            top: potHeight - firstPot - canWidth * 0.62,
            width: canWidth,
            child: Image.asset('assets/images/arrosoir.png'),
          ),
        ],
      );
    });
  }
}

class _Week {
  const _Week(
      this.title, this.image, this.heightFactor, this.color, this.lines);

  final String title;
  final String image;

  /// Hauteur de l'image par rapport à celle de la semaine 4.
  final double heightFactor;
  final Color color;
  final List<String> lines;
}

const _weeks = [
  _Week('Tu crées ton rituel', 'assets/images/pot_semaine_1.png', 0.56,
      Color(0xFFFFF4E4), [
    'Quelques minutes par jour, rien que pour toi',
    'Tes premières affirmations',
  ]),
  _Week('Tu changes ta petite voix', 'assets/images/pot_semaine_2.png', 0.56,
      Color(0xFFE4F1FB), [
    'Tu repères tes pensées négatives',
    'Tu les remplaces par des mots doux',
  ]),
  _Week('Tu gères mieux le stress', 'assets/images/pot_semaine_3.png', 0.70,
      Color(0xFFF1F8E6), [
    'Tu respires avant de réagir',
    'Le positif devient un réflexe',
  ]),
  _Week('Tu as confiance en toi', 'assets/images/pot_semaine_4.png', 1.0,
      Color(0xFFFFE7EC), [
    'Tu te parles avec bienveillance',
    'Tu oses enfin',
  ]),
];

/// Les 4 semaines du programme, une carte pastel par semaine.
class _Weeks extends StatelessWidget {
  const _Weeks();

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    return _Section(
      top: 28.0,
      child: Column(
        children: [
          for (final (index, week) in _weeks.indexed) ...[
            if (index > 0) const SizedBox(height: 14.0),
            Container(
              padding: const EdgeInsets.fromLTRB(14.0, 18.0, 18.0, 18.0),
              decoration: BoxDecoration(
                color: week.color,
                borderRadius: BorderRadius.circular(28.0),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 96.0,
                    child: Column(
                      children: [
                        // Même échelle pour les 4 pots : la plante grandit.
                        SizedBox(
                          height: 84.0,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Image.asset(week.image,
                                height: 84.0 * week.heightFactor),
                          ),
                        ),
                        const SizedBox(height: 6.0),
                        Text(
                          'Semaine ${index + 1}',
                          style: GoogleFonts.poppins(
                            color: ink,
                            fontSize: 14.0,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(week.title, style: _title(context, size: 18.0)),
                        const SizedBox(height: 6.0),
                        for (final line in week.lines)
                          Padding(
                            padding: const EdgeInsets.only(top: 3.0),
                            child: Text(accord(line),
                                style: _body(context, size: 13.0, alpha: 0.8)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// « Offre spéciale » : vrai compte à rebours jusqu'à [deadline], et le
/// bouton de l'offre réduite.
class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.deadline,
    required this.onTap,
    required this.onExpired,
  });

  final DateTime deadline;
  final VoidCallback onTap;
  final VoidCallback onExpired;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 22.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30.0),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000),
              blurRadius: 18.0,
              offset: Offset(0.0, 6.0)),
        ],
      ),
      child: Column(
        children: [
          Text('Offre spéciale, elle expire dans',
              textAlign: TextAlign.center,
              style: _body(context, size: 15.0, alpha: 0.9)),
          const SizedBox(height: 14.0),
          PaywallCountdown(
            deadline: deadline,
            onExpired: onExpired,
            builder: (context, left) => _CountdownBoxes(left: left),
          ),
          const SizedBox(height: 18.0),
          PhilButton(
            label: 'Profiter de l\'offre',
            icon: Icons.card_giftcard_rounded,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

/// Temps restant en cases (heures seulement s'il en reste), séparées par
/// « : ».
class _CountdownBoxes extends StatelessWidget {
  const _CountdownBoxes({required this.left});

  final Duration left;
  static const size = 74.0;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final parts = [
      if (left.inHours > 0) (left.inHours, 'h'),
      (left.inMinutes % 60, 'min'),
      (left.inSeconds % 60, 's'),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, (value, unit)) in parts.indexed) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.2),
              child: Text(':',
                  style: GoogleFonts.poppins(
                    color: theme.action,
                    fontSize: size * 0.38,
                    fontWeight: FontWeight.w800,
                  )),
            ),
          _CountdownBox(value: value, unit: unit, size: size),
        ],
      ],
    );
  }
}

class _CountdownBox extends StatelessWidget {
  const _CountdownBox(
      {required this.value, required this.unit, this.size = 74.0});

  final int value;
  final String unit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.symmetric(horizontal: 6.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE7EC),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value.toString().padLeft(2, '0'),
            style: GoogleFonts.poppins(
              color: theme.action,
              fontSize: size * 0.38,
              fontWeight: FontWeight.w800,
              height: 1.0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(unit,
              style: GoogleFonts.poppins(
                color: theme.action.withValues(alpha: 0.7),
                fontSize: size * 0.15,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

/// Temps restant jusqu'à [deadline], mis à jour chaque seconde ;
/// [onExpired] une fois à zéro.
class PaywallCountdown extends StatefulWidget {
  const PaywallCountdown({
    super.key,
    required this.deadline,
    required this.builder,
    this.onExpired,
  });

  final DateTime deadline;
  final Widget Function(BuildContext context, Duration left) builder;
  final VoidCallback? onExpired;

  @override
  State<PaywallCountdown> createState() => _PaywallCountdownState();
}

class _PaywallCountdownState extends State<PaywallCountdown> {
  Timer? _timer;

  Duration get _left {
    final left = widget.deadline.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left == Duration.zero) {
        _timer?.cancel();
        widget.onExpired?.call();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _left);
}

/// « Deux chemins » : sans Phil'O (Phil' sous la pluie) ou avec (Phil' en
/// super-héros). Le sélecteur change la carte.
class _TwoPaths extends StatefulWidget {
  const _TwoPaths();

  @override
  State<_TwoPaths> createState() => _TwoPathsState();
}

class _TwoPathsState extends State<_TwoPaths> {
  bool _withPhil = false;

  static const _without = [
    'Tes pensées tournent en boucle',
    'Tu doutes de toi',
    'Le stress te suit jusqu\'au lit',
    'Tu passes toujours après les autres',
  ];
  static const _with = [
    'Tu démarres la journée du bon pied',
    'Tu prends confiance en toi',
    'Tu te calmes en 2 minutes',
    'Tu prends enfin du temps pour toi',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final ink = theme.secondary;
    Widget tab(String label, bool withPhil) {
      final selected = _withPhil == withPhil;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            PhilHaptics.selectionClick();
            if (_withPhil != withPhil) {
              _track('comparisonToggles');
            }
            setState(() => _withPhil = withPhil);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 44.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? (withPhil ? theme.action : ink)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Text(
              label,
              style: GoogleFonts.poppins(
                color: selected ? Colors.white : ink.withValues(alpha: 0.6),
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return _Section(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        padding: const EdgeInsets.fromLTRB(20.0, 24.0, 20.0, 24.0),
        decoration: BoxDecoration(
          color: _withPhil ? const Color(0xFFFFE7EC) : const Color(0xFFE7EAF0),
          borderRadius: BorderRadius.circular(30.0),
        ),
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Image.asset(_withPhil ? _philHero : _philRain,
                  key: ValueKey(_withPhil), height: 120.0),
            ),
            const SizedBox(height: 12.0),
            Text('Deux chemins. Lequel choisis-tu ?',
                textAlign: TextAlign.center,
                style: _title(context, size: 22.0)),
            const SizedBox(height: 4.0),
            Text('← Touche pour voir la différence →',
                style: _body(context, size: 12.5, alpha: 0.6)),
            const SizedBox(height: 14.0),
            Container(
              padding: const EdgeInsets.all(4.0),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(100.0),
              ),
              child: Row(
                children: [
                  tab('Sans Phil\'O', false),
                  tab('Avec Phil\'O', true),
                ],
              ),
            ),
            const SizedBox(height: 18.0),
            for (final line in _withPhil ? _with : _without)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  children: [
                    Container(
                      width: 34.0,
                      height: 34.0,
                      decoration: BoxDecoration(
                        color: _withPhil
                            ? theme.action
                            : ink.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _withPhil ? Icons.check_rounded : Icons.close_rounded,
                        color: _withPhil
                            ? Colors.white
                            : ink.withValues(alpha: 0.6),
                        size: 20.0,
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Text(line,
                          style: _body(context, size: 14.5, alpha: 0.9)),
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

/// Vrais avis (paywall_proof.dart).
class _Testimonials extends StatelessWidget {
  const _Testimonials();

  @override
  Widget build(BuildContext context) {
    return _Section(
      child: Column(
        children: [
          Image.asset(_philWaving, height: 110.0),
          const SizedBox(height: 10.0),
          Text('Ils et elles ont adopté Phil\'O',
              textAlign: TextAlign.center,
              style: _grassTitle(context, size: 22.0)),
          for (final review in kPaywallTestimonials) ...[
            const SizedBox(height: 12.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 18.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26.0),
              ),
              child: Column(
                children: [
                  Text(review.author, style: _title(context, size: 17.0)),
                  const SizedBox(height: 6.0),
                  Text('« ${review.text} »',
                      textAlign: TextAlign.center,
                      style: _body(context, size: 14.0)),
                  const SizedBox(height: 8.0),
                  Text('★' * review.stars,
                      style: const TextStyle(
                          color: Color(0xFFF7C843), fontSize: 22.0)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// « Tu te demandes peut-être… », avec le vrai prix par semaine de l'annuel.
class _Faq extends StatelessWidget {
  const _Faq({required this.annual});

  final _Plan? annual;

  @override
  Widget build(BuildContext context) {
    final plan = annual;
    final weekly = plan == null ? null : _money(plan.price / 52, plan.currency);
    final questions = [
      (
        'Ça vaut le coup ?',
        weekly == null
            ? 'Moins cher qu\'un café par semaine, pour te sentir mieux '
                'chaque jour.'
            : 'À l\'année, $weekly par semaine : moins qu\'un café. Pour te '
                'sentir mieux chaque jour.'
      ),
      (
        'Ça va marcher pour moi ?',
        'Les affirmations marchent par la répétition. Phil\'O t\'aide à '
            'tenir : missions, rappels, widget.'
      ),
      (
        'Et si je décroche ?',
        'Chaque petit pas compte. Phil\' t\'accompagne à ton rythme, sans '
            'pression.'
      ),
    ];
    return _Section(
      child: Column(
        children: [
          Image.asset(_philNotes, height: 110.0),
          const SizedBox(height: 10.0),
          Text('Tu te demandes peut-être…',
              textAlign: TextAlign.center,
              style: _grassTitle(context, size: 22.0)),
          for (final (question, answer) in questions) ...[
            const SizedBox(height: 12.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 18.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(question, style: _title(context, size: 16.0)),
                  const SizedBox(height: 6.0),
                  Text(answer, style: _body(context, size: 13.5)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FourWeeksQuestion extends StatelessWidget {
  const _FourWeeksQuestion();

  @override
  Widget build(BuildContext context) {
    return _Section(
      top: 44.0,
      child: Column(
        children: [
          Image.asset(_philThinking, height: 150.0),
          const SizedBox(height: 14.0),
          Text('Où seras-tu dans 4 semaines ?',
              textAlign: TextAlign.center, style: _grassTitle(context)),
          const SizedBox(height: 8.0),
          Text(
            accord('Toujours au même point, ou plus serein·e et fier·e de '
                'toi ? C\'est à toi de décider !'),
            textAlign: TextAlign.center,
            style: _body(context, size: 15.0)
                .copyWith(color: Colors.white.withValues(alpha: 0.92)),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Écrans d'achat

/// Achat d'un paquet ; `true` si l'abonnement est actif.
typedef PaywallPurchase = Future<bool> Function(String package);

/// Liens obligatoires sous un écran d'achat.
class PaywallLinks {
  const PaywallLinks({
    required this.onRestore,
    required this.onTerms,
    required this.onPrivacy,
  });

  final VoidCallback onRestore;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
}

/// Bas commun aux écrans d'achat : bouton, réassurance et liens.
class _PurchaseFooter extends StatelessWidget {
  const _PurchaseFooter({
    required this.label,
    required this.busy,
    required this.onBuy,
    required this.reassurance,
    required this.links,
    this.textColor,
    this.closeOnRestore = true,
  });

  final String label;
  final bool busy;
  final VoidCallback onBuy;
  final String reassurance;
  final PaywallLinks links;

  /// « Restaurer » ferme d'abord l'écran (sauf écran bloquant).
  final bool closeOnRestore;

  /// Couleur des textes (encre par défaut, blanc sur l'herbe).
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final ink = textColor ?? FlutterFlowTheme.of(context).secondary;
    final color = ink.withValues(alpha: textColor == null ? 0.6 : 1.0);
    Widget link(String text, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
            child: Text(text,
                style: GoogleFonts.poppins(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                )),
          ),
        );
    return Column(
      children: [
        PhilButton(
          label: busy ? 'Un instant…' : label,
          enabled: !busy,
          icon: busy ? null : Icons.arrow_forward_rounded,
          onTap: onBuy,
        ),
        const SizedBox(height: 10.0),
        Text(reassurance,
            textAlign: TextAlign.center,
            style: _body(context, size: 13.0).copyWith(
                color: ink.withValues(alpha: textColor == null ? 0.65 : 0.95))),
        const SizedBox(height: 6.0),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            link('CGU', () {
              _track('termsTaps');
              links.onTerms();
            }),
            link('Confidentialité', () {
              _track('privacyTaps');
              links.onPrivacy();
            }),
            link('Restaurer', () {
              if (closeOnRestore) {
                Navigator.of(context).pop(false);
              }
              links.onRestore();
            }),
          ],
        ),
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.event, this.color});

  /// Suivi du clic (ex. `plansClosed`).
  final String event;
  final Color? color;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          onPressed: () {
            _track(event);
            Navigator.of(context).pop(false);
          },
          icon: Icon(Icons.close_rounded,
              color: color ??
                  FlutterFlowTheme.of(context).secondary.withValues(alpha: 0.6),
              size: 28.0),
        ),
      );
}

/// Ouvre un écran d'achat par-dessus l'onboarding ; `true` après un achat.
Future<bool> showPaywallScreen(BuildContext context, Widget screen) async =>
    await Navigator.of(context).push<bool>(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 350),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, animation, __, child) => SlideTransition(
        position: Tween(begin: const Offset(0.0, 1.0), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic))
            .animate(animation),
        child: child,
      ),
    )) ??
    false;

/// Paysage ensoleillé en fond de l'écran des abonnements : un bandeau de ciel en
/// haut (le haut des collines, à 21 % de l'image, à [hills]), puis l'herbe,
/// foncée à partir de [hills] pour que les textes blancs
/// ressortent sur les collines claires.
List<Widget> _landscapeLayers({
  required double width,
  required double height,
  required double hills,
}) {
  final landTop = hills - width * _sunnyRatio * 0.21;
  final shade = hills;
  return [
    for (final image in [_sunnySky, _sunnyHills])
      Positioned(
        top: landTop,
        left: 0.0,
        width: width,
        height: width * _sunnyRatio,
        child: Image.asset(image, fit: BoxFit.fill),
      ),
    Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [
              0.0,
              (shade - 10.0) / height,
              (shade + 90.0) / height,
              1.0,
            ],
            colors: [
              _deepGrass.withValues(alpha: 0.0),
              _deepGrass.withValues(alpha: 0.0),
              _deepGrass.withValues(alpha: 0.6),
              _deepGrass.withValues(alpha: 0.75),
            ],
          ),
        ),
      ),
    ),
  ];
}

/// « Ton programme personnalisé est prêt » : abonnement annuel (avec son
/// essai gratuit) ou hebdomadaire, s'il existe dans l'offre.
class PaywallPlansScreen extends StatefulWidget {
  const PaywallPlansScreen({
    super.key,
    required this.onPurchase,
    required this.links,
  });

  final PaywallPurchase onPurchase;
  final PaywallLinks links;

  @override
  State<PaywallPlansScreen> createState() => _PaywallPlansScreenState();
}

class _PaywallPlansScreenState extends State<PaywallPlansScreen> {
  String _selected = kAnnualPackage;
  bool _busy = false;

  void _select(String package) {
    if (package != _selected) {
      _track('planSelected.${paywallPlanKey(package)}');
    }
    setState(() => _selected = package);
  }

  Future<void> _buy() async {
    PhilHaptics.mediumImpact();
    setState(() => _busy = true);
    final bought = await widget.onPurchase(_selected);
    if (!mounted) {
      return;
    }
    if (bought) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final annual = _plan(kAnnualPackage);
    final weekly = _plan(kWeeklyPackage);
    final trial = annual?.trialDays;

    // Économie de l'annuel par rapport à 52 semaines.
    int? saving;
    if (annual != null && weekly != null && weekly.price > 0) {
      final ratio = 1 - annual.price / (weekly.price * 52);
      if (ratio > 0.05) {
        saving = (ratio * 100).floor();
      }
    }

    final String summary;
    if (_selected == kWeeklyPackage && weekly != null) {
      summary = '${weekly.priceString} par semaine, sans engagement.';
    } else if (annual != null) {
      summary = trial != null
          ? '${_trialLabel(trial)} gratuits, puis ${annual.priceString} par an.'
          : '${annual.priceString} par an, soit '
              '${_money(annual.price / 52, annual.currency)} par semaine.';
    } else {
      summary = 'L\'offre n\'a pas pu être chargée. Vérifie ta connexion.';
    }
    final label = _selected == kAnnualPackage && trial != null
        ? 'Commencer mon essai gratuit'
        : 'Continuer';
    const white = Colors.white;

    return Scaffold(
      backgroundColor: kPaywallGrass,
      body: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        final top = MediaQuery.paddingOf(context).top;
        return Stack(
          children: [
            ..._landscapeLayers(
              width: width,
              height: constraints.maxHeight,
              hills: top + 56.0,
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    const SizedBox(height: 36.0),
                    Container(
                      width: 46.0,
                      height: 46.0,
                      decoration: const BoxDecoration(
                        color: white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Color(0x22335000),
                              blurRadius: 10.0,
                              offset: Offset(0.0, 3.0)),
                        ],
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: kPaywallGrass, size: 28.0),
                    ).animate().scaleXY(
                        begin: 0.6,
                        end: 1.0,
                        curve: Curves.easeOutBack,
                        duration: 450.ms),
                    const SizedBox(height: 8.0),
                    Text('Ton programme personnalisé est prêt',
                        textAlign: TextAlign.center,
                        style: _grassTitle(context, size: 21.0)
                            .copyWith(shadows: _strongShadow)),
                    const SizedBox(height: 2.0),
                    Text('Débloque tout Phil\'O Premium.',
                        style: GoogleFonts.poppins(
                          color: white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          shadows: _strongShadow,
                        )),
                    // L'éventail prend la place qui reste.
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) => Center(
                          child: _ScreenFan(
                              height: (box.maxHeight - 40.0).clamp(0.0, 260.0)),
                        ),
                      ),
                    ),
                    if (annual != null)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _PlanCard(
                                selected: _selected == kAnnualPackage,
                                badge: saving != null
                                    ? 'ÉCONOMISE $saving %'
                                    : trial != null
                                        ? 'ESSAI GRATUIT'
                                        : null,
                                name: 'Annuel',
                                weekPrice:
                                    _money(annual.price / 52, annual.currency),
                                billing: trial != null
                                    ? '${_trialLabel(trial)} gratuits, '
                                        'puis ${annual.priceString}/an'
                                    : '${annual.priceString} par an',
                                onTap: () => _select(kAnnualPackage),
                              ),
                            ),
                            if (weekly != null) ...[
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: _PlanCard(
                                  selected: _selected == kWeeklyPackage,
                                  name: 'Hebdomadaire',
                                  weekPrice: weekly.priceString,
                                  billing: '${weekly.priceString} par semaine',
                                  onTap: () => _select(kWeeklyPackage),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 10.0),
                    Text(summary,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: white,
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          shadows: _strongShadow,
                        )),
                    const SizedBox(height: 12.0),
                    _PurchaseFooter(
                      label: label,
                      busy: _busy,
                      onBuy: annual == null ? () {} : _buy,
                      reassurance: 'Paiement sécurisé, annulable à tout moment',
                      links: widget.links,
                      textColor: white,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: top + 4.0,
              right: 8.0,
              child: const _CloseButton(event: 'plansClosed', color: white),
            ),
          ],
        );
      }),
    );
  }
}

/// Captures de l'app en éventail : l'accueil au centre, une affirmation et
/// la respiration de chaque côté, des widgets d'écran verrouillé au bord.
class _ScreenFan extends StatelessWidget {
  const _ScreenFan({required this.height});

  /// Hauteur de la capture du centre.
  final double height;

  @override
  Widget build(BuildContext context) {
    Widget screen(String image, double angle, double dx, double scale) =>
        Transform.translate(
          offset: Offset(dx, (1.0 - scale) * 40.0),
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: height * scale * 450.0 / 908.0,
              height: height * scale,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18.0 * scale),
                border: Border.all(color: Colors.white, width: 3.5),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x33335000),
                      blurRadius: 18.0,
                      offset: Offset(0.0, 8.0)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15.0 * scale),
                child: Image.asset(image, fit: BoxFit.cover),
              ),
            ),
          ),
        );
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      return SizedBox(
        height: height + 30.0,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            screen('assets/images/paywall_ecran_widget_plage.jpg', -0.22,
                -w * 0.36, 0.72),
            screen('assets/images/paywall_ecran_widget_nuages.jpg', 0.22,
                w * 0.36, 0.72),
            screen('assets/images/paywall_ecran_affirmation.jpg', -0.11,
                -w * 0.2, 0.86),
            screen('assets/images/paywall_ecran_respiration.jpg', 0.11, w * 0.2,
                0.86),
            screen('assets/images/paywall_ecran_accueil.jpg', 0.0, 0.0, 1.0),
          ],
        ),
      );
    }).animate().fadeIn(duration: 450.ms).moveY(begin: 12.0, end: 0.0);
  }
}

/// Carte d'un abonnement sur l'herbe : le même ordre pour chacun (nom, prix
/// par semaine, facturation), la carte choisie bordée de blanc.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.selected,
    required this.name,
    required this.weekPrice,
    required this.billing,
    required this.onTap,
    this.badge,
  });

  final bool selected;
  final String name;
  final String weekPrice;
  final String billing;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return GestureDetector(
      onTap: () {
        PhilHaptics.selectionClick();
        onTap();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14.0, 18.0, 14.0, 12.0),
            decoration: BoxDecoration(
              color: white.withValues(alpha: selected ? 0.26 : 0.16),
              borderRadius: BorderRadius.circular(24.0),
              border: Border.all(
                color: selected ? white : white.withValues(alpha: 0.0),
                width: 3.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(name,
                    style: GoogleFonts.poppins(
                      color: white.withValues(alpha: 0.9),
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 2.0),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: weekPrice,
                        style: GoogleFonts.poppins(
                          fontSize: 22.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: ' /sem.',
                        style: GoogleFonts.poppins(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]),
                    style: const TextStyle(color: white),
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(billing,
                    style: GoogleFonts.poppins(
                      color: white.withValues(alpha: 0.85),
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                    )),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: -12.0,
              left: 12.0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: white,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text(badge!,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF7A9A1F),
                      fontSize: 11.0,
                      fontWeight: FontWeight.w800,
                    )),
              ),
            ),
        ],
      ),
    );
  }
}

/// Offre réduite (paquet [kPromoPackage]) : Phil' et son cadeau sur la
/// colline, ce que débloque Premium, le prix et le temps restant.
class PaywallOfferScreen extends StatefulWidget {
  const PaywallOfferScreen({
    super.key,
    required this.deadline,
    required this.onPurchase,
    required this.links,
  });

  final DateTime deadline;
  final PaywallPurchase onPurchase;
  final PaywallLinks links;

  @override
  State<PaywallOfferScreen> createState() => _PaywallOfferScreenState();
}

class _PaywallOfferScreenState extends State<PaywallOfferScreen> {
  bool _busy = false;

  Future<void> _buy() async {
    PhilHaptics.mediumImpact();
    setState(() => _busy = true);
    final bought = await widget.onPurchase(kPromoPackage);
    if (!mounted) {
      return;
    }
    if (bought) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final promo = _plan(kPromoPackage);
    final annual = _plan(kAnnualPackage);
    final trial = promo?.trialDays;
    final discounted =
        annual != null && promo != null && annual.price > promo.price;
    final reassurance = promo == null
        ? 'Annulable à tout moment'
        : trial != null
            ? '${_trialLabel(trial)} gratuits, puis ${promo.priceString}/an. '
                'Annulable à tout moment.'
            : '${promo.priceString}/an. Annulable à tout moment.';
    const items = [
      'Toutes les affirmations et catégories',
      'Missions, respiration et journal',
      'Widget et rappels personnalisés',
    ];
    const white = Colors.white;

    return Scaffold(
      backgroundColor: kPaywallSky,
      body: LayoutBuilder(builder: (context, constraints) {
        final top = MediaQuery.paddingOf(context).top;
        final width = constraints.maxWidth;
        return Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    // Phil' et son cadeau, à la taille qui reste, les mains
                    // posées sur la colline de devant : le paysage est calé
                    // sur lui et passe sous le reste de l'écran.
                    Expanded(
                      child: LayoutBuilder(builder: (context, box) {
                        final philHeight =
                            (box.maxHeight - 4.0).clamp(0.0, 135.0);
                        // Bas des mains : 77 % de la hauteur de l'image.
                        final crest = box.maxHeight - philHeight * 0.23;
                        // Crête de la colline de devant : 41 % du paysage.
                        final landHeight = width * _sunnyRatio;
                        final landTop = crest - landHeight * 0.41;
                        const below = 3000.0;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: -20.0,
                              width: width,
                              top: landTop + landHeight - 2.0,
                              height: below,
                              child: const ColoredBox(color: kPaywallGrass),
                            ),
                            for (final image in [_sunnySky, _sunnyHills])
                              Positioned(
                                left: -20.0,
                                width: width,
                                top: landTop,
                                height: landHeight,
                                child: Image.asset(image, fit: BoxFit.fill),
                              ),
                            // Vert plus soutenu sous la colline, pour les
                            // textes blancs.
                            Positioned(
                              left: -20.0,
                              width: width,
                              top: crest + 20.0,
                              height: below,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: const [0.0, 100.0 / below, 1.0],
                                    colors: [
                                      _deepGrass.withValues(alpha: 0.0),
                                      _deepGrass.withValues(alpha: 0.6),
                                      _deepGrass.withValues(alpha: 0.75),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Image.asset(_philGift, height: philHeight)
                                  .animate()
                                  .fadeIn(duration: 400.ms)
                                  .moveY(
                                      begin: 12.0,
                                      end: 0.0,
                                      curve: Curves.easeOutBack,
                                      duration: 600.ms),
                            ),
                          ],
                        );
                      }),
                    ),
                    const SizedBox(height: 8.0),
                    _OfferTimer(deadline: widget.deadline),
                    const SizedBox(height: 10.0),
                    Text(
                      trial != null
                          ? 'On veut que tu essaies Phil\'O gratuitement !'
                          : 'Une offre rien que pour toi !',
                      textAlign: TextAlign.center,
                      style: _grassTitle(context, size: 23.0)
                          .copyWith(shadows: _strongShadow),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      trial != null
                          ? 'Tout Phil\'O Premium, sans rien payer pendant '
                              '${_trialLabel(trial)}.'
                          : 'Une offre unique, rien que pour toi.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        shadows: _strongShadow,
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    if (promo != null)
                      _DealCard(
                        promo: promo,
                        annual: discounted ? annual : null,
                        trial: trial,
                      ),
                    const SizedBox(height: 12.0),
                    // Petits écrans : la place va à Phil' et à l'offre.
                    if (constraints.maxHeight >= 720.0)
                      for (final text in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_circle_rounded,
                                  color: white, size: 18.0),
                              const SizedBox(width: 8.0),
                              Text(text,
                                  style: GoogleFonts.poppins(
                                    color: white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    shadows: _strongShadow,
                                  )),
                            ],
                          ),
                        ),
                    const SizedBox(height: 14.0),
                    _PurchaseFooter(
                      label: trial != null
                          ? 'Essayer gratuitement'
                          : 'Profiter de l\'offre',
                      busy: _busy,
                      onBuy: promo == null ? () {} : _buy,
                      reassurance: reassurance,
                      links: widget.links,
                      textColor: white,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: top + 4.0,
              right: 8.0,
              child: const _CloseButton(event: 'offerClosed', color: white),
            ),
          ],
        );
      }),
    );
  }
}

/// « Offre limitée » et le temps restant, sur une seule pastille ; ferme
/// l'écran une fois à zéro.
class _OfferTimer extends StatelessWidget {
  const _OfferTimer({required this.deadline});

  final DateTime deadline;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final digits = GoogleFonts.poppins(
      color: Colors.white,
      fontSize: 14.0,
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(6.0, 5.0, 14.0, 5.0),
      decoration: BoxDecoration(
        color: theme.secondary,
        borderRadius: BorderRadius.circular(100.0),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33000000),
              blurRadius: 10.0,
              offset: Offset(0.0, 3.0)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10.0, vertical: 3.0),
            decoration: BoxDecoration(
              color: theme.action,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Text(
              'OFFRE LIMITÉE',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 11.0,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(width: 10.0),
          const Icon(Icons.timer_outlined, color: Colors.white, size: 16.0),
          const SizedBox(width: 5.0),
          PaywallCountdown(
            deadline: deadline,
            onExpired: () {
              _track('offerExpiredOnScreen');
              Navigator.of(context).pop(false);
            },
            builder: (context, left) => Text(
              '${(left.inMinutes).toString().padLeft(2, '0')}:'
              '${(left.inSeconds % 60).toString().padLeft(2, '0')}',
              style: digits,
            ),
          ),
        ],
      ),
    ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
        begin: 1.0, end: 1.04, duration: 900.ms, curve: Curves.easeInOut);
  }
}

/// La carte de l'offre : l'essai gratuit s'il y en a un (le prix est
/// rappelé sous le bouton), sinon le prix barré et le nouveau prix.
class _DealCard extends StatelessWidget {
  const _DealCard({
    required this.promo,
    required this.annual,
    required this.trial,
  });

  final _Plan promo;

  /// Abonnement annuel au prix normal, s'il coûte plus cher.
  final _Plan? annual;
  final int? trial;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final muted = theme.secondary.withValues(alpha: 0.5);
    final trialDays = trial;
    final price = Text.rich(
      TextSpan(children: [
        if (annual != null) ...[
          TextSpan(
            text: annual!.priceString,
            style: TextStyle(
              color: muted,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.lineThrough,
              decorationColor: muted,
            ),
          ),
          const TextSpan(text: '  '),
        ],
        TextSpan(
          text: promo.priceString,
          style: TextStyle(
            color: theme.action,
            fontSize: 30.0,
            fontWeight: FontWeight.w800,
          ),
        ),
        TextSpan(
          text: ' /an',
          style: TextStyle(color: theme.action, fontWeight: FontWeight.w700),
        ),
      ]),
      style: GoogleFonts.poppins(color: theme.secondary, fontSize: 16.0),
    );
    final perWeek = Text(
      'soit ${_money(promo.price / 52, promo.currency)} par semaine',
      style: _body(context, size: 12.5),
    );
    Widget chip(String text) => Container(
          padding: const EdgeInsets.fromLTRB(8.0, 4.0, 12.0, 4.0),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF4D3),
            borderRadius: BorderRadius.circular(100.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_rounded,
                  color: Color(0xFF5E8A1C), size: 15.0),
              const SizedBox(width: 4.0),
              Text(
                text,
                style: GoogleFonts.poppins(
                  color: const Color(0xFF5E8A1C),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26.0),
        border: Border.all(color: theme.action, width: 2.5),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33284000),
              blurRadius: 18.0,
              offset: Offset(0.0, 6.0)),
        ],
      ),
      child: trialDays != null
          ? Column(
              children: [
                Text(
                  'ESSAI GRATUIT',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF5E8A1C),
                    fontSize: 12.0,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  '${_trialLabel(trialDays)} gratuits',
                  style: GoogleFonts.poppins(
                    color: theme.action,
                    fontSize: 30.0,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6.0),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      chip('0 € à payer aujourd\'hui'),
                      const SizedBox(width: 6.0),
                      chip('Annulable à tout moment'),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PHIL\'O PREMIUM · 1 AN',
                  style: GoogleFonts.poppins(
                    color: muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2.0),
                price,
                perWeek,
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paywall dans l'app (catégories, thèmes, notification « paywallpromo »)

/// Conditions d'utilisation de la boutique de l'appareil.
void openPaywallTerms() => launchURL(isiOS
    ? 'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/a4zk250wyub8/_Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_Apple_(CGU)_(1).pdf'
    : 'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/affirmation-lguktd/assets/rw4o9r6l6ooy/Conditions_G%C3%A9n%C3%A9rales_d%E2%80%99Utilisation_-_PhilO_App_(CGU)_(1).pdf');

void openPaywallPrivacy() => launchURL(isiOS
    ? 'https://sites.google.com/view/philo-privacy-policy-french-en/home'
    : 'https://sites.google.com/view/philo-privacypolicy-french-eng/home');

/// Écran d'achat de l'app, ouvert depuis [from] (`categories`, `themes`,
/// `push`, `appOpen`…) : « Ton essai est terminé » pour qui a déjà eu
/// Premium, sinon l'écran des abonnements. [onRestore] reçoit le résultat
/// de « Restaurer » (l'écran est déjà fermé à ce moment-là).
Widget buildPremiumPaywall({
  required String from,
  void Function(Future<bool> restored)? onRestore,
  bool forceLapsed = false,
  bool locked = false,
}) {
  // [forceLapsed] : bouton de test du Profil.
  final lapsed = forceLapsed || revenue_cat.premiumLapsed;
  final screen = lapsed ? 'lapsed' : 'plans';
  _track('inApp.$screen.views');
  _track('inApp.$screen.from.$from');

  Future<bool> purchase(String package) async {
    final plan = paywallPlanKey(package);
    if (revenue_cat.paywallOffering?.getPackage(package) == null) {
      _track('inApp.$screen.purchase.unavailable.$plan');
      unawaited(revenue_cat.loadOfferings());
      return false;
    }
    _track('inApp.$screen.purchase.taps.$plan');
    final bought = await revenue_cat.purchasePackage(package);
    if (bought) {
      _track('inApp.$screen.purchase.done.$plan');
      final ref = currentUserReference;
      if (ref != null) {
        unawaited(ref.update(createUsersRecordData(hasPurchased: true)));
      }
    } else {
      _track('inApp.$screen.purchase.cancelled.$plan');
    }
    return bought;
  }

  final links = PaywallLinks(
    onRestore: () {
      final restored = () async {
        _track('restoreTaps');
        await revenue_cat.restorePurchases();
        return revenue_cat.activeEntitlementIds.contains('accespremium');
      }();
      onRestore?.call(restored);
    },
    onTerms: openPaywallTerms,
    onPrivacy: openPaywallPrivacy,
  );
  // Écrans du capybara (`lib/components/capy/premium.dart`) ; les anciens
  // restent plus bas, plus affichés.
  if (_capyPremium) {
    return lapsed
        ? CapyFinEssai(
            trialEnded: forceLapsed || revenue_cat.lapsedFromTrial,
            locked: locked,
            onPurchase: purchase,
            links: links,
          )
        : CapyPaywall(onPurchase: purchase, links: links);
  }
  return lapsed
      ? PaywallLapsedScreen(
          trialEnded: forceLapsed || revenue_cat.lapsedFromTrial,
          locked: locked,
          onPurchase: purchase,
          links: links,
        )
      : PaywallPlansScreen(onPurchase: purchase, links: links);
}

const _capyPremium = true;

/// L'offre réduite de l'onboarding, jusqu'à [deadline] : le paquet promo.
Widget buildPaywallOffer({
  required DateTime deadline,
  required PaywallPurchase onPurchase,
  required PaywallLinks links,
}) =>
    _capyPremium
        ? CapyPaywall(
            onPurchase: onPurchase,
            links: links,
            promo: true,
            seulAnnuel: true,
            echeance: deadline,
          )
        : PaywallOfferScreen(
            deadline: deadline, onPurchase: onPurchase, links: links);

// Accès pour les écrans Premium du capybara : mêmes prix, mêmes essais et
// même suivi que les écrans de ce fichier.

/// Ce que le store dit d'un abonnement (voir [_Plan]).
typedef PaywallPlan = ({
  double price,
  String currency,
  int? trialDays,
  String priceString,
});

/// L'abonnement [id] ([kAnnualPackage]…), ou null s'il n'est pas proposé.
PaywallPlan? paywallPlan(String id) {
  final p = _plan(id);
  return p == null
      ? null
      : (
          price: p.price,
          currency: p.currency,
          trialDays: p.trialDays,
          priceString: p.priceString,
        );
}

/// Prix au format français, dans la devise du store.
String paywallMoney(double value, String currency) => _money(value, currency);

/// Compteur de suivi `stats.paywall.<event>`.
void paywallTrack(String event) => _track(event);

/// Ouvre [buildPremiumPaywall] par-dessus l'écran actuel ; `true` après un
/// achat ou une restauration.
Future<bool> showPremiumPaywall(BuildContext context,
    {required String from}) async {
  if (revenue_cat.activeEntitlementIds.contains('accespremium')) {
    return true;
  }
  Future<bool>? restoring;
  final bought = await showPaywallScreen(
    context,
    buildPremiumPaywall(from: from, onRestore: (r) => restoring = r),
  );
  return bought || (await restoring ?? false);
}

/// Paywall bloquant ouvert (un seul à la fois).
bool _lapsedPaywallOpen = false;

/// Essai ou abonnement terminé : l'app reste bloquée derrière « Ton essai
/// est terminé » jusqu'à un abonnement ou une restauration. Appelé à
/// l'ouverture de l'app et à chaque retour dans l'app ([from]).
Future<void> enforceLapsedPaywall(BuildContext context,
    {required String from}) async {
  if (_lapsedPaywallOpen) {
    return;
  }
  await revenue_cat.loadCustomerInfo();
  if (!context.mounted || !revenue_cat.premiumLapsed || _lapsedPaywallOpen) {
    return;
  }
  _lapsedPaywallOpen = true;
  try {
    await showPaywallScreen(
      context,
      buildPremiumPaywall(from: from, locked: true),
    );
  } finally {
    _lapsedPaywallOpen = false;
  }
}

/// « Ton essai gratuit est terminé » : ce que l'utilisateur perd en
/// s'arrêtant (courbe), puis l'offre réduite (avec sa réduction par rapport
/// à l'annuel) ou l'hebdomadaire.
class PaywallLapsedScreen extends StatefulWidget {
  const PaywallLapsedScreen({
    super.key,
    required this.trialEnded,
    required this.onPurchase,
    required this.links,
    this.locked = false,
  });

  /// Le dernier Premium était un essai (sinon un abonnement terminé).
  final bool trialEnded;

  /// Écran bloquant : pas de croix ni de retour ; on n'en sort qu'en
  /// s'abonnant ou en restaurant un achat.
  final bool locked;
  final PaywallPurchase onPurchase;
  final PaywallLinks links;

  @override
  State<PaywallLapsedScreen> createState() => _PaywallLapsedScreenState();
}

class _PaywallLapsedScreenState extends State<PaywallLapsedScreen> {
  String _selected = kPromoPackage;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (_plan(kPromoPackage) == null) {
      _selected = kAnnualPackage;
    }
    // Offres pas encore chargées (hors ligne au démarrage) : on réessaie,
    // sinon l'écran bloquant n'aurait rien à proposer.
    if (_plan(kPromoPackage) == null && _plan(kAnnualPackage) == null) {
      revenue_cat.loadOfferings().then((_) {
        if (mounted) {
          setState(() {
            if (_plan(kPromoPackage) == null) {
              _selected = kAnnualPackage;
            } else {
              _selected = kPromoPackage;
            }
          });
        }
      });
    }
  }

  /// Écran bloquant : « Restaurer » sur place.
  Future<void> _restoreInPlace() async {
    PhilHaptics.lightImpact();
    setState(() => _busy = true);
    _track('restoreTaps');
    await revenue_cat.restorePurchases();
    if (!mounted) {
      return;
    }
    if (revenue_cat.activeEntitlementIds.contains('accespremium')) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _busy = false);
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

  void _select(String package) {
    if (package != _selected) {
      _track('inApp.lapsed.planSelected.${paywallPlanKey(package)}');
    }
    setState(() => _selected = package);
  }

  Future<void> _buy() async {
    PhilHaptics.mediumImpact();
    setState(() => _busy = true);
    final bought = await widget.onPurchase(_selected);
    if (!mounted) {
      return;
    }
    if (bought) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final annual = _plan(kAnnualPackage);
    final promo = _plan(kPromoPackage);
    final weekly = _plan(kWeeklyPackage);
    final main = promo ?? annual;
    final mainId = promo != null ? kPromoPackage : kAnnualPackage;
    final discount =
        promo != null && annual != null && annual.price > promo.price
            ? ((1 - promo.price / annual.price) * 100).floor()
            : null;

    final links = widget.locked
        ? PaywallLinks(
            onRestore: _restoreInPlace,
            onTerms: widget.links.onTerms,
            onPrivacy: widget.links.onPrivacy,
          )
        : widget.links;
    return PopScope(
      canPop: !widget.locked,
      child: Scaffold(
        backgroundColor: theme.primary,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              children: [
                if (widget.locked)
                  const SizedBox(height: 24.0)
                else
                  const Row(
                    children: [
                      Spacer(),
                      _CloseButton(event: 'inApp.lapsed.closed'),
                    ],
                  ),
                Text(
                  widget.trialEnded
                      ? 'Ton essai gratuit est terminé'
                      : 'Ton abonnement Premium est terminé',
                  textAlign: TextAlign.center,
                  style: _title(context, size: 23.0),
                ),
                const SizedBox(height: 6.0),
                Text('Ce que tu as déjà construit',
                    style: _body(context, size: 15.0, alpha: 0.9)
                        .copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 14.0),
                // La courbe prend la place qui reste, sans dépasser 240.
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240.0),
                      child: const _KeepGoingChart(),
                    ),
                  ),
                ),
                const SizedBox(height: 10.0),
                Text(
                  'Tu avais commencé à prendre soin de toi. Ne t\'arrête pas '
                  'en si bon chemin.',
                  textAlign: TextAlign.center,
                  style: _body(context, size: 13.5),
                ),
                const SizedBox(height: 18.0),
                if (main != null)
                  _LapsedPlanCard(
                    selected: _selected == mainId,
                    name: 'Annuel',
                    badge: discount != null ? '-$discount %' : null,
                    oldPrice: discount != null ? annual!.priceString : null,
                    // Essai déjà utilisé : la réduction, sans nouvel essai.
                    billing: '${main.priceString}/an',
                    weekPrice: _money(main.price / 52, main.currency),
                    onTap: () => _select(mainId),
                  ),
                if (weekly != null) ...[
                  const SizedBox(height: 10.0),
                  _LapsedPlanCard(
                    selected: _selected == kWeeklyPackage,
                    name: 'Hebdomadaire',
                    billing: '${weekly.priceString}/semaine',
                    weekPrice: weekly.priceString,
                    onTap: () => _select(kWeeklyPackage),
                  ),
                ],
                const SizedBox(height: 14.0),
                _PurchaseFooter(
                  label: 'S\'abonner',
                  busy: _busy,
                  onBuy: main == null ? () {} : _buy,
                  reassurance: 'Annulable à tout moment ✅',
                  links: links,
                  closeOnRestore: !widget.locked,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Courbe « En continuant » qui monte, ligne « Si tu arrêtes » qui reste à
/// plat, d'aujourd'hui à dans 4 semaines.
class _KeepGoingChart extends StatelessWidget {
  const _KeepGoingChart();

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final muted = theme.secondary.withValues(alpha: 0.35);
    Widget legend(Color color, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9.0,
              height: 9.0,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6.0),
            Text(text, style: _body(context, size: 12.0, alpha: 0.75)),
          ],
        );
    final end = DateFormat('d MMM', 'fr')
        .format(DateTime.now().add(const Duration(days: 28)));
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.0),
        boxShadow: const [
          BoxShadow(
              color: Color(0x12000000), blurRadius: 16.0, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              legend(theme.action, 'En continuant'),
              legend(muted, 'Si tu arrêtes'),
            ],
          ),
          const SizedBox(height: 8.0),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _KeepGoingPainter(theme.action, muted),
            ).animate().fadeIn(duration: 500.ms).scaleX(
                begin: 0.0,
                end: 1.0,
                alignment: Alignment.centerLeft,
                curve: Curves.easeOutCubic,
                duration: 900.ms),
          ),
          const SizedBox(height: 6.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('aujourd\'hui', style: _body(context, size: 11.5)),
              Text(end, style: _body(context, size: 11.5)),
            ],
          ),
        ],
      ),
    );
  }
}

class _KeepGoingPainter extends CustomPainter {
  const _KeepGoingPainter(this.color, this.muted);

  final Color color;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(10.0, size.height - 12.0);
    final end = Offset(size.width - 6.0, 10.0);
    final curve = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(size.width * 0.45, start.dy, size.width * 0.7, start.dy * 0.6,
          end.dx, end.dy);
    final fill = Path.from(curve)
      ..lineTo(end.dx, size.height)
      ..lineTo(start.dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & size),
    );
    // « Si tu arrêtes » : en pointillés, à plat.
    final dash = Paint()
      ..color = muted
      ..strokeWidth = 2.0;
    for (var x = start.dx; x < end.dx; x += 9.0) {
      canvas.drawLine(Offset(x, start.dy), Offset(x + 5.0, start.dy), dash);
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(start, 7.0, Paint()..color = Colors.white);
    canvas.drawCircle(
        start,
        7.0,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
    canvas.drawCircle(end, 5.0, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_KeepGoingPainter old) =>
      old.color != color || old.muted != muted;
}

/// Une formule : case ronde, nom (et réduction), facturation à gauche ;
/// prix par semaine à droite.
class _LapsedPlanCard extends StatelessWidget {
  const _LapsedPlanCard({
    required this.selected,
    required this.name,
    required this.billing,
    required this.weekPrice,
    required this.onTap,
    this.badge,
    this.oldPrice,
  });

  final bool selected;
  final String name;
  final String billing;
  final String weekPrice;
  final VoidCallback onTap;
  final String? badge;

  /// Prix normal barré devant [billing].
  final String? oldPrice;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final muted = theme.secondary.withValues(alpha: 0.5);
    return GestureDetector(
      onTap: () {
        PhilHaptics.selectionClick();
        onTap();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.fromLTRB(14.0, 14.0, 16.0, 14.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: selected ? theme.action : const Color(0xFFEDE6E3),
                width: selected ? 2.5 : 1.5,
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24.0,
                  height: 24.0,
                  decoration: BoxDecoration(
                    color: selected ? theme.action : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected ? theme.action : muted, width: 2.0),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded,
                          color: Colors.white, size: 16.0)
                      : null,
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: _title(context, size: 16.0)),
                      const SizedBox(height: 2.0),
                      Text.rich(
                        TextSpan(children: [
                          if (oldPrice != null) ...[
                            TextSpan(
                              text: oldPrice,
                              style: TextStyle(
                                decoration: TextDecoration.lineThrough,
                                decorationColor: muted,
                              ),
                            ),
                            const TextSpan(text: '  '),
                          ],
                          TextSpan(text: billing),
                        ]),
                        style: _body(context, size: 12.5),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(weekPrice, style: _title(context, size: 18.0)),
                    Text('par semaine', style: _body(context, size: 11.5)),
                  ],
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: -10.0,
              right: 14.0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.0),
                decoration: BoxDecoration(
                  color: theme.action,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Text(
                  badge!,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Couleurs de la frise de [TrialPaywall], sur sa carte blanche : rose pâle
/// pendant l'essai, rose vif de l'app pour le début de la période Premium.
const _trialColor = Color(0xFFFFE1E8);
const _trialLine = Color(0xFFFFB3C3);
const _premiumColor = Color(0xFFFF3D69);

/// Paywall de l'onboarding sur iPhone : « Comment fonctionne l'essai
/// gratuit ? », la frise de l'essai (aujourd'hui, rappel, début du Premium)
/// sur une carte blanche, puis l'abonnement annuel avec son essai.
///
/// Règle 3.1.2 d'Apple : le montant facturé est l'information de prix la
/// plus visible. Il est donc en gras juste au-dessus du bouton (« 7 jours
/// gratuits, puis 49,99 €/an »), avec « Renouvellement automatique,
/// résiliable à tout moment » en dessous.
class TrialPaywall extends StatefulWidget {
  const TrialPaywall({
    super.key,
    required this.reminder,
    required this.onReminderChanged,
    required this.unlockIcon,
    required this.onPurchase,
    required this.links,
  });

  /// Rappel avant la fin de l'essai.
  final bool reminder;
  final ValueChanged<bool> onReminderChanged;

  /// Pastille de la première étape (enveloppée par l'écran pour le
  /// raccourci des versions de test).
  final Widget Function(Widget icon) unlockIcon;

  /// Achat du paquet annuel ; `true` si l'abonnement est actif.
  final Future<bool> Function(String package) onPurchase;
  final PaywallLinks links;

  @override
  State<TrialPaywall> createState() => _TrialPaywallState();
}

class _TrialPaywallState extends State<TrialPaywall> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _track('trialPage.views');
    // Offre pas encore chargée (démarrage hors ligne) : on réessaie.
    if (_package(kAnnualPackage) == null) {
      revenue_cat.loadOfferings().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _buy() async {
    if (_busy) return;
    PhilHaptics.mediumImpact();
    setState(() => _busy = true);
    try {
      await widget.onPurchase(kAnnualPackage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _date(BuildContext context, DateTime date) => dateTimeFormat(
        'EEEE d MMMM',
        date,
        locale: FFLocalizations.of(context).languageCode,
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final ink = theme.secondary;
    final product = _package(kAnnualPackage)?.storeProduct;
    final price = product?.priceString ?? '49,99 €';
    // Sans produit chargé, on affiche l'essai prévu (7 jours).
    final trialDays = product == null ? 7 : _trialDays(product);
    final now = DateTime.now();
    final days = trialDays ?? 7;
    // Essai déjà utilisé : écran sans aucune mention d'essai.
    final hasTrial = trialDays != null;
    final links = widget.links;

    Widget link(String text, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
            child: Text(text,
                style: GoogleFonts.poppins(
                  color: ink.withValues(alpha: 0.7),
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: ink.withValues(alpha: 0.7),
                )),
          ),
        );

    return Stack(
      children: [
        const Positioned.fill(child: OnboardingHills()),
        SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24.0, 26.0, 24.0, 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        hasTrial
                            ? 'Comment fonctionne l\'essai gratuit ?'
                            : 'Débloque tout Phil\'O',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: ink,
                          fontSize: 22.0,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 500.ms)
                          .moveY(begin: 10.0, end: 0.0, curve: Curves.easeOut),
                      const SizedBox(height: 20.0),
                      // Les 3 étapes, sur une carte blanche bien lisible.
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(18.0, 22.0, 18.0, 22.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26.0),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1F3C4A10),
                              blurRadius: 18.0,
                              offset: Offset(0.0, 6.0),
                            ),
                          ],
                        ),
                        child: !hasTrial
                            // Essai déjà utilisé : aucune mention d'essai,
                            // seulement ce que débloque l'abonnement.
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final (emoji, text) in const [
                                    (
                                      '📖',
                                      'Toutes les affirmations et catégories'
                                    ),
                                    ('🎯', 'Les missions du jour et ta série'),
                                    ('🌬️', 'Les exercices de respiration'),
                                    ('🎨', 'Tous les thèmes et le widget'),
                                  ])
                                    Row(
                                      children: [
                                        Text(emoji,
                                            style: const TextStyle(
                                                fontSize: 22.0)),
                                        const SizedBox(width: 12.0),
                                        Expanded(
                                          child: Text(
                                            text,
                                            style: GoogleFonts.poppins(
                                              color: ink,
                                              fontSize: 15.0,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                ].divide(const SizedBox(height: 14.0)),
                              )
                            : Column(
                                children: [
                                  _TimelineStep(
                                    dot: widget.unlockIcon(
                                        const _Dot(emoji: '🔓', pulse: true)),
                                    label: 'Aujourd\'hui',
                                    title: 'Tout est débloqué !',
                                    text:
                                        'Affirmations, missions, respiration… '
                                        'profite de tout gratuitement.',
                                    index: 0,
                                  ),
                                  _TimelineStep(
                                    dot: const _Dot(emoji: '🔔'),
                                    label: _date(context,
                                        now.add(Duration(days: days - 2))),
                                    title: 'Petit rappel de Phil\'',
                                    text: accord(
                                        'Tu es prévenu·e 48 h avant la fin '
                                        'de ton essai.'),
                                    index: 1,
                                    premiumNext: true,
                                  ),
                                  _TimelineStep(
                                    dot: const _Dot(emoji: '⭐', premium: true),
                                    label: _date(
                                        context, now.add(Duration(days: days))),
                                    title: 'Début de l\'abonnement',
                                    text:
                                        accord('Tu es facturé·e $price pour un '
                                            'an, sauf si tu annules avant.'),
                                    index: 2,
                                    premium: true,
                                    last: true,
                                  ),
                                ],
                              ),
                      ),
                      // Rappel avant la fin de l'essai.
                      if (hasTrial) const SizedBox(height: 16.0),
                      if (hasTrial)
                        Container(
                          padding:
                              const EdgeInsets.fromLTRB(14.0, 4.0, 8.0, 4.0),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(18.0),
                          ),
                          child: Row(
                            children: [
                              const Text('⏰', style: TextStyle(fontSize: 20.0)),
                              const SizedBox(width: 10.0),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Me rappeler avant la fin de l\'essai',
                                    maxLines: 1,
                                    style: GoogleFonts.poppins(
                                      color: ink,
                                      fontSize: 14.0,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              Switch.adaptive(
                                value: widget.reminder,
                                onChanged: widget.onReminderChanged,
                                activeTrackColor: theme.action,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Bas fixe : le prix facturé, en gras juste au-dessus du
              // bouton, puis les conditions et les liens.
              Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 4.0, 24.0, 8.0),
                child: Column(
                  children: [
                    Text(
                      hasTrial
                          ? '${_trialLabel(trialDays)} gratuits, puis $price/an'
                          : '$price/an, facturé aujourd\'hui',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: ink,
                        fontSize: 18.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    PhilButton(
                      label: _busy
                          ? 'Un instant…'
                          : trialDays != null
                              ? 'Démarrer l\'essai gratuit'
                              : 'S\'abonner',
                      enabled: !_busy,
                      onTap: _buy,
                    ),
                    const SizedBox(height: 8.0),
                    Text(
                      'Renouvellement automatique, résiliable à tout moment.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: ink.withValues(alpha: 0.8),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        link('CGU', () {
                          _track('termsTaps');
                          links.onTerms();
                        }),
                        link('Restaurer mes achats', links.onRestore),
                        link('Confidentialité', () {
                          _track('privacyTaps');
                          links.onPrivacy();
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Une étape de la frise : grosse pastille (emoji), étiquette de date, titre
/// et texte. Le trait qui la relie à la suivante est rose pendant l'essai
/// et passe au rose vif vers le Premium. Les étapes arrivent l'une après
/// l'autre.
class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.dot,
    required this.label,
    required this.title,
    required this.text,
    required this.index,
    this.premium = false,
    this.premiumNext = false,
    this.last = false,
  });

  final Widget dot;
  final String label;
  final String title;
  final String text;
  final int index;

  /// Étape du début de la période Premium.
  final bool premium;

  /// L'étape suivante est celle du Premium (trait en dégradé).
  final bool premiumNext;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 56.0,
            child: Column(
              children: [
                dot,
                if (!last)
                  Expanded(
                    child: Container(
                      width: 6.0,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6.0),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            _trialLine,
                            premiumNext ? _premiumColor : _trialLine,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4.0, bottom: last ? 0.0 : 42.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Étiquette de date.
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10.0, vertical: 2.0),
                    decoration: BoxDecoration(
                      color: premium ? _premiumColor : _trialColor,
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Text(
                      label.toUpperCase(),
                      style: GoogleFonts.poppins(
                        color: premium
                            ? Colors.white
                            : FlutterFlowTheme.of(context).action,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: ink,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    text,
                    style: GoogleFonts.poppins(
                      color: ink.withValues(alpha: 0.85),
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    )
        .animate(delay: (200 + 200 * index).ms)
        .fadeIn(duration: 450.ms)
        .moveX(begin: -16.0, end: 0.0, curve: Curves.easeOutBack);
  }
}

/// Grosse pastille ronde avec un emoji : rose pâle pendant l'essai, rose vif
/// pour le Premium. Celle d'aujourd'hui bat doucement.
class _Dot extends StatelessWidget {
  const _Dot({required this.emoji, this.premium = false, this.pulse = false});

  final String emoji;
  final bool premium;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 56.0,
      height: 56.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: premium ? _premiumColor : _trialColor,
        shape: BoxShape.circle,
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 25.0)),
    );
    if (!pulse) {
      return dot;
    }
    return dot.animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
        begin: 1.0, end: 1.08, duration: 900.ms, curve: Curves.easeInOut);
  }
}
