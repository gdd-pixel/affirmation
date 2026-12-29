import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/backend/phil_coins.dart';
import '/backend/phil_prix.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/home_chrome_v2.dart'
    show HomeNavItem, markShopSeen;
import '/components/accueil_v2/home_v2_style.dart' show HomeDecor;
import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import 'capy_donnees.dart';
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'maison.dart';
import 'phil.dart';

/// La boutique du capybara (`prototype/boutique.js`) : l'étal de Marcelle
/// (vêtements) et celui de Gus (maison : lieux et meubles), l'essayage, et
/// la fiche d'un lieu. Les prix sont dans `lib/backend/phil_prix.dart`.
///
/// Rien ne change dans les données : les pièces ([PhilCoins]) et les achats
/// ([PhilShop]) restent ceux de l'app, sur le téléphone et dans Firestore.

const _etal = 'assets/images/boutique/etal';
const _vertEtat = Color(0xFF2F8F55);
final _hasard = math.Random();

String _auHasard(List<String> l) => l[_hasard.nextInt(l.length)];

// --- Catalogue ---

/// Un vêtement de la boutique.
@immutable
class CapyArticle {
  const CapyArticle(this.emplacement, this.id, this.nom);

  final String emplacement, id, nom;

  int get prix => PhilPrix.vetement(emplacement, id);
  String get image => capyImg('b_${emplacement}_$id');
  (String, String) get cle => (emplacement, id);
}

/// Une tenue complète : plusieurs vêtements, moins chers ensemble.
@immutable
class CapyTenueComplete {
  const CapyTenueComplete(this.id, this.nom, this.pieces);

  final String id, nom;
  final List<(String, String)> pieces;

  String get image => capyImg('b_tenue_$id');

  /// Prix de ce qu'il reste à acheter, avec la remise.
  int get prix =>
      PhilPrix.tenue(pieces.where((p) => !possedeArticle(p.$1, p.$2)));

  /// Prix des vêtements achetés un par un.
  int get plein => pieces.fold(0, (s, p) => s + PhilPrix.vetement(p.$1, p.$2));
}

/// Rayons des vêtements, dans l'ordre de l'étal (`NOMC`).
const kRayonsVetements = <String, String>{
  'chapeau': 'Sur la tête',
  'lunettes': 'Lunettes',
  'haut': 'Pulls',
  'cou': 'Autour du cou',
  'dos': 'Dans le dos',
};

/// Rayons des meubles, dans l'ordre de l'étal (`NOMM`).
const kRayonsMeubles = <String, String>{
  'lit': 'Lits',
  'tapis': 'Tapis',
  'mur': 'Au mur',
  'coin': 'Dans le coin',
  'plafond': 'Au plafond',
};

/// Couleurs des pastilles d'un meuble.
const kCouleursMeubles = <String, Color>{
  'bleu': Color(0xFF5B8BC9),
  'rouge': Color(0xFFE3594F),
  'vert': Color(0xFF4A9F73),
  'rose': Color(0xFFF39BB4),
  'violet': Color(0xFFA78AD8),
  'jaune': Color(0xFFFFCF4D),
  'corail': Color(0xFFF0805F),
  'creme': Color(0xFFF0DFC0),
  'noir': Color(0xFF454C57),
  'bois': Color(0xFFA96C3C),
  'orange': Color(0xFFEE8A55),
};

/// Le catalogue des vêtements, lu dans `phil_app.json` (`articles`,
/// `tenues`).
abstract final class CapyCatalogue {
  /// Les vêtements d'un rayon, du moins cher au plus cher.
  static List<CapyArticle> rayon(String emplacement) {
    final articles = (PhilApp.j['articles'] as Map?)?[emplacement] as Map?;
    final liste = [
      for (final e in (articles ?? const {}).entries)
        CapyArticle(emplacement, '${e.key}', '${(e.value as List).first}'),
    ];
    final rang = {for (final (i, a) in liste.indexed) a.id: i};
    return liste
      ..sort((a, b) => a.prix != b.prix
          ? a.prix.compareTo(b.prix)
          : rang[a.id]!.compareTo(rang[b.id]!));
  }

  static CapyArticle? article(String emplacement, String id) {
    final v = ((PhilApp.j['articles'] as Map?)?[emplacement] as Map?)?[id];
    return v is List ? CapyArticle(emplacement, id, '${v.first}') : null;
  }

  static List<CapyTenueComplete> get tenues => [
        for (final t in PhilApp.j['tenues'] as List? ?? const [])
          if (t is List && t.length >= 3)
            CapyTenueComplete('${t[0]}', '${t[1]}', [
              for (final p in t[2] as List) ('${(p as List)[0]}', '${p[1]}'),
            ]),
      ];

  static CapyTenueComplete? tenue(String id) =>
      tenues.where((t) => t.id == id).firstOrNull;

  /// Les meubles d'un rayon, du moins cher au plus cher.
  static List<ShopItem> meubles(String emplacement) {
    final liste = [
      for (final m in PhilShop.instance.catalog?.meubles ?? const <ShopItem>[])
        if (m.emplacement == emplacement) m,
    ];
    final rang = {for (final (i, m) in liste.indexed) m.id: i};
    return liste
      ..sort((a, b) => prixMeuble(a) != prixMeuble(b)
          ? prixMeuble(a).compareTo(prixMeuble(b))
          : rang[a.id]!.compareTo(rang[b.id]!));
  }

