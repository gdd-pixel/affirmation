import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/backend/daily_missions.dart';
import '/backend/phil_coins.dart';
import '/components/feedback_prompt.dart';
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'phil.dart';

/// Les annonces après une action (`annonce`, `missionFaite` et `coffre` dans
/// `docs/phil/app/prototype/maison.js`) : chaque mission accomplie a son
/// écran, puis la série, puis le cadeau quand les quatre sont faites.

/// Cadeau des quatre missions : 25 pièces, une fois par jour (fiche, point 4).
const kCoffrePieces = 25;

const kJaugeHumeur = [0.08, 0.32, 0.56, 0.80, 1.0];
const kClesHumeur = ['triste', 'ronchon', 'content', 'joyeux', 'aux_anges'];

/// Avancement des missions du jour, vu par Phil'.
abstract final class JourneeDePhil {
  static int get total => kDailyMissions.length;

  static int get faites =>
      kDailyMissions.where(DailyMissions.instance.isDone).length;

  /// Rang de l'humeur (0 triste … 4 aux anges) pour [n] missions faites.
  static int rang(int n) => n >= total ? 4 : n.clamp(0, 3);

  static PhilHumeur humeur([int? n]) => PhilHumeur.values[rang(n ?? faites)];

  static double jauge([int? n]) => total == 0
      ? kJaugeHumeur.first
      : kJaugeHumeur[(((n ?? faites) / total) * 4).round().clamp(0, 4)];

  static String visage(int rang) => capyImg('visage_${kClesHumeur[rang]}');
}

/// Après la série du jour (étape « la série ») : branché par l'écran de la
/// série, appelé après la première mission de la journée.
Future<void> Function(BuildContext context)? apresPremiereMission;

bool _enCours = false;

/// Annonce, l'une après l'autre, les missions qui viennent d'être
/// accomplies, puis le cadeau de la journée complète. Sans effet si une
/// annonce est déjà à l'écran.
Future<void> annonceMissions(BuildContext context) async {
  if (_enCours) return;
  final missions = DailyMissions.instance;
  if (missions.pending.isEmpty && JourneeDePhil.faites < JourneeDePhil.total) {
    return;
  }
  _enCours = true;
  try {
    var annoncee = false;
    while (missions.pending.isNotEmpty && context.mounted) {
      final m = missions.pending.removeAt(0);
      await showMissionFaite(context, m, restantes: missions.pending.length);
      annoncee = true;
      if (!context.mounted) break;
      await apresPremiereMission?.call(context);
    }
    if (!context.mounted) return;
    if (JourneeDePhil.total > 0 &&
        JourneeDePhil.faites >= JourneeDePhil.total) {
      final paye = await PhilCoins.instance
          .earnBonus('coffre', kCoffrePieces, hold: true);
      if (paye) {
        if (context.mounted) {
          await showCoffre(context);
        } else {
          PhilCoins.instance.release('coffre');
        }
      }
    }
    if (annoncee) {
      // Le temps que les pièces arrivent dans la pastille.
      await Future.delayed(const Duration(milliseconds: 1500));
      if (!context.mounted) return;
      // Première mission : la note du store, seule (jamais avec la pop-up).
      final demande = await FeedbackPrompt.maybeRequestStoreReview();
      if (!demande && context.mounted) {
        await FeedbackPrompt.maybeAsk(context);
      }
    }
  } finally {
    _enCours = false;
  }
}

