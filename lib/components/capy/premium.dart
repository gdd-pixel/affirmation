import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/phil_serie.dart';
import '/carnet/carnet_store.dart';
import '/components/onboarding_paywall.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'phil.dart';

/// Premium avec le capybara (`prototype/reglages.js` : `paywall`,
/// `merciprem`, `finessai`). Le dessin vient du prototype ; les prix, les
/// essais, les achats, la restauration, les liens et le suivi sont ceux de
/// l'app (`onboarding_paywall.dart`, RevenueCat) : rien n'est écrit en dur.

const _papier = Color(0xFFFFFAF1);
const _bord = Color(0xFFECE5D8);
const _jardin = 'assets/images/capy/decors/jardin_arriere.webp';

/// Ce que Premium débloque (icône, texte).
const _avantages = [
  ('mission_categories', 'Toutes les catégories et affirmations'),
  ('mission_theme', 'Tous les paysages, de jour et de nuit'),
  ('mission_breathing', 'Tous les exercices de respiration'),
  ('mission_widget', 'Widget et rappels personnalisés'),
];

String _essai(int jours) => jours == 30
    ? '1 mois gratuit'
    : '$jours jour${jours > 1 ? 's' : ''} gratuit${jours > 1 ? 's' : ''}';

/// L'écran des abonnements. [lapsed] : après un essai ou un abonnement
/// terminé (offre réduite sans nouvel essai). [locked] : écran bloquant,
/// « Restaurer » agit sur place et la croix devient un retour.
class CapyPaywall extends StatefulWidget {
  const CapyPaywall({
    super.key,
    required this.onPurchase,
    required this.links,
    this.lapsed = false,
    this.locked = false,
    this.promo = false,
    this.seulAnnuel = false,
    this.fermable = true,
    this.surPlace = false,
    this.onAchete,
    this.echeance,
    this.autourDePhil,
    this.enTete,
  });

  final PaywallPurchase onPurchase;
  final PaywallLinks links;
  final bool lapsed;
  final bool locked;

  /// Offre réduite de l'onboarding : le paquet « promo », avec son essai.
  final bool promo;

  /// Sans l'abonnement à la semaine (iPhone : l'essai de l'onboarding).
  final bool seulAnnuel;

  /// Faux dans l'onboarding : on n'entre dans l'app qu'abonné.
  final bool fermable;

  /// Posé dans l'onboarding, pas ouvert par-dessus : « Restaurer » et la
  /// suite de l'achat ([onAchete]) ne ferment rien.
  final bool surPlace;
  final VoidCallback? onAchete;

  /// Fin de l'offre réduite : un compte à rebours, puis l'écran se ferme.
  final DateTime? echeance;

  /// Enveloppe Phil' (raccourci des versions de test).
  final Widget Function(Widget phil)? autourDePhil;

  /// Au-dessus des offres (offre réduite en cours).
  final Widget? enTete;

  @override
  State<CapyPaywall> createState() => _CapyPaywallState();
}

class _CapyPaywallState extends State<CapyPaywall> {
  final _phil = PhilController();
  late String _choix;
  bool _occupe = false;
  bool _croix = false;
  final _timers = <Timer>[];

  bool get _reduit => widget.lapsed || widget.promo;

  String get _principal => _reduit && paywallPlan(kPromoPackage) != null
      ? kPromoPackage
      : kAnnualPackage;

  /// Secondes avant la fin de l'offre réduite.
  int get _reste => widget.echeance == null
      ? 0
      : widget.echeance!.difference(DateTime.now()).inSeconds;