  static int prixMeuble(ShopItem m) => PhilPrix.meubles[m.id] ?? m.prix;

  static int prixLieu(HomeDecor lieu) => PhilPrix.lieux[lieu.name] ?? 0;
}

// --- Ouverture ---

/// Ouvre la boutique par-dessus l'app (fondu). Renvoie vrai quand il faut
/// montrer l'accueil : un achat vient d'y être envoyé ([arriveeMaison]).
Future<bool> ouvreBoutique(
  BuildContext context, {
  bool maison = false,
  bool Function()? premium,
  Future<void> Function()? onPremium,
}) async {
  markShopSeen();
  final r = await Navigator.of(context, rootNavigator: true).push<bool>(
    capyRoute(
      (_) => CapyBoutique(
        maison: maison,
        premium: premium ??
            () => revenue_cat.activeEntitlementIds.contains('accespremium'),
        onPremium: onPremium ??
            () async {
              await showPremiumPaywall(context, from: 'boutique');
            },
      ),
      venue: CapyVenue.fondu,
    ),
  );
  return r ?? false;
}

/// Sortie d'un essayage : vers la boutique (il glisse), ou vers l'accueil
/// (fondu, avec la boutique dessous).
class _Sortie {
  bool fondu = false;
}

Route<MaisonArrivee> _routeEssayage(WidgetBuilder builder, _Sortie sortie) {
  return PageRouteBuilder<MaisonArrivee>(
    transitionDuration: const Duration(milliseconds: 360),
    reverseTransitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (context, _, __) => builder(context),
    transitionsBuilder: (context, animation, _, child) {
      if (sortie.fondu || MediaQuery.disableAnimationsOf(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      return SlideTransition(
        position: Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
            .animate(CurvedAnimation(
          parent: animation,
          curve: const Cubic(0.2, 0.85, 0.3, 1.0),
          reverseCurve: const Cubic(0.4, 0.1, 0.6, 1.0).flipped,
        )),
        child: child,
      );
    },
  );
}

// --- L'étal ---

class CapyBoutique extends StatefulWidget {
  const CapyBoutique({
    super.key,
    this.maison = false,
    required this.premium,
    required this.onPremium,
  });

  /// Ouvre sur l'onglet Maison (sinon le dernier vu, Vêtements au départ).
  final bool maison;
  final bool Function() premium;
  final Future<void> Function() onPremium;

  @override
  State<CapyBoutique> createState() => _CapyBoutiqueState();
}

class _CapyBoutiqueState extends State<CapyBoutique> {
  /// Dernier onglet vu, gardé tant que l'app est ouverte (`S.vues.ong`).
  static bool _dernierMaison = false;

  final _marchand = PhilController();
  final _defiles = {false: ScrollController(), true: ScrollController()};
  final _timers = <Timer>[];
  late bool _maison = widget.maison || _dernierMaison;
  String _bulle = '';
  int _bulleId = 0;
  bool _barre = false;

  static const _bonjour = {
    false: ['Entre, entre !', 'Tout est fait main.', 'Un petit essayage ?'],
    true: [
      'Salut ! Fais comme chez toi.',
      'Du bois, du vrai !',
      'Je livre, je monte.',
    ],
  };
  static const _touche = {
    false: [
      'Hihi, coquin !',
      'Regarde cette laine !',
      'Le rayé, c’est toujours chic.',
    ],
    true: [
      'Pas touche au marteau !',
      'Un tapis, ça change tout.',
      'Mesure deux fois, coupe une fois.',
    ],
  };

  String get _voix => _maison ? 'voix_gus' : 'voix_marcelle';

  @override
  void initState() {
    super.initState();
    unawaited(PhilCoins.instance.load());
    unawaited(PhilShop.instance.load());
    unawaited(PhilApp.charge().then((_) {
      if (mounted) setState(() {});
    }));
    PhilSons.prepare(const [
      'onglet',
      'voix_marcelle',
      'voix_gus',
      'achat',
      'refus',
      'essayage',
      'couleur',
      'pop',
    ]);
    for (final c in _defiles.values) {
      c.addListener(_defile);
    }
    _accueille();
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    for (final c in _defiles.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _plusTard(int ms, VoidCallback f) {
    _timers.add(Timer(Duration(milliseconds: ms), () {
      if (mounted) f();
    }));
  }

  void _defile() {
    final c = _defiles[_maison]!;
    final barre = c.hasClients && c.offset > 150.0;
    if (barre != _barre) setState(() => _barre = barre);
  }

  /// Le marchand dit [texte] : sa bouche bouge 0,9 s.
  void _dit(String texte) {
    setState(() {
      _bulle = accordCapy(texte);
      _bulleId++;
    });
    _marchand.met('parle', true);
    _plusTard(900, () => _marchand.met('parle', false));
  }

  void _accueille() {
    // Content. Dans `marchands.riv`, les humeurs ont les numéros de Phil'
    // (0 triste, 2 content, 3 joyeux), et non ceux de la fiche : avec le 0
    // du prototype, le marchand a la larme à l'œil (journal, « Pour Studio »).
    _marchand.met('humeur', PhilHumeur.content.index);
    _bulle = accordCapy(_auHasard(_bonjour[_maison]!));
    _bulleId++;
    _marchand.met('parle', true);
    _plusTard(900, () => _marchand.met('parle', false));
    final maison = _maison;
    _plusTard(450, () {
      if (maison != _maison) return;
      _marchand.geste(PhilGeste.coucou);
      PhilSons.joue(_voix, 0.3);
    });
  }

  void _toucheMarchand() {
    _marchand.geste(
        _auHasard(const [PhilGeste.oui, PhilGeste.coucou, PhilGeste.joie]));
    PhilSons.joue(_voix, 0.35);
    _dit(_auHasard(_touche[_maison]!));
  }

  void _onglet(bool maison) {
    if (maison == _maison) return;
    PhilSons.joue('onglet', 0.4);
    PhilSons.vib(const [8]);
    setState(() {
      _maison = _dernierMaison = maison;
      _barre = false;
    });
    _accueille();
    WidgetsBinding.instance.addPostFrameCallback((_) => _defile());
  }

  Future<void> _essaie(Widget Function(_Sortie sortie) ecran) async {
    PhilSons.tap();
    final sortie = _Sortie();
    final arrivee = await Navigator.of(context)
        .push(_routeEssayage((_) => ecran(sortie), sortie));
    if (arrivee == null || !mounted) return;
    // L'essayage et la boutique s'effacent ensemble : l'accueil apparaît.
    arriveeMaison.value = arrivee;
    Navigator.of(context).pop(true);
  }

  Future<void> _ficheLieu(HomeDecor lieu) async {
    PhilSons.tap();
    final emmenage = await showCapyFeuille<bool>(context,
        builder: (context) => _FicheLieu(lieu));
    if (emmenage != true || !mounted) return;
    _plusTard(200, () {
      arriveeMaison.value = const MaisonArrivee(nouveau: true);
      Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final maison = _maison;
    final fond = maison ? const Color(0xFF3F8F86) : const Color(0xFF43A566);
    final fond2 = maison ? const Color(0xFF2F776F) : const Color(0xFF348A53);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: fond,
        child: ListenableBuilder(
          listenable: PhilShop.instance,
          builder: (context, _) => CapyCadre(
            builder: (context, m) => Stack(
              children: [
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: 0.0,
                  bottom: 78.0 + m.bas,
                  child: SingleChildScrollView(
                    key: ValueKey(maison),
                    controller: _defiles[maison],
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _etalage(m, maison),
                        if (!widget.premium())
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                                16.0, 14.0, 16.0, 0.0),
                            child: _LignePremium(onTap: () async {
                              await widget.onPremium();
                              if (mounted) setState(() {});
                            }),
                          ),
                        if (maison)
                          ..._rayonsMaison()
                        else
                          ..._rayonsVetements(),
                        const SizedBox(height: 30.0),
                      ],
                    ),
                  ),
                ),
                // Sous le bouton retour, quand l'étal a défilé.
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: 0.0,
                  height: 84.0 + m.haut,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _barre ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: fond,
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x14000000),
                                offset: Offset(0.0, 3.0)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16.0,
                  top: 20.0 + m.haut,
                  child: CapyRond(CapyTrait.retour,
                      label: 'Retour',
                      onTap: () => Navigator.of(context).pop(false)),
                ),
                Positioned(
                  right: 16.0,
                  top: 20.0 + m.haut,
                  child: const CapyPastille.pieces(),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  height: 78.0 + m.bas,
                  child: ColoredBox(
                    color: fond2,
                    child: Padding(
                      padding:
                          EdgeInsets.fromLTRB(70.0, 5.0, 70.0, 7.0 + m.bas),
                      child: Row(
                        children: [
                          Expanded(
                            child: HomeNavItem(
                              icone: 'onglet_vetements',
                              label: 'Vêtements',
                              selected: !maison,
                              onTap: () => _onglet(false),
                            ),
                          ),
                          Expanded(
                            child: HomeNavItem(
                              icone: 'onglet_maison',
                              label: 'Maison',
                              selected: maison,
                              onTap: () => _onglet(true),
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
        ),
      ),
    );
  }

  /// L'étal : le fond, le marchand, le comptoir devant lui, l'auvent, et sa
  /// bulle. Descendu sous la barre d'état, que l'auvent recouvre.
  Widget _etalage(CapyMesures m, bool maison) {
    final cle = maison ? 'meubles' : 'vetements';
    final h0 = m.haut;
    Widget image(String nom) => Image.asset('$_etal/$nom.webp',
        fit: BoxFit.fill,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium);
    return SizedBox(
      width: 390.0,
      height: 226.0 + h0,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0.0,
              top: h0 - 30.0,
              width: 390.0,
              height: 270.0,
              child: image('${cle}_fond'),
            ),
            Positioned(
              left: -14.0,
              top: h0 + 22.0,
              width: 220.0,
              height: 200.0,
              child: ClipRect(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toucheMarchand,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 4.0,
                        top: -14.0,
                        width: 214.0,
                        height: 262.0,
                        child: Phil(
                          key: ValueKey(cle),
                          controller: _marchand,
                          fichier: 'marchands',
                          planche: maison ? 'Gus' : 'Marcelle',
                          label: maison ? 'Gus' : 'Marcelle',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0.0,
              bottom: maison ? -16.0 : -4.0,
              width: 390.0,
              height: maison ? 88.0 : 123.0,
              child: IgnorePointer(
                child: image(
                    maison ? 'meubles_comptoir_clou' : 'vetements_comptoir'),
              ),
            ),
            Positioned(
              left: 0.0,
              top: h0 - 74.0,
              width: 390.0,
              height: 166.0,
              child: IgnorePointer(child: image('${cle}_auvent')),
            ),
            // Au-dessus de l'auvent, sous la barre d'état.
            if (h0 > 74.0)
              Positioned(
                left: 0.0,
                top: 0.0,
                width: 390.0,
                height: h0 - 73.0,
                child: const ColoredBox(color: Colors.white),
              ),
            Positioned(
              left: 270.0 - 140.0,
              top: h0 + 102.0,
              width: 280.0,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: CapyEntree.pop(
                    key: ValueKey('$cle-$_bulleId'),
                    child: CapyBulle(_bulle,
                        maxWidth: 178.0, queue: CapyQueue.gauche),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _rayon(String titre, List<Widget> cartes,
      {double ecart = 11.0,
      EdgeInsets marge = const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0)}) {
    if (cartes.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 10.0),
        child: Text(titre,
            style: capyTexte(16.5, FontWeight.w700, Colors.white, 1.25)),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: marge,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, c) in cartes.indexed) ...[
              if (i > 0) SizedBox(width: ecart),
              c,
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _rayonsVetements() => [
        ..._rayon('Tenues complètes', [
          for (final t in CapyCatalogue.tenues)
            _CarteArticle(
              image: Image.asset(t.image, height: 98.0),
              nom: t.nom,
              prix: t.prix,
              etat: t.pieces.every((p) => porteArticleCapy(p.$1, p.$2))
                  ? 'Porté'
                  : t.pieces.every((p) => possedeArticle(p.$1, p.$2))
                      ? 'À toi'
                      : null,
              onTap: () => _essaie((s) => CapyEssayage.tenue(t, sortie: s)),
            ),
        ]),
        for (final r in kRayonsVetements.entries)
          ..._rayon(r.value, [
            for (final a in CapyCatalogue.rayon(r.key))
              _CarteArticle(
                image: Image.asset(a.image, height: 98.0),
                nom: a.nom,
                prix: a.prix,
                etat: porteArticleCapy(a.emplacement, a.id)
                    ? 'Porté'
                    : possedeArticle(a.emplacement, a.id)
                        ? 'À toi'
                        : null,
                onTap: () => _essaie((s) => CapyEssayage.article(a, sortie: s)),
              ),
          ]),
      ];

  List<Widget> _rayonsMaison() {
    final lieu = PhilShop.instance.state.lieu;
    return [
      ..._rayon(
        'Où vit Phil’',
        [
          for (final l in HomeDecor.values)
            _CarteLieu(
              lieu: l,
              etat: lieu == l.name
                  ? 'Il est ici'
                  : possedeLieu(l.name)
                      ? 'À toi'
                      : null,
              onTap: () => _ficheLieu(l),
            ),
        ],
        ecart: 12.0,
        marge: const EdgeInsets.fromLTRB(18.0, 4.0, 18.0, 12.0),
      ),
      for (final r in kRayonsMeubles.entries)
        ..._rayon(r.value + (r.key == 'lit' ? ', pour la cabane' : ''), [
          for (final meuble in CapyCatalogue.meubles(r.key))
            () {
              final mis = couleurInstallee(meuble.id, r.key);
              final couleur = meuble.color(mis ?? '') ?? meuble.couleurs.first;
              return _CarteArticle(
                image: Image.asset(couleur.vignette,
                    width: 96.0, height: 96.0, fit: BoxFit.contain),
                nom: meuble.nom,
                prix: CapyCatalogue.prixMeuble(meuble),
                etat: mis != null
                    ? 'Installé'
                    : possedeMeuble(meuble.id)
                        ? 'À toi'
                        : null,
                onTap: () =>
                    _essaie((s) => CapyEssayageMeuble(meuble, sortie: s)),
              );
            }(),
        ]),
    ];
  }
}

/// « Passe à Phil'O Premium » : ligne jaune, Phil' couronné qui dépasse.
class _LignePremium extends StatelessWidget {
  const _LignePremium({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CapyRelief(
      onTap: onTap,
      label: 'Passe à Phil’O Premium, tout débloquer pour toi',
      couleur: kCapyJaune,
      ombre: kCapyJauneOmbre,
      rayon: 25.0,
      creux: 5.0,
      width: 358.0,
      height: 74.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18.0, 7.0, 12.0, 0.0),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 9.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Passe à Phil’O Premium',
                          maxLines: 1, style: capyTexte(15.8, FontWeight.w600)),
                      const SizedBox(height: 2.0),
                      Text('Tout débloquer pour toi',
                          maxLines: 1,
                          style: capyTexte(
                              13.0, FontWeight.w500, const Color(0xFF6D4A14))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              // Phil' couronné : on n'en voit que le haut.
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: 80.0,
                  height: 66.0,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minHeight: 0.0,
                      maxHeight: 200.0,
                      child: Image.asset(capyImg('p_couronne'),
                          width: 78.0, alignment: Alignment.topLeft),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              const Padding(
                padding: EdgeInsets.only(bottom: 9.0),
                child: CapySuite(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La pièce plate, à côté d'un prix.
class _Piece extends StatelessWidget {
  const _Piece([this.taille = 21.0]);

  final double taille;

  @override
  Widget build(BuildContext context) => Image.asset(capyImg('piece_plate'),
      width: taille, height: taille, filterQuality: FilterQuality.medium);
}

/// Prix avec sa pièce, ou état en vert (« À toi », « Porté »).
class _PrixOuEtat extends StatelessWidget {
  const _PrixOuEtat({required this.prix, this.etat, this.hauteur = 24.0});

  final int prix;
  final String? etat;
  final double hauteur;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: hauteur,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(etat ?? '$prix',
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: capyTexte(14.5, FontWeight.w700,
                    etat != null ? _vertEtat : kCapyInk)),
            if (etat == null) ...[
              const SizedBox(width: 5.0),
              const _Piece(),
            ],
          ],
        ),
      );
}

BoxDecoration _carte(double rayon) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(rayon),
      boxShadow: const [
        BoxShadow(color: Color(0x33143223), offset: Offset(0.0, 4.0)),
      ],
    );

/// Carte d'un vêtement, d'une tenue ou d'un meuble : 112 de large.
class _CarteArticle extends StatelessWidget {
  const _CarteArticle({
    required this.image,
    required this.nom,
    required this.prix,
    required this.etat,
    required this.onTap,
  });

  final Widget image;
  final String nom;
  final int prix;
  final String? etat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$nom, ${etat ?? '$prix pièces'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 112.0,
          padding: const EdgeInsets.fromLTRB(6.0, 8.0, 6.0, 11.0),
          decoration: _carte(24.0),
          child: Column(
            children: [
              SizedBox(
                height: 98.0,
                child: ClipRect(child: Center(child: image)),
              ),
              Container(
                height: 32.0,
                margin: const EdgeInsets.only(top: 5.0, bottom: 4.0),
                alignment: Alignment.center,
                child: Text(nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: capyTexte(
                        13.2, FontWeight.w600, kCapyInk, 16.0 / 13.2)),
              ),
              _PrixOuEtat(prix: prix, etat: etat),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte d'un lieu : 124 de large, une vue du lieu en petit.
class _CarteLieu extends StatelessWidget {
  const _CarteLieu(
      {required this.lieu, required this.etat, required this.onTap});

  final HomeDecor lieu;
  final String? etat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final prix = CapyCatalogue.prixLieu(lieu);
    return Semantics(
      button: true,
      label: '${lieu.nom}, ${etat ?? '$prix pièces'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 124.0,
          padding: const EdgeInsets.fromLTRB(7.0, 7.0, 7.0, 11.0),
          decoration: _carte(24.0),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18.0),
                child: SizedBox(
                  width: 110.0,
                  height: 122.0,
                  child: _VueLieu(lieu,
                      echelle: 0.2821, dx: 0.0, dy: -18.0, fige: true),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8.0, bottom: 5.0),
                child: Text(lieu.nom,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: capyTexte(13.4, FontWeight.w600)),
              ),
              _PrixOuEtat(prix: prix, etat: etat, hauteur: 22.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un lieu vu à travers une fenêtre : le décor de 390 × 844 réduit, posé à
/// ([dx], [dy]). Avec [phil], il est dedans, à sa place de l'accueil.
class _VueLieu extends StatelessWidget {
  const _VueLieu(this.lieu,
      {required this.echelle,
      required this.dx,
      required this.dy,
      this.fige = false,
      this.phil = false});

  final HomeDecor lieu;
  final double echelle, dx, dy;
  final bool fige, phil;

  @override
  Widget build(BuildContext context) {
    final bain = lieu == HomeDecor.bain;
    return ColoredBox(
      color: lieu.ground,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: dx,
            top: dy,
            width: 390.0,
            height: 844.0,
            child: IgnorePointer(
              child: Transform.scale(
                scale: echelle,
                alignment: Alignment.topLeft,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                        child:
                            CapyLieu(decor: lieu, audessus: 70.0, fige: fige)),
                    if (phil)
                      Positioned(
                        left: 69.0,
                        top: bain ? 146.0 : 118.0,
                        width: 252.0,
                        height: 308.0,
                        child: ClipRect(
                          clipper: bain ? const _SansBas(82.0) : null,
                          child: Phil(
                            humeur: PhilHumeur.joyeux,
                            tenue: bain
                                ? const PhilTenue(chapeau: 'serviette')
                                : tenueDePhil,
                          ),
                        ),
                      ),
                    if (lieu.devant != null)
                      Positioned.fill(
                        child: Image.asset(lieu.devant!, fit: BoxFit.fill),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SansBas extends CustomClipper<Rect> {
  const _SansBas(this.bas);

  final double bas;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0.0, 0.0, size.width, size.height - bas);

  @override
  bool shouldReclip(_SansBas old) => old.bas != bas;
}

/// Un prix dans un grand bouton : « Acheter 200 » et la pièce.
Widget _avecPiece(String texte) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(texte,
            maxLines: 1, style: capyTexte(17.5, FontWeight.w700, kCapyInk)),
        const SizedBox(width: 8.0),
        const _Piece(26.0),
      ],
    );

// --- La fiche d'un lieu ---

class _FicheLieu extends StatefulWidget {
  const _FicheLieu(this.lieu);

  final HomeDecor lieu;

  @override
  State<_FicheLieu> createState() => _FicheLieuState();
}

class _FicheLieuState extends State<_FicheLieu> {
  final _bouton = GlobalKey<CapySecoueState>();
  bool _occupe = false;

  Future<void> _emmenage() async {
    if (_occupe) return;
    final lieu = widget.lieu;
    final prix = CapyCatalogue.prixLieu(lieu);
    final aMoi = possedeLieu(lieu.name);
    if (!aMoi && PhilCoins.instance.balance < prix) {
      return capyManque(context, prix, bouton: _bouton);
    }
    _occupe = true;
    if (aMoi) {
      await PhilShop.instance.setCapy(lieu: lieu.name);
    } else {
      final ok = await PhilShop.instance
          .buyCapy(prix: prix, owned: {cleLieu(lieu.name)}, lieu: lieu.name);
      if (!ok) {
        _occupe = false;
        if (mounted) capyManque(context, prix, bouton: _bouton);
        return;
      }
    }
    PhilSons.joue('achat', 0.5);
    PhilSons.vib(const [15, 40, 30]);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final lieu = widget.lieu;
    final ici = PhilShop.instance.state.lieu == lieu.name;
    final aMoi = possedeLieu(lieu.name);
    final prix = CapyCatalogue.prixLieu(lieu);
    final media = MediaQuery.of(context);
    final utile = media.size.height - media.padding.top - media.padding.bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(26.0),
          child: SizedBox(
            width: 342.0,
            height: math.min(330.0, utile - 300.0),
            child:
                _VueLieu(lieu, echelle: 0.93, dx: -10.0, dy: -46.0, phil: true),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 16.0, bottom: 14.0),
          child: Text(lieu.nom, textAlign: TextAlign.center, style: capyH2),
        ),
        CapySecoue(
          key: _bouton,
          child: CapyBouton(
            ici
                ? 'Phil’ vit ici'
                : aMoi
                    ? 'Emménager ici'
                    : 'Emménager pour $prix pièces',
            onTap: ici ? null : _emmenage,
            son: false,
            enfant: ici || aMoi ? null : _avecPiece('Emménager pour $prix'),
          ),
        ),
      ],
    );
  }
}

// --- L'essayage d'un vêtement ou d'une tenue ---

class CapyEssayage extends StatefulWidget {
  CapyEssayage.article(CapyArticle a, {super.key, _Sortie? sortie})
      : nom = a.nom,
        pieces = [a.cle],
        tenue = null,
        _sortie = sortie;

  CapyEssayage.tenue(CapyTenueComplete t, {super.key, _Sortie? sortie})
      : nom = t.nom,
        pieces = t.pieces,
        tenue = t,
        _sortie = sortie;

  final String nom;
  final List<(String, String)> pieces;
  final CapyTenueComplete? tenue;
  final _Sortie? _sortie;

  @override
  State<CapyEssayage> createState() => _CapyEssayageState();
}

class _CapyEssayageState extends State<CapyEssayage> {
  final _phil = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  final _bouton = GlobalKey<CapySecoueState>();
  final _timers = <Timer>[];
  bool _occupe = false;

  List<(String, String)> get _l => widget.pieces;
  bool get _aMoi => _l.every((p) => possedeArticle(p.$1, p.$2));
  bool get _mis => _l.every((p) => porteArticleCapy(p.$1, p.$2));
  int get _prix =>
      widget.tenue?.prix ?? PhilPrix.vetement(_l.first.$1, _l.first.$2);

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(
        const ['essayage', 'achat', 'refus', 'caresse', 'toucher']);
    _phil.tenue(tenueDePhil);
    _plusTard(420, () {
      _phil.geste(PhilGeste.essaye);
      PhilSons.joue('essayage', 0.45);
      PhilSons.vib(const [12]);
      _plusTard(520, () => _phil.tenue(_essai));
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _plusTard(int ms, VoidCallback f) {
    _timers.add(Timer(Duration(milliseconds: ms), () {
      if (mounted) f();
    }));
  }

  /// Ce qu'il porte, avec l'article essayé par-dessus.
  PhilTenue get _essai {
    var t = tenueDePhil;
    for (final p in _l) {
      t = t.avec(p.$1, p.$2);
    }
    return t;
  }

  void _touche() {
    _phil.geste(_auHasard(const [
      PhilGeste.caresse,
      PhilGeste.joie,
      PhilGeste.coucou,
      PhilGeste.essaye,
    ]));
    PhilSons.joue('caresse', 0.3);
    PhilSons.vib(const [8, 30, 8]);
  }

  Future<void> _ok() async {
    if (_occupe) return;
    final shop = PhilShop.instance;
    if (_mis) {
      _occupe = true;
      await shop.setCapy(worn: porteSans(_l.map((p) => p.$1)));
      _occupe = false;
      if (!mounted) return;
      _phil
        ..tenue(tenueDePhil)
        ..geste(PhilGeste.oui);
      PhilSons.joue('toucher', 0.4);
      setState(() {});
      return;
    }
    final prix = _prix;
    if (!_aMoi) {
      if (PhilCoins.instance.balance < prix) {
        return capyManque(context, prix, bouton: _bouton);
      }
      _occupe = true;
      final ok = await shop.buyCapy(
        prix: prix,
        owned: {
          for (final p in _l)
            if (!possedeArticle(p.$1, p.$2)) '${p.$1}:${p.$2}',
        },
        worn: porteAvec(_l),
      );
      _occupe = false;
      if (!mounted) return;
      if (!ok) return capyManque(context, prix, bouton: _bouton);
      _effets.currentState?.feuilles(18);
      PhilSons.joue('achat', 0.55);
      PhilSons.vib(const [15, 40, 30, 40, 60]);
    } else {
      _occupe = true;
      await shop.setCapy(worn: porteAvec(_l));
      _occupe = false;
      if (!mounted) return;
      PhilSons.joue('essayage', 0.4);
      PhilSons.vib(const [12]);
    }
    _phil
      ..tenue(tenueDePhil)
      ..geste(PhilGeste.joie);
    setState(() {});
  }

  void _fin() {
    PhilSons.tap();
    if (_mis) {
      // « Voir chez lui » : retour à l'accueil.
      widget._sortie?.fondu = true;
      Navigator.of(context).pop(const MaisonArrivee(nouveau: true));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final aMoi = _aMoi, mis = _mis, prix = _prix;
    final plein = widget.tenue?.plein ?? 0;
    final sous = mis
        ? 'Phil’ le porte en ce moment.'
        : aMoi
            ? 'Il est déjà dans ton armoire.'
            : widget.tenue != null && prix < plein
                ? 'Ensemble, tu gagnes ${plein - prix} pièces.'
                : 'Touche Phil’ pour le voir bouger.';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: const Color(0xFFCFE6EE),
        child: CapyCadre(builder: (context, m) {
          // Hauteur du podium (`ps` dans le prototype).
          final ps = m.haut + m.utile - 344.0;
          final k = ((m.utile - 344.0 - 40.0) / 430.0).clamp(0.62, 1.0);
          final w = (370.0 * k).roundToDouble();
          final h = (w * 1.2222).roundToDouble();
          return Stack(
            children: [
              Positioned(
                left: 0.0,
                right: 0.0,
                top: ps - 96.0,
                bottom: 0.0,
                child: const ColoredBox(color: Color(0xFFA9CFDC)),
              ),
              Positioned(
                left: 45.0,
                top: ps - 52.0,
                width: 300.0,
                height: 58.0,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                      color: Color(0xFFE9B84B),
                      borderRadius:
                          BorderRadius.all(Radius.elliptical(150.0, 29.0))),
                ),
              ),
              Positioned(
                left: 45.0,
                top: ps - 60.0,
                width: 300.0,
                height: 58.0,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                      color: Color(0xFFFFD76A),
                      borderRadius:
                          BorderRadius.all(Radius.elliptical(150.0, 29.0))),
                ),
              ),
              Positioned(
                left: 195.0 - w / 2.0,
                top: ps - 30.0 - w * 1.2222 * 0.966,
                width: w,
                height: h,
                child: Phil(controller: _phil, humeur: PhilHumeur.content),
              ),
              Positioned(
                left: 85.0,
                top: ps - 330.0,
                width: 220.0,
                height: 300.0,
                child: Semantics(
                  button: true,
                  label: 'Phil’',
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque, onTap: _touche),
                ),
              ),
              Positioned(
                left: 16.0,
                top: 20.0 + m.haut,
                child: CapyRond(CapyTrait.retour,
                    label: 'Retour', onTap: () => Navigator.of(context).pop()),
              ),
              Positioned(
                right: 16.0,
                top: 20.0 + m.haut,
                child: const CapyPastille.pieces(),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: Container(
                  constraints: BoxConstraints(minHeight: 250.0 + m.bas),
                  padding: EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 30.0 + m.bas),
                  decoration: const BoxDecoration(
                    color: kCapyPapier,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(34.0)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.nom,
                          textAlign: TextAlign.center,
                          style:
                              capyTexte(22.0, FontWeight.w700, kCapyInk, 1.25)),
                      Container(
                        constraints: const BoxConstraints(minHeight: 22.0),
                        margin: const EdgeInsets.only(top: 6.0, bottom: 18.0),
                        child: Text(sous,
                            textAlign: TextAlign.center,
                            style: capyP.copyWith(color: kCapyGris)),
                      ),
                      CapySecoue(
                        key: _bouton,
                        child: CapyBouton(
                          mis
                              ? 'Retirer'
                              : aMoi
                                  ? 'Mettre'
                                  : 'Acheter pour $prix pièces',
                          style: mis
                              ? CapyBoutonStyle.blanc
                              : CapyBoutonStyle.jaune,
                          son: false,
                          onTap: _ok,
                          enfant:
                              mis || aMoi ? null : _avecPiece('Acheter $prix'),
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      CapyLien(mis ? 'Voir chez lui' : 'Continuer mes achats',
                          onTap: _fin),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                  child: IgnorePointer(child: CapyEffets(key: _effets))),
            ],
          );
        }),
      ),
    );
  }
}

// --- L'essayage d'un meuble, dans la cabane ---

class CapyEssayageMeuble extends StatefulWidget {
  const CapyEssayageMeuble(this.meuble, {super.key, _Sortie? sortie})
      : _sortie = sortie;

  final ShopItem meuble;
  final _Sortie? _sortie;

  @override
  State<CapyEssayageMeuble> createState() => _CapyEssayageMeubleState();
}

class _CapyEssayageMeubleState extends State<CapyEssayageMeuble> {
  final _bouton = GlobalKey<CapySecoueState>();
  late String _couleur;
  int _sursaut = 0;
  bool _occupe = false, _fini = false;
  Timer? _depart;

  ShopItem get _m => widget.meuble;
  String get _place => _m.emplacement!;

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['couleur', 'achat', 'refus']);
    _couleur = couleurInstallee(_m.id, _place) ?? _m.couleurs.first.id;
  }

  @override
  void dispose() {
    _depart?.cancel();
    super.dispose();
  }

  void _choisit(String couleur) {
    if (couleur == _couleur || _fini) return;
    PhilSons.joue('couleur', 0.4);
    PhilSons.vib(const [8]);
    setState(() {
      _couleur = couleur;
      _sursaut++;
    });
  }

  Future<void> _ok() async {
    if (_occupe || _fini) return;
    final shop = PhilShop.instance;
    final prix = CapyCatalogue.prixMeuble(_m);
    final aMoi = possedeMeuble(_m.id);
    final cle = ShopState.key(_m.id, _couleur);
    final piece = {...shop.state.room, _place: cle};
    if (!aMoi && PhilCoins.instance.balance < prix) {
      return capyManque(context, prix, bouton: _bouton);
    }
    _occupe = true;
    if (aMoi) {
      await shop.setCapy(owned: {cle}, room: piece, lieu: 'cabane');
    } else {
      final ok = await shop.buyCapy(
          prix: prix, owned: {cle}, room: piece, lieu: 'cabane');
      if (!ok) {
        _occupe = false;
        if (mounted) capyManque(context, prix, bouton: _bouton);
        return;
      }
    }
    _occupe = false;
    if (!mounted) return;
    PhilSons.joue('achat', 0.5);
    PhilSons.vib(const [15, 40, 30]);
    setState(() => _fini = true);
    _depart = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      widget._sortie?.fondu = true;
      Navigator.of(context).pop(MaisonArrivee(nouveau: !aMoi, pose: _place));
    });
  }

  @override
  Widget build(BuildContext context) {
    final aMoi = possedeMeuble(_m.id);
    final installe = couleurInstallee(_m.id, _place) == _couleur;
    final prix = CapyCatalogue.prixMeuble(_m);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: const Color(0xFF3F9270),
        child: CapyCadre(builder: (context, m) {
          final y0 = m.haut - 20.0;
          return Stack(
            children: [
              Positioned(
                left: 0.0,
                top: y0,
                width: 390.0,
                height: 844.0,
                child: CapyLieu(
                  decor: HomeDecor.cabane,
                  audessus: math.max(0.0, y0),
                  meubles: {
                    ...PhilShop.instance.state.room,
                    _place: ShopState.key(_m.id, _couleur)
                  },
                  sursaut: _place,
                  sursautId: _sursaut,
                ),
              ),
              Positioned(
                left: 69.0,
                top: y0 + 118.0,
                width: 252.0,
                height: 308.0,
                child: Phil(humeur: PhilHumeur.content, tenue: tenueDePhil),
              ),
              Positioned(
                left: 16.0,
                top: 20.0 + m.haut,
                child: CapyRond(CapyTrait.retour,
                    label: 'Retour', onTap: () => Navigator.of(context).pop()),
              ),
              Positioned(
                right: 16.0,
                top: 20.0 + m.haut,
                child: const CapyPastille.pieces(),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 30.0 + m.bas),
                  decoration: const BoxDecoration(
                    color: kCapyPapier,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(34.0)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_m.nom, textAlign: TextAlign.center, style: capyH2),
                      Padding(
                        padding: const EdgeInsets.only(top: 16.0, bottom: 20.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final (i, c) in _m.couleurs.indexed) ...[
                              if (i > 0) const SizedBox(width: 13.0),
                              _Pastille(
                                couleur: kCouleursMeubles[c.id] ??
                                    const Color(0xFFCCCCCC),
                                nom: c.nom,
                                choisie: c.id == _couleur,
                                onTap: () => _choisit(c.id),
                              ),
                            ],
                          ],
                        ),
                      ),
                      CapySecoue(
                        key: _bouton,
                        child: CapyBouton(
                          installe
                              ? 'Déjà chez Phil’'
                              : aMoi
                                  ? 'Installer chez Phil’'
                                  : 'Acheter pour $prix pièces',
                          son: false,
                          onTap: installe || _fini ? null : _ok,
                          enfant: installe || aMoi || _fini
                              ? null
                              : _avecPiece('Acheter $prix'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Pastille de couleur : 42, cernée d'encre quand elle est choisie.
class _Pastille extends StatelessWidget {
  const _Pastille({
    required this.couleur,
    required this.nom,
    required this.choisie,
    required this.onTap,
  });

  final Color couleur;
  final String nom;
  final bool choisie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: choisie,
        label: nom,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 42.0,
            height: 42.0,
            decoration: BoxDecoration(
              color: couleur,
              shape: BoxShape.circle,
              boxShadow: choisie
                  ? const [
                      BoxShadow(color: kCapyInk, spreadRadius: 7.0),
                      BoxShadow(color: kCapyPapier, spreadRadius: 3.5),
                    ]
                  : null,
            ),
          ),
        ),
      );
}
