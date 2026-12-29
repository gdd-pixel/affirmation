import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/delete_account.dart';
import '/backend/grammatical_gender.dart';
import '/backend/notification_settings.dart';
import '/backend/phil_serie.dart';
import '/carnet/carnet_store.dart';
import '/components/feedback_prompt.dart';
import '/components/onboarding_paywall.dart';
import '/custom_code/widget_status.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import '/flutter_flow/tester_mode.dart';
import '/index.dart';
import '/inscription/intro_story.dart';
import '/lecture/themes_page.dart';
import 'capy_donnees.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'mission_faite.dart';
import 'phil.dart';
import 'serie.dart';

/// Réglages du capybara (`prototype/reglages.js`) : la page des réglages, le
/// profil et la pratique du jour, avec les pièces communes aux autres pages
/// annexes (notifications, widgets, tutoriel).

const kReglagesVert = Color(0xFF43A566);
const kReglagesBleuVert = Color(0xFF3F8F86);
const _filet = Color(0xFFEEE9DF);
const _creme = Color(0xFFF1EDE4);

/// Résultats renvoyés par [showReglages] à la page principale.
const kReglagesRejouerIntro = 'replayIntro';
const kReglagesLire = 'pratique:affirmations';
const kReglagesRespirer = 'pratique:respirer';
const kReglagesEcrire = 'pratique:sommaire';
const kReglagesMot = 'pratique:mot';

bool get _premium => revenue_cat.activeEntitlementIds.contains('accespremium');

/// Page annexe (`page_`) : fond uni, titre blanc, bouton rond en haut à
/// gauche, contenu qui défile sous un dégradé.
class CapyPage extends StatelessWidget {
  const CapyPage({
    super.key,
    required this.titre,
    required this.enfants,
    this.fond = kReglagesVert,
    this.ferme = false,
    this.onRetour,
    this.controller,
    this.dessus = const [],
  });

  final String titre;
  final Color fond;
  final List<Widget> enfants;

  /// Une croix (écran monté du bas) au lieu de la flèche de retour.
  final bool ferme;
  final VoidCallback? onRetour;
  final ScrollController? controller;