  @override
  void initState() {
    super.initState();
    _choix = _principal;
    _timers.add(Timer(const Duration(milliseconds: 600), () {
      if (mounted) _phil.geste('coucou');
    }));
    _timers.add(Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _croix = true);
    }));
    if (widget.echeance != null) {
      _timers.add(Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (_reste <= 0 && !_occupe) {
          Navigator.of(context).pop(false);
        } else {
          setState(() {});
        }
      }));
    }
    // Offres pas encore chargées (hors ligne au démarrage) : on réessaie.
    if (paywallPlan(kAnnualPackage) == null &&
        paywallPlan(kPromoPackage) == null) {
      revenue_cat.loadOfferings().then((_) {
        if (mounted) setState(() => _choix = _principal);
      });
    }
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _choisit(String paquet) {
    if (paquet == _choix) return;
    paywallTrack(widget.lapsed
        ? 'inApp.lapsed.planSelected.${paywallPlanKey(paquet)}'
        : 'planSelected.${paywallPlanKey(paquet)}');
    PhilSons.joue('onglet', 0.35);
    PhilSons.vib(const [8]);
    setState(() => _choix = paquet);
  }

  Future<void> _achete() async {
    setState(() => _occupe = true);
    final achete = await widget.onPurchase(_choix);
    if (!mounted) return;
    if (!achete) {
      setState(() => _occupe = false);
      return;
    }
    await Navigator.of(context, rootNavigator: true).push<void>(
        capyRoute((_) => const MerciPremium(), venue: CapyVenue.fondu));
    if (!mounted) return;
    if (widget.surPlace) {
      widget.onAchete?.call();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  void _ferme() {
    paywallTrack(widget.lapsed ? 'inApp.lapsed.closed' : 'plansClosed');
    Navigator.of(context).pop(false);
  }

  /// Écran bloquant : « Restaurer » sur place.
  Future<void> _restaureIci() async {
    setState(() => _occupe = true);
    paywallTrack('restoreTaps');
    await revenue_cat.restorePurchases();
    if (!mounted) return;
    if (revenue_cat.activeEntitlementIds.contains('accespremium')) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _occupe = false);
    await capyDemande(
      context,
      titre: 'Aucun achat trouvé',
      texte: isiOS
          ? 'Aucun abonnement n’est associé à ton compte Apple.'
          : 'Aucun abonnement n’est associé à ton compte Google Play.',
      oui: 'OK',
      non: 'Fermer',
    );
  }

  void _restaure() {
    if (widget.surPlace) {
      widget.links.onRestore();
    } else if (widget.locked) {
      unawaited(_restaureIci());
    } else {
      Navigator.of(context).pop(false);
      widget.links.onRestore();
    }
  }

  Widget _offre({
    required String paquet,
    required String nom,
    required String detail,
    required String prix,
    String? pastille,
    String? ancienPrix,
  }) {
    final choisi = _choix == paquet;
    return Semantics(
      button: true,
      selected: choisi,
      label: '$nom. $detail. $prix',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _choisit(paquet),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              constraints: const BoxConstraints(minHeight: 70.0),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              decoration: BoxDecoration(
                color: choisi ? const Color(0xFFFFF1C9) : Colors.white,
                borderRadius: BorderRadius.circular(24.0),
                border: Border.all(
                    color: choisi ? const Color(0xFFFFB42E) : _bord,
                    width: 3.0),
              ),
              child: Row(
                children: [
                  Container(
                    width: 26.0,
                    height: 26.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: choisi ? kCapyVert : _bord,
                      shape: BoxShape.circle,
                    ),
                    child: choisi
                        ? const CapyPicto(CapyTrait.coche,
                            taille: 17.0, couleur: Colors.white, epais: 4.0)
                        : null,
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(nom, style: capyTexte(16.5, FontWeight.w700)),
                        const SizedBox(height: 1.0),
                        Text(detail,
                            style: capyTexte(
                                13.3, FontWeight.w500, kCapyGris, 1.2)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ancienPrix != null)
                        Text(ancienPrix,
                            style: capyTexte(12.5, FontWeight.w500, kCapyGris)
                                .copyWith(
                                    decoration: TextDecoration.lineThrough,
                                    decorationColor: kCapyGris)),
                      Text(prix, style: capyTexte(14.5, FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
            if (pastille != null)
              Positioned(
                right: 16.0,
                top: -10.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9.0, vertical: 3.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2505F),
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: Text(pastille,
                      style: capyTexte(12.0, FontWeight.w700, Colors.white)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final annuel = paywallPlan(kAnnualPackage);
    final hebdo = widget.seulAnnuel ? null : paywallPlan(kWeeklyPackage);
    final promo = _reduit ? paywallPlan(kPromoPackage) : null;
    final principal = promo ?? annuel;
    final idPrincipal = promo != null ? kPromoPackage : kAnnualPackage;
    // Essai déjà utilisé après une fin d'essai : la réduction, sans essai.
    final essai = widget.lapsed ? null : principal?.trialDays;

    String? pastille;
    if (promo != null && annuel != null && annuel.price > promo.price) {
      pastille = '-${((1 - promo.price / annuel.price) * 100).floor()} %';
    } else if (!widget.lapsed &&
        annuel != null &&
        hebdo != null &&
        hebdo.price > 0) {
      // Économie de l'annuel par rapport à 52 semaines, calculée sur les
      // prix du store.
      final part = 1 - annuel.price / (hebdo.price * 52);
      if (part > 0.05) pastille = 'Économise ${(part * 100).floor()} %';
    }

    final String resume;
    if (_choix == kWeeklyPackage && hebdo != null) {
      resume = '${hebdo.priceString} par semaine, sans engagement.';
    } else if (principal != null) {
      resume = essai != null
          ? '${_essai(essai)}, puis ${principal.priceString} par an.'
          : '${principal.priceString} par an, soit '
              '${paywallMoney(principal.price / 52, principal.currency)} '
              'par semaine.';
    } else {
      resume = 'L’offre n’a pas pu être chargée. Vérifie ta connexion.';
    }
    final bouton = _occupe
        ? 'Un instant…'
        : widget.lapsed
            ? 'S’abonner'
            : _choix != kWeeklyPackage && essai != null
                ? 'Essayer ${_essai(essai)}'
                : 'Continuer';

    Widget lien(String texte, VoidCallback onTap) => Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              PhilSons.tap();
              onTap();
            },
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
              child: Text(texte,
                  style: capyTexte(12.5, FontWeight.w500, kCapyGris)),
            ),
          ),
        );

    return PopScope(
      canPop: !_occupe,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Material(
          color: const Color(0xFFAEE6F8),
          child: CapyCadre(
            builder: (context, m) {
              // Avec un bandeau au-dessus des formules (l'offre de bienvenue
              // d'Android), la feuille monte comme sur un écran court : les
              // deux formules restent visibles sans faire défiler.
              final court =
                  m.petit || (widget.enTete != null && m.utile < 930.0);
              final haut = m.haut + (court ? 150.0 : 272.0);
              return Stack(
                children: [
                  Positioned(
                    left: 0.0,
                    top: m.haut + (court ? -60.0 : -20.0),
                    width: 390.0,
                    height: 844.0,
                    child: Image.asset(_jardin, fit: BoxFit.fill),
                  ),
                  Positioned(
                    left: court ? 134.0 : 90.0,
                    top: m.haut + (court ? 14.0 : 34.0),
                    width: court ? 122.0 : 210.0,
                    height: court ? 149.0 : 257.0,
                    child: () {
                      final phil = Phil(
                        controller: _phil,
                        humeur: PhilHumeur.joyeux,
                        tenue: const PhilTenue(chapeau: 'couronne'),
                        label: 'Phil’ avec sa couronne',
                      );
                      return widget.autourDePhil?.call(phil) ?? phil;
                    }(),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: haut,
                    bottom: 0.0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: _papier,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(36.0)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                            24.0, 22.0, 24.0, 190.0 + m.bas),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Débloque tout Phil’O',
                                textAlign: TextAlign.center,
                                style: capyH1.copyWith(fontSize: 25.0)),
                            SizedBox(height: court ? 12.0 : 16.0),
                            for (final (i, a) in _avantages.indexed) ...[
                              if (i > 0) SizedBox(height: court ? 6.0 : 9.0),
                              Row(
                                children: [
                                  Image.asset(capyIcone(a.$1),
                                      width: 36.0, height: 36.0),
                                  const SizedBox(width: 12.0),
                                  Expanded(
                                    child: Text(a.$2,
                                        style:
                                            capyTexte(15.3, FontWeight.w500)),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 18.0),
                            if (widget.echeance != null && _reste > 0)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                child: Text(
                                    'L’offre s’arrête dans '
                                    '${_reste ~/ 60}:'
                                    '${(_reste % 60).toString().padLeft(2, '0')}',
                                    textAlign: TextAlign.center,
                                    style: capyTexte(14.5, FontWeight.w700,
                                            const Color(0xFFF2505F))
                                        .copyWith(fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ])),
                              ),
                            if (widget.enTete != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14.0),
                                child: widget.enTete,
                              ),
                            if (principal != null)
                              _offre(
                                paquet: idPrincipal,
                                nom: 'Annuel',
                                detail: essai != null
                                    ? '${_essai(essai)}, puis '
                                        '${principal.priceString} par an'
                                    : '${principal.priceString} par an',
                                prix:
                                    '${paywallMoney(principal.price / 52, principal.currency)} / sem.',
                                pastille: pastille,
                                ancienPrix: promo != null &&
                                        annuel != null &&
                                        annuel.price > promo.price
                                    ? annuel.priceString
                                    : null,
                              ),
                            if (hebdo != null) ...[
                              const SizedBox(height: 10.0),
                              _offre(
                                paquet: kWeeklyPackage,
                                nom: 'Hebdomadaire',
                                detail: 'Sans essai gratuit',
                                prix: '${hebdo.priceString} / sem.',
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Le bas reste en place : prix, bouton, mentions, liens.
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    bottom: 0.0,
                    child: Container(
                      padding:
                          EdgeInsets.fromLTRB(24.0, 26.0, 24.0, 10.0 + m.bas),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [_papier.withValues(alpha: 0.0), _papier],
                          stops: const [0.0, 0.14],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(resume,
                              textAlign: TextAlign.center,
                              style: capyTexte(
                                  13.0, FontWeight.w600, kCapyInk, 1.3)),
                          Padding(
                            padding:
                                const EdgeInsets.only(top: 2.0, bottom: 9.0),
                            child: Text(
                                'Renouvellement automatique, résiliable à '
                                'tout moment.',
                                textAlign: TextAlign.center,
                                style: capyTexte(
                                    12.5, FontWeight.w500, kCapyGris, 1.3)),
                          ),
                          CapyBouton(
                            bouton,
                            onTap:
                                _occupe || principal == null ? null : _achete,
                          ),
                          const SizedBox(height: 4.0),
                          // Toujours sur une ligne, même en très gros texte.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                lien('CGU', () {
                                  paywallTrack('termsTaps');
                                  widget.links.onTerms();
                                }),
                                lien('Confidentialité', () {
                                  paywallTrack('privacyTaps');
                                  widget.links.onPrivacy();
                                }),
                                lien('Restaurer', _restaure),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.fermable)
                    Positioned(
                      left: 16.0,
                      top: m.haut + 20.0,
                      child: IgnorePointer(
                        ignoring: !_croix || _occupe,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 400),
                          opacity: _croix ? 1.0 : 0.0,
                          child: CapyRond(
                            widget.locked ? CapyTrait.retour : CapyTrait.ferme,
                            label: widget.locked ? 'Retour' : 'Fermer',
                            onTap: _ferme,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// « Bienvenue dans Premium ! » : Phil' aux anges, avec sa couronne.
class MerciPremium extends StatefulWidget {
  const MerciPremium({super.key});

  @override
  State<MerciPremium> createState() => _MerciPremiumState();
}

class _MerciPremiumState extends State<MerciPremium> {
  final _phil = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    PhilSons.joue('mission', 0.5);
    PhilSons.vib(const [20, 40, 60]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _effets.currentState?.feuilles(30);
    });
    _t = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _phil.geste('joie');
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: const Color(0xFFFFB42E),
        child: CapyCadre(
          builder: (context, m) => Stack(
            children: [
              const Positioned.fill(child: CapyRayons(opacite: 0.2)),
              Positioned(
                left: 35.0,
                top: m.haut + m.utile * 0.5 - 190.0,
                width: 320.0,
                height: 391.0,
                child: Phil(
                  controller: _phil,
                  humeur: PhilHumeur.auxAnges,
                  tenue: tenueDePhil.avec('chapeau', 'couronne'),
                ),
              ),
              Positioned(
                left: 34.0,
                right: 34.0,
                top: m.haut + m.utile * 0.09,
                child: CapyEntree(
                  style: CapyEntreeStyle.monte,
                  child: Column(
                    children: [
                      Text('Bienvenue dans Premium\u00a0!',
                          textAlign: TextAlign.center, style: capyH1),
                      const SizedBox(height: 10.0),
                      Text(
                          'Tout est ouvert. Et Phil’ a mis sa couronne pour '
                          'l’occasion.',
                          textAlign: TextAlign.center,
                          style: capyP),
                    ],
                  ),
                ),
              ),
              Positioned.fill(child: CapyEffets(key: _effets)),
              Positioned(
                left: 24.0,
                right: 24.0,
                bottom: 40.0 + m.bas,
                child: CapyBouton('C’est parti',
                    style: CapyBoutonStyle.blanc,
                    onTap: () => Navigator.of(context).pop()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compteur de `users.stats.content` (0 s'il n'existe pas encore).
int _compteur(String nom) {
  final stats = currentUserDocument?.snapshotData['stats'];
  final contenu = stats is Map ? stats['content'] : null;
  final v = contenu is Map ? contenu[nom] : null;
  return v is num ? v.toInt() : 0;
}

/// « Ton essai gratuit est terminé » : ce qui a déjà été construit, puis
/// les abonnements. [locked] : écran bloquant (règle actuelle de l'app),
/// sans « Rester en version gratuite ».
class CapyFinEssai extends StatefulWidget {
  const CapyFinEssai({
    super.key,
    required this.trialEnded,
    required this.onPurchase,
    required this.links,
    this.locked = false,
  });

  /// Le dernier Premium était un essai (sinon un abonnement terminé).
  final bool trialEnded;
  final bool locked;
  final PaywallPurchase onPurchase;
  final PaywallLinks links;

  @override
  State<CapyFinEssai> createState() => _CapyFinEssaiState();
}

class _CapyFinEssaiState extends State<CapyFinEssai> {
  Future<void> _continue() async {
    final achete = await Navigator.of(context).push<bool>(capyRoute(
          (_) => CapyPaywall(
            onPurchase: widget.onPurchase,
            links: widget.links,
            lapsed: true,
            locked: widget.locked,
          ),
          venue: CapyVenue.bas,
        )) ??
        false;
    if (achete && mounted) Navigator.of(context).pop(true);
  }

  Widget _chiffre(int n, String texte) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 14.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22.0),
          ),
          child: Column(
            children: [
              Text('$n', style: capyTexte(24.0, FontWeight.w700)),
              Text(texte, style: capyTexte(13.0, FontWeight.w500, kCapyGris)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final serie = PhilSerie.instance.montree;
    return PopScope(
      canPop: !widget.locked,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: const Color(0xFF43A566),
          child: CapyCadre(
            builder: (context, m) {
              final y = m.haut + m.utile * 0.36;
              return Stack(
                children: [
                  Positioned(
                    left: 80.0,
                    top: y - 250.0,
                    width: 230.0,
                    height: 281.0,
                    child: const Phil(
                        humeur: PhilHumeur.triste, label: 'Phil’ est triste'),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: y,
                    bottom: 0.0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(24.0, 26.0, 24.0, 0.0),
                      decoration: const BoxDecoration(
                        color: _papier,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(36.0)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            widget.trialEnded
                                ? 'Ton essai gratuit est terminé'
                                : 'Ton abonnement Premium est terminé',
                            textAlign: TextAlign.center,
                            style: capyH1.copyWith(
                                fontSize: 24.0, letterSpacing: -0.3),
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.only(top: 8.0, bottom: 18.0),
                            child: Text(
                              'Tu avais commencé à prendre soin de toi. Ne '
                              't’arrête pas en si bon chemin.',
                              textAlign: TextAlign.center,
                              style: capyP.copyWith(color: kCapyGris),
                            ),
                          ),
                          Row(
                            children: [
                              _chiffre(serie, serie > 1 ? 'jours' : 'jour'),
                              const SizedBox(width: 10.0),
                              _chiffre(_compteur('affirmationsRead'), 'lues'),
                              const SizedBox(width: 10.0),
                              _chiffre(CarnetStore.instance.pagesKept, 'pages'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24.0,
                    right: 24.0,
                    bottom: 76.0 + m.bas,
                    child: CapyBouton('Continuer avec Phil’', onTap: _continue),
                  ),
                  if (!widget.locked)
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      bottom: 24.0 + m.bas,
                      child: Center(
                        child:
                            CapyLien('Rester en version gratuite', onTap: () {
                          paywallTrack('inApp.lapsed.closed');
                          Navigator.of(context).pop(false);
                        }),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Offre réduite encore en cours, au-dessus des offres de l'onboarding :
/// le temps qui reste, et un toucher pour la voir.
class CapyOffreReduite extends StatefulWidget {
  const CapyOffreReduite({
    super.key,
    required this.echeance,
    required this.reduction,
    required this.onTap,
  });

  final DateTime echeance;

  /// « -33 % », calculé sur les prix du store, ou null.
  final String? reduction;
  final VoidCallback onTap;

  @override
  State<CapyOffreReduite> createState() => _CapyOffreReduiteState();
}

class _CapyOffreReduiteState extends State<CapyOffreReduite> {
  late final Timer _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reste = widget.echeance.difference(DateTime.now()).inSeconds;
    if (reste <= 0) return const SizedBox.shrink();
    final temps = '${reste ~/ 60}:${(reste % 60).toString().padLeft(2, '0')}';
    return CapyLigne(
      onTap: widget.onTap,
      couleur: kCapyJaune,
      ombre: kCapyJauneOmbre,
      minHeight: 58.0,
      padding: const EdgeInsets.fromLTRB(18.0, 7.0, 12.0, 9.0),
      titre: widget.reduction == null
          ? 'Offre de bienvenue'
          : 'Offre de bienvenue : ${widget.reduction}',
      sous: 'Encore $temps',
      couleurSous: const Color(0xFF6D4A14),
      apres: const [CapySuite()],
    );
  }
}

/// « Dernière chance » de l'onboarding : Phil' surpris, revoir l'offre ou
/// non merci. Les textes sont ceux de l'app. Renvoie vrai pour « Revoir
/// l'offre ».
Future<bool> showCapyDerniereChance(BuildContext context,
        {required String texte}) async =>
    await showCapyBoite<bool>(
      context,
      fermable: false,
      builder: (context) => _DerniereChance(texte),
    ) ??
    false;

class _DerniereChance extends StatefulWidget {
  const _DerniereChance(this.texte);

  final String texte;

  @override
  State<_DerniereChance> createState() => _DerniereChanceState();
}

class _DerniereChanceState extends State<_DerniereChance> {
  final _phil = PhilController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _phil.geste('surpris');
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('DERNIÈRE CHANCE',
              style: capyTexte(13.0, FontWeight.w700, const Color(0xFFF2505F))
                  .copyWith(letterSpacing: 0.4)),
          const SizedBox(height: 4.0),
          SizedBox(
            width: 120.0,
            height: 147.0,
            child: Phil(
              controller: _phil,
              humeur: PhilHumeur.content,
              tenue: const PhilTenue(cou: 'noeud'),
              label: 'Phil’ surpris',
            ),
          ),
          const SizedBox(height: 14.0),
          Text('Ton offre vient d’expirer…',
              textAlign: TextAlign.center,
              style: capyH2.copyWith(fontSize: 22.0)),
          Padding(
            padding: const EdgeInsets.only(top: 7.0, bottom: 20.0),
            child: Text(widget.texte,
                textAlign: TextAlign.center,
                style: capyP.copyWith(color: kCapyGris)),
          ),
          CapyBouton('Revoir l’offre',
              onTap: () => Navigator.of(context).pop(true)),
          const SizedBox(height: 4.0),
          CapyLien('Non merci', onTap: () => Navigator.of(context).pop(false)),
        ],
      );
}
