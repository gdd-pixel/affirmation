import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/daily_missions.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/user_stats.dart';
import '/components/category_meta.dart';
import '/components/daily_missions_ui.dart';
import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import 'capy_ui.dart';

/// Les catégories (`ECRANS.categories` dans
/// `docs/phil/app/prototype/affirmations.js`) : toucher une carte la met
/// dans le fil « Pour toi » ou l'en retire.

const _vert = Color(0xFF43A566);

/// Ouvre les catégories de l'utilisateur connecté (elles montent du bas).
/// Chaque toucher est enregistré dans `users.selectedCategories`. La
/// mission « Choisir une catégorie » compte à la fermeture, si le choix a
/// changé ou si l'écran a été ouvert depuis la mission ([mission]). Renvoie
/// vrai si « Mes favoris » a été touché.
Future<bool> openCategories(BuildContext context,
    {bool mission = false}) async {
  final gardees = (currentUserDocument?.selectedCategories ?? const [])
      .map(deserializeEnum<Category>)
      .whereType<Category>()
      .toSet();
  final avant = gardees.isEmpty ? kDefaultCategories.toSet() : gardees;
  var apres = avant;
  final fin = await Navigator.of(context, rootNavigator: true)
      .push<CapyCategoriesFin>(capyRoute(
    (_) => CapyCategories(
      choisies: avant,
      premium: () => revenue_cat.activeEntitlementIds.contains('accespremium'),
      onChange: (choix) {
        apres = choix;
        unawaited(currentUserReference?.update({
          'selectedCategories': choix.map((c) => c.serialize()).toList(),
        }).catchError((_) {}));
        UserStats.increment('content.categoryChanges');
      },
      onPremium: () async {
        await showPremiumPaywall(context, from: 'categories');
      },
    ),
    venue: CapyVenue.bas,
  ));
  final change = apres.length != avant.length || !apres.containsAll(avant);
  if ((change || mission) && context.mounted) {
    // Le temps que l'écran redescende.
    unawaited(recordMission(context, DailyMission.categories,
        delay: const Duration(milliseconds: 520)));
  }
  return fin == CapyCategoriesFin.favoris;
}

/// Clé des images d'une catégorie (`fond_general`, `cat_general`).
String cleCategorie(Category c) => c.name;

/// Ce que l'écran renvoie en se fermant.
enum CapyCategoriesFin { ferme, favoris }

class CapyCategories extends StatefulWidget {
  const CapyCategories({
    super.key,
    required this.choisies,
    required this.premium,
    required this.onChange,
    required this.onPremium,
  });

  /// Catégories cochées à l'ouverture.
  final Set<Category> choisies;
  final bool Function() premium;

  /// Nouvelle sélection, à chaque toucher.
  final ValueChanged<Set<Category>> onChange;

  /// Ouvre l'écran d'achat.
  final Future<void> Function() onPremium;

  @override
  State<CapyCategories> createState() => _CapyCategoriesState();
}

class _CapyCategoriesState extends State<CapyCategories> {
  late Set<Category> _choisies = {...widget.choisies};

  /// Dernière carte touchée : elle rebondit, ou se secoue si elle est fermée.
  final _cartes = <String, GlobalKey<_CarteState>>{};