  /// Par-dessus le contenu (effets), dans le repère de 390.
  final List<Widget> dessus;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: fond,
        child: CapyCadre(
          builder: (context, m) {
            final clavier = MediaQuery.viewInsetsOf(context).bottom;
            return Stack(
              children: [
                Positioned.fill(
                  child: SingleChildScrollView(
                    controller: controller,
                    padding: EdgeInsets.fromLTRB(
                        16.0, 92.0 + m.haut, 16.0, 40.0 + m.bas + clavier),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: enfants,
                    ),
                  ),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: 0.0,
                  height: 86.0 + m.haut,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [fond, fond, fond.withValues(alpha: 0.0)],
                          stops: [0.0, (m.haut + 67.0) / (m.haut + 86.0), 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 70.0,
                  right: 70.0,
                  top: 32.0 + m.haut,
                  child: IgnorePointer(
                    child: Semantics(
                      header: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(titre,
                            maxLines: 1,
                            style: capyH2.copyWith(color: Colors.white)),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16.0,
                  top: 22.0 + m.haut,
                  child: CapyRond(
                    ferme ? CapyTrait.ferme : CapyTrait.retour,
                    label: ferme ? 'Fermer' : 'Retour',
                    onTap: onRetour ?? () => Navigator.of(context).maybePop(),
                  ),
                ),
                ...dessus,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Carte blanche (`.carte`) : arrondi 26, relief doux.
class CapyCarte extends StatelessWidget {
  const CapyCarte({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26.0),
          boxShadow: const [
            BoxShadow(color: Color(0x211E321E), offset: Offset(0.0, 4.0)),
          ],
        ),
        child: child,
      );
}

/// Petit titre blanc entre deux blocs (`T_`).
class CapyTitreBloc extends StatelessWidget {
  const CapyTitreBloc(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8.0, 22.0, 8.0, 10.0),
        child:
            Text(texte, style: capyTexte(15.5, FontWeight.w600, Colors.white)),
      );
}

/// Interrupteur (`.inter`) : 58 × 34, vert quand il est allumé.
class CapyInter extends StatelessWidget {
  const CapyInter({
    super.key,
    required this.valeur,
    required this.onChange,
    required this.label,
  });

  final bool valeur;
  final ValueChanged<bool>? onChange;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: valeur,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChange == null
            ? null
            : () {
                PhilSons.tap();
                onChange!(!valeur);
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 58.0,
          height: 34.0,
          decoration: BoxDecoration(
            color: valeur ? kCapyVert : const Color(0xFFD8D3CA),
            borderRadius: BorderRadius.circular(17.0),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: kCapyRebond,
            alignment: valeur ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 26.0,
              height: 26.0,
              margin: const EdgeInsets.symmetric(horizontal: 4.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x1F000000), offset: Offset(0.0, 2.0)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne d'une carte : un libellé et, à droite, ce qu'on veut (62 de haut).
class CapyRang extends StatelessWidget {
  const CapyRang(this.texte,
      {super.key, required this.apres, this.taille = 15.8});

  final String texte;
  final Widget apres;
  final double taille;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 62.0,
        child: Row(
          children: [
            Expanded(
              child: Text(texte,
                  maxLines: 2,
                  style: capyTexte(taille, FontWeight.w600, kCapyInk, 1.2)),
            ),
            apres,
          ],
        ),
      );
}

/// Trait entre deux rangs d'une carte.
class CapyFilet extends StatelessWidget {
  const CapyFilet({super.key});

  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 1.5, child: ColoredBox(color: _filet));
}

/// Case cochée ou vide au bout d'une ligne (30, arrondi 11).
class CapyCase extends StatelessWidget {
  const CapyCase(this.cochee, {super.key});

  final bool cochee;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 30.0,
        height: 30.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cochee ? kCapyVert : _creme,
          borderRadius: BorderRadius.circular(11.0),
        ),
        child: cochee
            ? const CapyPicto(CapyTrait.coche,
                taille: 19.0, couleur: Colors.white, epais: 4.0)
            : null,
      );
}

/// Tuile d'une ligne des réglages (46, penchée).
Widget capyTuileIcone(String icone) =>
    CapyTuile(capyIcone(icone), taille: 46.0);

/// Ouvre un écran annexe par la droite.
Future<T?> ouvrePageCapy<T>(BuildContext context, WidgetBuilder builder,
        {CapyVenue venue = CapyVenue.droite}) =>
    Navigator.of(context, rootNavigator: true)
        .push<T>(capyRoute<T>(builder, venue: venue));

/// Ouvre les réglages (ils montent du bas). Renvoie ce que la page
/// principale doit faire ensuite ([kReglagesLire]…), ou null.
Future<String?> showReglages(BuildContext context) =>
    ouvrePageCapy<String>(context, (_) => const ReglagesEcran(),
        venue: CapyVenue.bas);

class ReglagesEcran extends StatefulWidget {
  const ReglagesEcran({super.key});

  @override
  State<ReglagesEcran> createState() => _ReglagesEcranState();
}

class _ReglagesEcranState extends State<ReglagesEcran>
    with WidgetsBindingObserver {
  NotificationSettings? _notifs;
  bool? _widget;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    logFirebaseEvent('screen_view', parameters: {'screen_name': 'reglages'});
    unawaited(PhilSerie.instance.metAJour());
    _charge();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _charge();
  }

  Future<void> _charge() async {
    try {
      final n = await loadNotificationSettings();
      if (mounted) setState(() => _notifs = n);
    } catch (_) {}
    final w = await isAffirmationWidgetInstalled();
    if (mounted) setState(() => _widget = w);
  }

  Future<void> _ouvre(Widget ecran) async {
    await ouvrePageCapy<void>(context, (_) => ecran);
    if (mounted) await _charge();
  }

  Future<void> _premiumTap() async {
    await showPremiumPaywall(context, from: 'reglages');
    if (mounted) setState(() {});
  }

  Future<void> _pratique() async {
    final suite = await ouvrePageCapy<String>(
        context, (_) => const PratiqueDuJourEcran());
    if (suite != null && mounted) Navigator.of(context).pop(suite);
  }

  /// « Supprimer mon compte » : après confirmation, efface les données et
  /// le compte, puis revient à l'accueil de l'onboarding (logique gardée).
  Future<void> _supprime() async {
    final ok = await capyDemande(
      context,
      titre: 'Supprimer ton compte ?',
      texte: 'Tes affirmations, ton carnet, ta série et les affaires de '
          'Phil’ seront effacés pour toujours.\n\nTon abonnement n’est pas '
          'résilié automatiquement : gère-le dans '
          '${isiOS ? 'les réglages de ton compte Apple' : 'Google Play'}.',
      oui: 'Supprimer',
      non: 'Garder mon compte',
    );
    if (!ok || !mounted) return;
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    router.prepareAuthEvent();
    final resultat = await deleteAccount();
    if (!mounted) return;
    if (resultat == DeleteAccountResult.deleted) {
      navigator.pop();
      router.goNamed(InscriptionWidget.routeName);
      return;
    }
    await capyDemande(
      context,
      titre: 'Suppression impossible',
      texte: resultat == DeleteAccountResult.needsSignIn
          ? 'Pour ta sécurité, reconnecte-toi à ton compte puis réessaie.'
          : 'Vérifie ta connexion internet et réessaie.',
      oui: 'OK',
      non: 'Fermer',
    );
  }

  // --- Outils de test (jamais dans une version publiée) ---

  Future<void> _recommenceOnboarding() async {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.prepareAuthEvent();
    await authManager.signOut();
    router.goNamed(InscriptionWidget.routeName);
  }

  void _introAnimee() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) =>
          PhilIntroStory(onStart: () => Navigator.of(context).pop()),
    ));
  }

  Widget _outil(String texte, VoidCallback onTap) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            PhilSons.tap();
            onTap();
          },
          child: Container(
            height: 46.0,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(17.0),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(texte,
                  maxLines: 1,
                  style: capyTexte(14.0, FontWeight.w600, Colors.white)),
            ),
          ),
        ),
      );

  Widget _lienBlanc(String texte, VoidCallback onTap,
          {bool souligne = false}) =>
      Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            PhilSons.tap();
            onTap();
          },
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
            child: Text(
              texte,
              style: capyTexte(15.0, FontWeight.w500, Colors.white).copyWith(
                decoration:
                    souligne ? TextDecoration.underline : TextDecoration.none,
                decorationColor: Colors.white,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final notifs = _notifs;
    return CapyPage(
      titre: 'Réglages',
      ferme: true,
      enfants: [
        ListenableBuilder(
          listenable: PhilSerie.instance,
          builder: (context, _) {
            final serie = PhilSerie.instance;
            final n = serie.montree, record = serie.etat.record;
            return CapyRelief(
              onTap: () => showSerie(context),
              label: '$n jour${n > 1 ? 's' : ''} avec Phil’, voir ta série',
              rayon: 26.0,
              creux: 4.0,
              ombre: const Color(0x211E321E),
              padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Image.asset(capyIcone('haut_flamme'),
                          width: 58.0, height: 58.0),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$n jour${n > 1 ? 's' : ''} avec Phil’',
                                style: capyTexte(19.0, FontWeight.w700)),
                            Text(
                                'Ton record : $record '
                                'jour${record > 1 ? 's' : ''}',
                                style: capyTexte(
                                    14.5, FontWeight.w500, kCapyGris, 1.42)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14.0),
                  const SemaineSerie(),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16.0),
        if (!_premium) ...[
          CapyLigne(
            onTap: _premiumTap,
            couleur: kCapyJaune,
            ombre: kCapyJauneOmbre,
            creux: 5.0,
            avant: Transform.rotate(
              angle: -5.0 * 3.14159265 / 180.0,
              child: Container(
                width: 46.0,
                height: 46.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15.0)),
                child: const CapyCouronne(taille: 30.0),
              ),
            ),
            titre: 'Passer à Premium',
            sous: 'Tout débloquer',
            couleurSous: const Color(0xFF6D4A14),
            apres: const [CapySuite()],
          ),
          const SizedBox(height: 11.0),
        ],
        AuthUserStreamWidget(
          builder: (context) {
            final prenom = currentUserDocument?.displayName ?? '';
            return CapyLigne(
              onTap: () => _ouvre(const ProfilEcran()),
              avant: CapyTuile(capyImg('visage_content'), taille: 46.0),
              titre: prenom.isEmpty ? 'Mon profil' : prenom,
              sous: 'Prénom, accords',
              apres: const [CapySuite()],
            );
          },
        ),
        const SizedBox(height: 11.0),
        CapyLigne(
          onTap: () => _ouvre(const NotifpageWidget()),
          avant: capyTuileIcone('reglage_notifications'),
          titre: 'Notifications',
          sous: notifs == null
              ? null
              : notifs.enabled
                  ? '${notifs.dailyCount} par jour'
                  : 'Désactivées',
          apres: const [CapySuite()],
        ),
        const SizedBox(height: 11.0),
        CapyLigne(
          onTap: () => openThemes(context),
          avant: capyTuileIcone('reglage_themes'),
          titre: 'Thèmes',
          apres: const [CapySuite()],
        ),
        if (hasHomeWidget) ...[
          const SizedBox(height: 11.0),
          CapyLigne(
            onTap: () => _ouvre(const WidgetsPageWidget()),
            avant: capyTuileIcone('reglage_widgets'),
            titre: 'Widgets',
            sous: _widget == null
                ? null
                : _widget!
                    ? 'Installé'
                    : 'Pas encore installé',
            apres: const [CapySuite()],
          ),
        ],
        const SizedBox(height: 11.0),
        CapyLigne(
          onTap: _pratique,
          avant: capyTuileIcone('reglage_pratique'),
          titre: 'Pratique du jour',
          apres: const [CapySuite()],
        ),
        const SizedBox(height: 11.0),
        CapyLigne(
          onTap: () => FeedbackPrompt.show(context, source: 'profile'),
          avant: capyTuileIcone('reglage_avis'),
          titre: 'Donner mon avis',
          apres: const [CapySuite()],
        ),
        const CapyTitreBloc('Dans l’app'),
        CapyCarte(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: Column(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: PhilSons.sons,
                builder: (context, v, _) => CapyRang('Sons',
                    apres: CapyInter(
                        valeur: v,
                        label: 'Sons',
                        onChange: (v) => PhilSons.regle(son: v))),
              ),
              const CapyFilet(),
              ValueListenableBuilder<bool>(
                valueListenable: PhilSons.vibrations,
                builder: (context, v, _) => CapyRang('Vibrations',
                    apres: CapyInter(
                        valeur: v,
                        label: 'Vibrations',
                        onChange: (v) => PhilSons.regle(vibration: v))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20.0),
        Center(child: _lienBlanc('Conditions générales', openPaywallTerms)),
        Center(
            child:
                _lienBlanc('Politique de confidentialité', openPaywallPrivacy)),
        Center(
            child:
                _lienBlanc('Supprimer mon compte', _supprime, souligne: true)),
        if (kTesterTools) ...[
          const CapyTitreBloc('Outils de test, cachés dans la vraie app'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9.0,
            crossAxisSpacing: 9.0,
            childAspectRatio: 174.5 / 46.0,
            children: [
              _outil('Introduction animée', _introAnimee),
              _outil('Rejouer la 1re visite',
                  () => Navigator.of(context).pop(kReglagesRejouerIntro)),
              _outil('Refaire l’onboarding', _recommenceOnboarding),
              _outil(
                'Voir « Essai terminé »',
                () => showPaywallScreen(context,
                    buildPremiumPaywall(from: 'tester', forceLapsed: true)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Mon profil

/// Compteur de `users.stats.content` (0 s'il n'existe pas encore).
int _compteur(String nom) {
  final stats = currentUserDocument?.snapshotData['stats'];
  final contenu = stats is Map ? stats['content'] : null;
  final v = contenu is Map ? contenu[nom] : null;
  return v is num ? v.toInt() : 0;
}

class ProfilEcran extends StatefulWidget {
  const ProfilEcran({super.key});

  @override
  State<ProfilEcran> createState() => _ProfilEcranState();
}

class _ProfilEcranState extends State<ProfilEcran> {
  final _phil = PhilController();
  late final TextEditingController _prenom;
  Timer? _garde;
  late String _genre;

  static const _genres = [
    (kGenderFemale, 'Féminin'),
    (kGenderMale, 'Masculin'),
    (kGenderOther, 'Les deux'),
  ];

  @override
  void initState() {
    super.initState();
    _prenom =
        TextEditingController(text: currentUserDocument?.displayName ?? '');
    final g = userGenre;
    _genre = g == kGenderFemale || g == kGenderMale ? g! : kGenderOther;
  }

  @override
  void dispose() {
    if (_garde?.isActive ?? false) {
      _garde!.cancel();
      _ecritPrenom();
    }
    _prenom.dispose();
    super.dispose();
  }

  void _ecritPrenom() {
    final ref = currentUserReference;
    if (ref == null) return;
    unawaited(
        ref.update(createUsersRecordData(displayName: _prenom.text.trim())));
  }

  void _prenomChange(String _) {
    _garde?.cancel();
    _garde = Timer(const Duration(milliseconds: 700), _ecritPrenom);
  }

  void _choisit(String genre) {
    if (genre == _genre) return;
    PhilSons.tap();
    setState(() => _genre = genre);
    setOnboardingGender(genre);
    final ref = currentUserReference;
    if (ref != null) unawaited(ref.update({'genre': genre}));
    _phil.geste('oui');
  }

  Widget _chiffre(int n, String texte) => Expanded(
        child: CapyCarte(
          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 14.0),
          child: Column(
            children: [
              Text('$n', style: capyTexte(23.0, FontWeight.w700)),
              const SizedBox(height: 3.0),
              Text(texte,
                  textAlign: TextAlign.center,
                  style:
                      capyTexte(12.5, FontWeight.w500, kCapyGris, 15.0 / 12.5)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return CapyPage(
      titre: 'Mon profil',
      enfants: [
        Center(
          child: SizedBox(
            width: 150.0,
            height: 183.0,
            child: Phil(
              controller: _phil,
              humeur: PhilHumeur.content,
              tenue: tenueDePhil,
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        CapyCarte(
          padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ton prénom',
                  style: capyTexte(14.5, FontWeight.w600, kCapyGris)),
              SizedBox(
                height: 44.0,
                child: TextField(
                  controller: _prenom,
                  onChanged: _prenomChange,
                  maxLength: 20,
                  textCapitalization: TextCapitalization.words,
                  cursorColor: kCapyInk,
                  style: capyTexte(20.0, FontWeight.w600),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    counterText: '',
                    contentPadding: const EdgeInsets.only(top: 10.0),
                    hintText: 'Ton prénom',
                    hintStyle: capyTexte(
                        20.0, FontWeight.w600, const Color(0xFFB9B1A6)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12.0),
        CapyCarte(
          padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Phil’ te parle au',
                  style: capyTexte(14.5, FontWeight.w600, kCapyGris)),
              const SizedBox(height: 12.0),
              Row(
                children: [
                  for (final (i, g) in _genres.indexed) ...[
                    if (i > 0) const SizedBox(width: 8.0),
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: _genre == g.$1,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _choisit(g.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            height: 46.0,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _genre == g.$1 ? kCapyJaune : _creme,
                              borderRadius: BorderRadius.circular(17.0),
                            ),
                            child: Text(g.$2,
                                style: capyTexte(14.5, FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14.0),
              Text(
                '«\u00a0${accordCapy('Je suis {fier|fière} et '
                    '{heureux|heureuse}.', genre: _genre)}\u00a0»',
                style: capyTexte(14.5, FontWeight.w500, kCapyGris, 1.42),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12.0),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _chiffre(_compteur('affirmationsRead'), 'affirmations lues'),
              const SizedBox(width: 10.0),
              _chiffre(_compteur('breathingMinutes'), 'minutes à respirer'),
              const SizedBox(width: 10.0),
              _chiffre(CarnetStore.instance.pagesKept, 'pages écrites'),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pratique du jour

/// « Dix minutes pour toi » : lire, respirer, écrire, un mot de Phil'. La
/// ligne touchée est renvoyée à la page principale, qui ouvre l'onglet.
class PratiqueDuJourEcran extends StatelessWidget {
  const PratiqueDuJourEcran({super.key});

  static const _lignes = [
    (
      kReglagesLire,
      'mission_readAffirmations',
      'Lire quelques affirmations',
      '2 minutes'
    ),
    (
      kReglagesRespirer,
      'mission_breathing',
      'Respirer avec Phil’',
      '1 à 5 minutes'
    ),
    (kReglagesEcrire, 'mission_manifestations', 'Écrire une page', '3 minutes'),
    (kReglagesMot, 'mission_lesson', 'Un mot de Phil’', '1 minute'),
  ];

  @override
  Widget build(BuildContext context) {
    final reste = JourneeDePhil.total - JourneeDePhil.faites;
    return CapyPage(
      titre: 'Pratique du jour',
      enfants: [
        Transform.translate(
          offset: const Offset(0.0, -10.0),
          child: Center(
            child: SizedBox(
              width: 150.0,
              height: 172.0,
              child: OverflowBox(
                maxHeight: 183.0,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 150.0,
                  height: 183.0,
                  child: Phil(
                    humeur: JourneeDePhil.humeur(),
                    tenue: tenueDePhil,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4.0, bottom: 6.0),
          child: Text(
            reste > 0 ? 'Dix minutes pour toi' : 'Tout est fait aujourd’hui',
            textAlign: TextAlign.center,
            style: capyH1.copyWith(color: Colors.white, fontSize: 23.0),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 18.0),
          child: Text(
            reste > 0
                ? 'Lis, respire, écris. Dans l’ordre que tu veux.'
                : 'Tu peux recommencer, juste pour le plaisir.',
            textAlign: TextAlign.center,
            style: capyP.copyWith(color: Colors.white),
          ),
        ),
        for (final (i, l) in _lignes.indexed) ...[
          if (i > 0) const SizedBox(height: 11.0),
          CapyLigne(
            onTap: () => Navigator.of(context).pop(l.$1),
            avant: capyTuileIcone(l.$2),
            titre: l.$3,
            sous: l.$4,
            apres: const [CapySuite()],
          ),
        ],
      ],
    );
  }
}