/// Écran « Mission accomplie ! » : Phil' saute de joie dans le jardin, les
/// pièces comptent, la jauge de son humeur monte. [restantes] : missions
/// accomplies qui attendent encore leur annonce.
Future<void> showMissionFaite(BuildContext context, DailyMission mission,
    {int restantes = 0}) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final depart = await nav.push<Offset>(capyRoute(
    (_) => _MissionFaite(mission: mission, restantes: restantes),
    venue: CapyVenue.bas,
  ));
  if (!nav.mounted) {
    PhilCoins.instance.release(mission.name);
    return;
  }
  final k = MediaQuery.sizeOf(nav.context).width / 390.0;
  unawaited(volPieces(
    nav.context,
    depuis: depart ?? Offset(195.0 * k, 560.0 * k),
    nombre: (3 + (mission.points / 4).round()).clamp(3, 8),
    arrivee: () => PhilCoins.instance.release(mission.name),
  ));
  await Future.delayed(const Duration(milliseconds: 420));
}

class _MissionFaite extends StatefulWidget {
  const _MissionFaite({required this.mission, required this.restantes});

  final DailyMission mission;
  final int restantes;

  @override
  State<_MissionFaite> createState() => _MissionFaiteState();
}

class _MissionFaiteState extends State<_MissionFaite> {
  final _phil = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  final _piece = GlobalKey();
  final _timers = <Timer>[];
  late final int _avant, _apres;
  bool _compte = false;
  bool _monte = false;
  bool _sorti = false;