  GlobalKey<_CarteState> _cle(String id) =>
      _cartes.putIfAbsent(id, () => GlobalKey<_CarteState>());

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['coche', 'toucher', 'refus']);
  }

  Future<void> _touche(CategoryMeta m) async {
    final carte = _cle(m.category.name).currentState;
    if (m.premium && !widget.premium()) {
      PhilSons.joue('refus', 0.35);
      PhilSons.vib(const [20, 30, 20]);
      await carte?.secoue();
      if (!mounted) return;
      await widget.onPremium();
      if (mounted) setState(() {});
      return;
    }
    final retire = _choisies.contains(m.category);
    if (retire && _choisies.length == 1) {
      capyToast(context, 'Garde au moins une catégorie');
      return;
    }
    setState(() {
      _choisies = {..._choisies};
      retire ? _choisies.remove(m.category) : _choisies.add(m.category);
    });
    PhilSons.joue(retire ? 'toucher' : 'coche', 0.35);
    PhilSons.vib(const [8]);
    carte?.rebondit();
    widget.onChange(_choisies);
  }

  void _ferme([CapyCategoriesFin fin = CapyCategoriesFin.ferme]) =>
      Navigator.of(context).pop(fin);

  @override
  Widget build(BuildContext context) {
    final premium = widget.premium();
    final n = _choisies.length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: _vert,
        child: CapyCadre(
          builder: (context, m) => Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  padding:
                      EdgeInsets.fromLTRB(16.0, m.haut, 16.0, 120.0 + m.bas),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 96.0,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0.0,
                              right: 0.0,
                              top: 28.0,
                              child: Column(
                                children: [
                                  Text('Catégories',
                                      style: capyH2.copyWith(
                                          color: Colors.white, height: 1.185)),
                                  Text(
                                      '$n catégorie${n > 1 ? 's' : ''} '
                                      'dans ton fil',
                                      style: capyP.copyWith(
                                          fontSize: 14.5, color: Colors.white)),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 4.0,
                              bottom: -8.0,
                              width: 84.0,
                              height: 62.0,
                              child: ClipRect(
                                child: OverflowBox(
                                  alignment: Alignment.topLeft,
                                  maxHeight: 200.0,
                                  child: Align(
                                    alignment: Alignment.topLeft,
                                    child: ExcludeSemantics(
                                      child: Image.asset(
                                          capyImg('visage_content'),
                                          width: 78.0),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!premium)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: CapyLigne(
                            onTap: () async {
                              await widget.onPremium();
                              if (mounted) setState(() {});
                            },
                            couleur: kCapyJaune,
                            ombre: kCapyJauneOmbre,
                            creux: 5.0,
                            minHeight: 70.0,
                            avant: Container(
                              width: 44.0,
                              height: 44.0,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15.0),
                              ),
                              child: const CapyCouronne(taille: 28.0),
                            ),
                            titre: 'Débloque toutes les catégories',
                            sous: 'Accède aux affirmations premium',
                            couleurSous: const Color(0xFF6D4A14),
                            apres: const [CapySuite()],
                          ),
                        ),
                      Center(
                        child: SizedBox(
                          width: 358.0,
                          child: Wrap(
                            spacing: 14.0,
                            runSpacing: 14.0,
                            children: [
                              for (final (i, c) in kCategories.indexed) ...[
                                _Carte(
                                  key: _cle(c.category.name),
                                  id: cleCategorie(c.category),
                                  nom: c.label,
                                  choisie: _choisies.contains(c.category),
                                  marque: _choisies.contains(c.category)
                                      ? _Marque.coche
                                      : c.premium && !premium
                                          ? _Marque.couronne
                                          : _Marque.plus,
                                  semantique: c.premium && !premium
                                      ? '${c.label}, premium'
                                      : c.label,
                                  onTap: () => _touche(c),
                                ),
                                // « Mes favoris » en deuxième, comme sur le
                                // prototype.
                                if (i == 0)
                                  _Carte(
                                    id: 'favoris',
                                    nom: kFavoritesLabel,
                                    choisie: false,
                                    marque: _Marque.suite,
                                    semantique: kFavoritesLabel,
                                    onTap: () {
                                      PhilSons.tap();
                                      _ferme(CapyCategoriesFin.favoris);
                                    },
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(24.0, 14.0, 24.0, 26.0 + m.bas),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_vert.withValues(alpha: 0.0), _vert],
                      stops: const [0.0, 0.26],
                    ),
                  ),
                  child: CapyBouton('C’est bon', onTap: _ferme),
                ),
              ),
              Positioned(
                left: 16.0,
                top: 22.0 + m.haut,
                child:
                    CapyRond(CapyTrait.ferme, label: 'Fermer', onTap: _ferme),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Marque { coche, couronne, suite, plus }

/// Une carte : 172 × 122, son fond, son icône, son nom, et sa marque en
/// haut à droite.
class _Carte extends StatefulWidget {
  const _Carte({
    super.key,
    required this.id,
    required this.nom,
    required this.choisie,
    required this.marque,
    required this.semantique,
    required this.onTap,
  });

  final String id, nom, semantique;
  final bool choisie;
  final _Marque marque;
  final VoidCallback onTap;

  @override
  State<_Carte> createState() => _CarteState();
}

class _CarteState extends State<_Carte> with TickerProviderStateMixin {
  late final _rebond = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260), value: 1.0);
  late final _non = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240), value: 1.0);

  void rebondit() {
    if (mounted && !MediaQuery.disableAnimationsOf(context)) {
      _rebond.forward(from: 0.0);
    }
  }

  /// Carte fermée : gauche, droite, puis l'écran d'achat.
  Future<void> secoue() async {
    if (!mounted) return;
    await _non.forward(from: 0.0);
  }

  @override
  void dispose() {
    _rebond.dispose();
    _non.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final on = w.choisie;
    return Semantics(
      button: true,
      selected: on,
      label: w.semantique,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: w.onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_rebond, _non]),
          builder: (context, child) {
            // 0,95 → 1,03 → 1.
            final t = _rebond.value;
            final s = t >= 1.0
                ? 1.0
                : t < 0.5
                    ? 0.95 + 0.08 * (t * 2.0)
                    : 1.03 - 0.03 * (t * 2.0 - 1.0);
            // −6, +6, 0.
            final u = _non.value;
            final x = u >= 1.0
                ? 0.0
                : u < 1 / 3
                    ? -6.0 * (u * 3.0)
                    : u < 2 / 3
                        ? -6.0 + 12.0 * (u * 3.0 - 1.0)
                        : 6.0 - 6.0 * (u * 3.0 - 2.0);
            return Transform.translate(
              offset: Offset(x, 0.0),
              child: Transform.scale(scale: s, child: child),
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 172.0,
            height: 122.0,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24.0),
              boxShadow: [
                BoxShadow(
                  color: on ? kCapyJauneOmbre : const Color(0x38143223),
                  offset: const Offset(0.0, 9.0),
                ),
                BoxShadow(
                    color: on ? kCapyJaune : Colors.white, spreadRadius: 4.0),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24.0),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                        'assets/images/capy/categories/fond_${w.id}.webp',
                        fit: BoxFit.fill),
                  ),
                  Positioned(
                    left: 55.0,
                    top: 9.0,
                    width: 62.0,
                    height: 62.0,
                    child: Image.asset(capyIcone('cat_${w.id}')),
                  ),
                  Positioned(
                    left: 4.0,
                    right: 4.0,
                    bottom: 3.0,
                    height: 32.0,
                    child: Center(
                      child: Text(
                        w.nom,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        textScaler: TextScaler.noScaling,
                        style: capyTexte(
                            w.nom.length > 19 ? 12.6 : 14.0,
                            FontWeight.w600,
                            Colors.white,
                            15.0 / (w.nom.length > 19 ? 12.6 : 14.0)),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 6.0,
                    top: 6.0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 27.0,
                      height: 27.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? kCapyVert : Colors.white,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: switch (w.marque) {
                        _Marque.coche => const CapyPicto(CapyTrait.coche,
                            taille: 18.0, couleur: Colors.white, epais: 4.0),
                        _Marque.couronne => const CapyCouronne(),
                        _Marque.suite => const CapyPicto(CapyTrait.suite,
                            taille: 18.0, epais: 3.4),
                        _Marque.plus => const CapyPicto(CapyTrait.plus,
                            taille: 18.0,
                            couleur: Color(0xFFC9C4BA),
                            epais: 3.6),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