  @override
  void initState() {
    super.initState();
    // Avec plusieurs missions accomplies d'un coup, chacune fait monter la
    // jauge d'un cran.
    final faites = JourneeDePhil.faites - widget.restantes;
    _avant = (faites - 1).clamp(0, JourneeDePhil.total);
    _apres = faites.clamp(0, JourneeDePhil.total);
    PhilSons.prepare(const ['mission', 'pieces_fin', 'piece_1', 'piece_2']);
    PhilSons.joue('mission', 0.5);
    PhilSons.vib(const [18, 40, 18, 40, 60]);
    void plusTard(int ms, VoidCallback f) =>
        _timers.add(Timer(Duration(milliseconds: ms), () {
          if (mounted) f();
        }));
    plusTard(60, () => _effets.currentState?.feuilles(26));
    plusTard(380, () => _phil.geste(PhilGeste.joie));
    plusTard(520, () {
      setState(() => _compte = true);
      PhilSons.joue('pieces_fin', 0.3);
    });
    plusTard(950, () => setState(() => _monte = true));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _continue() {
    if (_sorti) return;
    _sorti = true;
    Offset? depart;
    final box = _piece.currentContext?.findRenderObject();
    if (box is RenderBox && box.attached) {
      depart = box.localToGlobal(box.size.center(Offset.zero));
    }
    Navigator.of(context).pop(depart);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mission;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _continue();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Material(
          color: const Color(0xFF43A566),
          child: CapyCadre(
            builder: (context, c) {
              final hs =
                  (c.h - 396.0 - c.bas * 0.5).clamp(200.0, 440.0 + c.haut);
              final rangAvant = JourneeDePhil.rang(_avant);
              final rangApres = JourneeDePhil.rang(_apres);
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                    left: 0.0,
                    top: 0.0,
                    width: 390.0,
                    height: 844.0,
                    child: Image.asset(
                        'assets/images/capy/decors/jardin_arriere.webp',
                        fit: BoxFit.fill),
                  ),
                  // Le panneau blanc.
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: hs,
                    bottom: 0.0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(24.0, 26.0, 24.0, 0.0),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(36.0)),
                      ),
                      child: Column(
                        children: [
                          CapyEntree(
                            delai: const Duration(milliseconds: 250),
                            child: Text('Mission accomplie\u00a0!',
                                textAlign: TextAlign.center,
                                style: capyH1.copyWith(fontSize: 28.0)),
                          ),
                          const SizedBox(height: 5.0),
                          CapyEntree(
                            delai: const Duration(milliseconds: 320),
                            child: Text(m.title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: capyP.copyWith(color: kCapyGris)),
                          ),
                          const SizedBox(height: 16.0),
                          CapyEntree(
                            delai: const Duration(milliseconds: 420),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(capyImg('piece'),
                                    key: _piece, width: 52.0, height: 52.0),
                                const SizedBox(width: 12.0),
                                CapyCompte(
                                  de: 0,
                                  a: _compte ? m.points : 0,
                                  avant: '+',
                                  duree: const Duration(milliseconds: 650),
                                  style: capyTexte(34.0, FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18.0),
                          CapyEntree(
                            delai: const Duration(milliseconds: 520),
                            child: _CarteHumeur(
                              visage: JourneeDePhil.visage(
                                  _monte ? rangApres : rangAvant),
                              jauge:
                                  JourneeDePhil.jauge(_monte ? _apres : _avant),
                            ),
                          ),
                          const SizedBox(height: 20.0),
                          CapyEntree(
                            delai: const Duration(milliseconds: 620),
                            child: CapyBouton('Continuer', onTap: _continue),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Phil', les pieds sur le bord du panneau.
                  Positioned(
                    left: 195.0 - 126.0,
                    top: hs - 6.0 - 298.0,
                    width: 252.0,
                    height: 308.0,
                    child: Phil(
                      controller: _phil,
                      humeur: PhilHumeur.joyeux,
                      tenue: tenueDePhil,
                      label: 'Phil’ saute de joie',
                    ),
                  ),
                  Positioned.fill(child: CapyEffets(key: _effets)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// « Humeur de Phil' » sur fond crème : visage et jauge.
class _CarteHumeur extends StatelessWidget {
  const _CarteHumeur({required this.visage, required this.jauge});

  final String visage;
  final double jauge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 13.0, 16.0, 13.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF2EEE6),
        borderRadius: BorderRadius.circular(26.0),
      ),
      child: Row(
        children: [
          Container(
            width: 54.0,
            height: 54.0,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: CapyEntree.pop(
              key: ValueKey(visage),
              child: Image.asset(visage, width: 44.0),
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Humeur de Phil’',
                    style: capyTexte(14.0, FontWeight.w600)),
                const SizedBox(height: 7.0),
                CapyJauge(
                  valeur: jauge,
                  duree: const Duration(milliseconds: 900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Jauge de l'humeur : piste blanche de 20, remplissage orange de 14 qui
/// dépasse un peu avant de se poser.
class CapyJauge extends StatelessWidget {
  const CapyJauge({
    super.key,
    required this.valeur,
    this.couleur = const Color(0xFFFFB42E),
    this.duree = const Duration(milliseconds: 800),
  });

  final double valeur;
  final Color couleur;
  final Duration duree;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Humeur',
      value: '${(valeur * 100).round()} %',
      child: Container(
        height: 20.0,
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(10.0)),
        child: LayoutBuilder(
          builder: (context, c) => Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: valeur),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : duree,
              curve: const Cubic(0.3, 1.3, 0.5, 1.0),
              builder: (context, v, _) => Container(
                width: (c.maxWidth * v).clamp(0.0, c.maxWidth),
                height: 14.0,
                decoration: BoxDecoration(
                    color: couleur, borderRadius: BorderRadius.circular(7.0)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le cadeau de la journée complète : on touche le paquet, il s'ouvre,
/// 25 pièces.
Future<void> showCoffre(BuildContext context) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final depart = await nav
      .push<Offset>(capyRoute((_) => const _Coffre(), venue: CapyVenue.fondu));
  if (!nav.mounted) {
    PhilCoins.instance.release('coffre');
    return;
  }
  final taille = MediaQuery.sizeOf(nav.context);
  unawaited(volPieces(
    nav.context,
    depuis: depart ?? Offset(taille.width / 2.0, taille.height * 0.45),
    nombre: 8,
    arrivee: () => PhilCoins.instance.release('coffre'),
  ));
  await Future.delayed(const Duration(milliseconds: 400));
}

class _Coffre extends StatefulWidget {
  const _Coffre();

  @override
  State<_Coffre> createState() => _CoffreState();
}

class _CoffreState extends State<_Coffre> with SingleTickerProviderStateMixin {
  final _cadeau = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  late final _flotte = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();
  Timer? _t;
  bool _ouvert = false;
  bool _gain = false;
  bool _sorti = false;

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['achat', 'pieces_fin']);
  }

  @override
  void dispose() {
    _t?.cancel();
    _flotte.dispose();
    super.dispose();
  }

  void _ouvre() {
    if (_ouvert) return;
    setState(() => _ouvert = true);
    _cadeau.geste('ouvre');
    PhilSons.joue('achat', 0.5);
    PhilSons.vib(const [20, 60, 90]);
    _t = Timer(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      _effets.currentState?.feuilles(30);
      setState(() => _gain = true);
    });
  }

  void _merci() {
    if (_sorti) return;
    if (!_ouvert) return _ouvre();
    _sorti = true;
    final taille = MediaQuery.sizeOf(context);
    Navigator.of(context).pop(Offset(taille.width / 2.0, taille.height * 0.45));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _merci();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: const Color(0xFF5B8FE8),
          child: CapyCadre(
            builder: (context, c) {
              final h = c.h;
              final haut = h * 0.11 + c.haut * 0.5;
              return Stack(
                children: [
                  const Positioned.fill(child: CapyRayons(opacite: 0.16)),
                  Positioned(
                    left: 30.0,
                    right: 30.0,
                    top: haut,
                    child: CapyEntree(
                      child: Text('Journée complète\u00a0!',
                          textAlign: TextAlign.center,
                          style: capyH1.copyWith(
                              fontSize: 30.0, color: Colors.white)),
                    ),
                  ),
                  Positioned(
                    left: 40.0,
                    right: 40.0,
                    top: haut + 48.0,
                    child: CapyEntree(
                      delai: const Duration(milliseconds: 100),
                      child: Text(
                          'Tu as pris soin de toi, et de Phil’.\n'
                          'Il t’a préparé une surprise.',
                          textAlign: TextAlign.center,
                          style: capyP.copyWith(color: Colors.white)),
                    ),
                  ),
                  Positioned(
                    left: 75.0,
                    top: h * 0.5 - 190.0,
                    width: 240.0,
                    height: 350.0,
                    child: Semantics(
                      button: true,
                      label: 'Ouvrir le cadeau',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _ouvre,
                        child: Phil(
                          controller: _cadeau,
                          fichier: 'effets',
                          planche: 'Cadeau',
                          label: 'Cadeau',
                        ),
                      ),
                    ),
                  ),
                  if (!_ouvert)
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      bottom: 150.0 + c.bas * 0.5,
                      child: AnimatedBuilder(
                        animation: _flotte,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(
                              0.0,
                              -6.0 *
                                  Curves.easeInOut.transform(
                                      1.0 - (2.0 * _flotte.value - 1.0).abs())),
                          child: child,
                        ),
                        child: Text('Touche le cadeau',
                            textAlign: TextAlign.center,
                            style:
                                capyTexte(17.0, FontWeight.w600, Colors.white)),
                      ),
                    ),
                  if (_gain)
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: h * 0.5 - 120.0,
                      child: Center(
                        child: CapyEntree.pop(
                          child: Container(
                            padding:
                                const EdgeInsets.fromLTRB(12.0, 8.0, 22.0, 8.0),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(30.0),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x1F000000),
                                    offset: Offset(0.0, 5.0)),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(capyImg('piece'), width: 52.0),
                                const SizedBox(width: 10.0),
                                Text('+$kCoffrePieces',
                                    style: capyTexte(38.0, FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 24.0,
                    right: 24.0,
                    bottom: 44.0 + c.bas * 0.5,
                    child: IgnorePointer(
                      ignoring: !_gain,
                      child: AnimatedOpacity(
                        opacity: _gain ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 300),
                        child: CapyBouton('Merci Phil’\u00a0!', onTap: _merci),
                      ),
                    ),
                  ),
                  Positioned.fill(child: CapyEffets(key: _effets)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
