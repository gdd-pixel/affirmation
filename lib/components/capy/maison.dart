import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/daily_missions.dart';
import '/backend/phil_coins.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/home_chrome_v2.dart' show HomeNavTab;
import '/components/accueil_v2/home_v2_style.dart';
import '/components/accueil_v2/phil_room.dart';
import 'capy_donnees.dart';
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'mission_faite.dart';
import 'phil.dart';

/// L'accueil avec le capybara (`ECRANS.maison` dans
/// `docs/phil/app/prototype/maison.js`) : Phil' dans son lieu, son humeur,
/// les missions du jour. Le moteur des missions ne change pas
/// ([DailyMissions]).

/// Version de test : impose la nuit (vrai) ou le jour (faux).
final maisonForceNuit = ValueNotifier<bool?>(null);

/// De 22 h à 6 h, Phil' dort.
bool get estNuitChezPhil {
  final force = maisonForceNuit.value;
  if (force != null) return force;
  final h = DateTime.now().hour;
  return h >= 22 || h < 6;
}

/// Ce que la boutique demande à l'accueil pour sa prochaine arrivée.
class MaisonArrivee {
  const MaisonArrivee({this.nouveau = false, this.pose, this.reveil = false});

  /// Phil' vient de recevoir un vêtement : « Oh, c'est pour moi ? ».
  final bool nouveau;

  /// Emplacement du meuble qui vient d'être posé : il tombe en place.
  final String? pose;

  /// Il fait jour chez Phil' même la nuit (on vient de le réveiller).
  final bool reveil;
}

/// Posée par la boutique avant de revenir à l'accueil. L'accueil la lit
/// en arrivant, ou tout de suite s'il est déjà à l'écran.
final arriveeMaison = ValueNotifier<MaisonArrivee?>(null);

class PhilMaison extends StatefulWidget {
  const PhilMaison({
    super.key,
    required this.onOpenMission,
    required this.onOnglet,
    this.reveal = 3,
  });

  /// Toucher une mission ouvre son exercice.
  final ValueChanged<DailyMission> onOpenMission;

  /// « Respirer un moment », « Écrire dans le carnet ».
  final ValueChanged<HomeNavTab> onOnglet;

  /// Arrivée dans l'app (première visite) : 0 rien, 1 le décor et Phil',
  /// 3 tout.
  final int reveal;

  @override
  State<PhilMaison> createState() => _PhilMaisonState();
}

class _PhilMaisonState extends State<PhilMaison>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _phil = PhilController();
  final _lit = PhilController();
  final _couche = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  final _cadre = GlobalKey();
  final _hasard = math.Random();
  final _timers = <Timer>[];
  late final _balade =
      AnimationController(vsync: this, duration: const Duration(seconds: 9));

  MaisonArrivee _arrivee = const MaisonArrivee();
  late bool _nuit;
  Timer? _vie, _finBulle, _rendort, _horloge;

  String? _bulle;
  int _bulleId = 0;
  bool _bulleVisible = false;

  /// Goûter, danse, sieste ou balade en cours : l'humeur attend.
  bool _occupe = false;
  bool _sieste = false;
  bool _philCache = false;
  PhilHumeur? _humeurMontree;
  bool _accueilli = false;

  // Caresse.
  Offset? _doigt;
  double _frotte = 0.0;
  int _caresses = 0;
  DateTime _derniere = DateTime.fromMillisecondsSinceEpoch(0);

  // Mesures du dernier affichage (repère de 390).
  double _y0 = 0.0, _bas = 0.0;

  bool get _calme => MediaQuery.disableAnimationsOf(context);

  bool get _devant => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _arrivee = arriveeMaison.value ?? const MaisonArrivee();
    arriveeMaison.value = null;
    arriveeMaison.addListener(_arrive);
    _nuit = estNuitChezPhil && !_arrivee.reveil;
    unawaited(PhilCoins.instance.load());
    unawaited(PhilShop.instance.load());
    unawaited(DailyMissions.instance.load());
    PhilSons.prepare(
        const ['bulle', 'caresse', 'toucher', 'pop', 'onglet', 'pose_meuble']);
    maisonForceNuit.addListener(_heure);
    // L'heure tourne : à 22 h il se couche, à 6 h il se lève.
    _horloge = Timer.periodic(const Duration(minutes: 1), (_) => _heure());
    if (widget.reveal >= 3) _accueille();
  }

  /// Retour de la boutique alors que l'accueil est déjà là : Phil' essaie
  /// son vêtement, le meuble tombe en place.
  void _arrive() {
    final a = arriveeMaison.value;
    if (a == null || !mounted) return;
    arriveeMaison.value = null;
    setState(() {
      _arrivee = a;
      _poseId++;
      _nuit = estNuitChezPhil && !a.reveil;
    });
    _poseMeuble();
    if (!_nuit && a.nouveau) {
      _plusTard(700, () {
        if (_occupe) return;
        _phil.geste(PhilGeste.essaye);
        _dit('Oh, c’est pour moi ?');
      });
    }
  }

  /// Change à chaque meuble posé, pour rejouer sa chute.
  int _poseId = 0;

  void _poseMeuble() {
    if (_arrivee.pose == null || _nuit) return;
    _plusTard(620, () {
      PhilSons.joue('pose_meuble', 0.5);
      PhilSons.vib(const [25]);
    });
  }

  bool _precharge = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precharge) return;
    _precharge = true;
    // Les images de l'accueil sont prêtes avant de s'afficher.
    for (final chemin in [
      homeDecor.value.image,
      if (homeDecor.value.devant != null) homeDecor.value.devant!,
      'assets/images/capy/decors/jardin_arriere.webp',
      capyImg('piece'),
      capyImg('piece_plate'),
      for (final c in kClesHumeur) capyImg('visage_$c'),
      for (final m in kDailyMissions) capyIcone('mission_${m.name}'),
    ]) {
      precacheImage(AssetImage(chemin), context);
    }
  }

  @override
  void didUpdateWidget(PhilMaison old) {
    super.didUpdateWidget(old);
    if (widget.reveal >= 3 && old.reveal < 3) _accueille();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _heure();
  }

  void _heure() {
    final nuit = estNuitChezPhil && !_arrivee.reveil;
    if (nuit != _nuit && mounted) {
      setState(() {
        _nuit = nuit;
        _humeurMontree = null;
        _bulleVisible = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    maisonForceNuit.removeListener(_heure);
    arriveeMaison.removeListener(_arrive);
    for (final t in [..._timers, _vie, _finBulle, _rendort, _horloge]) {
      t?.cancel();
    }
    _balade.dispose();
    super.dispose();
  }

  void _plusTard(int ms, VoidCallback f) {
    _timers.add(Timer(Duration(milliseconds: ms), () {
      if (mounted) f();
    }));
  }

  // --- Phil' parle ---

  void _dit(String texte, [int ms = 2600]) {
    if (texte.isEmpty || !mounted) return;
    final t = accordCapy(texte);
    setState(() {
      _bulle = t;
      _bulleId++;
      _bulleVisible = true;
    });
    PhilSons.joue('bulle', 0.25);
    (_nuit ? _lit : _phil).dit(t);
    _finBulle?.cancel();
    _finBulle = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _bulleVisible = false);
    });
  }

  // --- Arrivée : bonjour, annonces, première visite ---

  void _accueille() {
    if (_accueilli) return;
    _accueilli = true;
    _poseMeuble();
    if (!_nuit) {
      _plusTard(700, () {
        if (!_devant || _occupe) return;
        if (_arrivee.nouveau) {
          _phil.geste(PhilGeste.essaye);
          _dit('Oh, c’est pour moi ?');
          return;
        }
        final h = JourneeDePhil.humeur();
        if (h != PhilHumeur.triste && h != PhilHumeur.ronchon) {
          _phil.geste(PhilGeste.coucou);
        }
        _dit(auHasard(PhilApp.paroles(h.cle)));
      });
      _vit();
    }
    _plusTard(380, () async {
      if (!_devant) return;
      await annonceMissions(context);
      if (mounted) await _visite();
    });
  }

  /// Il vit : petits gestes de temps en temps.
  void _vit() {
    _vie?.cancel();
    _vie = Timer(Duration(milliseconds: 8000 + _hasard.nextInt(7000)), () {
      if (!mounted) return;
      if (_devant && !_occupe && !_nuit && !_calme) {
        final h = JourneeDePhil.humeur();
        final r = _hasard.nextDouble();
        const bien = [
          PhilHumeur.content,
          PhilHumeur.joyeux,
          PhilHumeur.auxAnges
        ];
        if (r > 0.72 && h != PhilHumeur.triste) {
          // Il se tourne de trois quarts, fait un geste, puis revient.
          _phil.tourne(PhilVue.cote);
          _plusTard(
              700,
              () => _phil.geste(
                  h == PhilHumeur.ronchon ? PhilGeste.non : PhilGeste.baille));
          _plusTard(3400, () {
            if (!_occupe) _phil.tourne(PhilVue.face);
          });
        } else if (bien.contains(h)) {
          final gestes = r < 0.5
              ? const [PhilGeste.mange, PhilGeste.baille, PhilGeste.eternue]
              : const [PhilGeste.oui, PhilGeste.coucou, PhilGeste.mange];
          _phil.geste(gestes[_hasard.nextInt(gestes.length)]);
        } else if (r < 0.4) {
          _phil
              .geste(h == PhilHumeur.triste ? PhilGeste.baille : PhilGeste.non);
        }
      }
      _vit();
    });
  }

  static const _cleVisite = 'capy_vue_maison';

  /// Première visite : trois bulles, pas plus.
  Future<void> _visite() async {
    if (widget.reveal < 3) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_cleVisite) ?? false) return;
      await prefs.setBool(_cleVisite, true);
    } catch (_) {
      return;
    }
    const textes = [
      'Ici, c’est chez moi. Mon humeur dépend de tes missions.',
      'Chaque mission te rapporte des pièces.',
      'Tu peux les dépenser dans la boutique !',
    ];
    for (var i = 0; i < textes.length; i++) {
      if (!mounted || !_devant) return;
      final y0 = _y0, bas = _bas;
      PhilSons.joue('bulle', 0.3);
      await Navigator.of(context, rootNavigator: true).push<void>(
        PageRouteBuilder<void>(
          opaque: false,
          barrierColor: const Color(0x57141E14),
          barrierDismissible: true,
          barrierLabel: 'Continuer',
          transitionDuration: const Duration(milliseconds: 150),
          reverseTransitionDuration: const Duration(milliseconds: 120),
          pageBuilder: (context, _, __) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              PhilSons.tap();
              Navigator.of(context).pop();
            },
            child: CapyCadre(
              builder: (context, m) {
                final bulle = CapyEntree.pop(
                  child: CapyBulle(
                    accordCapy(textes[i]),
                    taille: 16.5,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20.0, vertical: 15.0),
                    sous: 'Touche pour continuer',
                  ),
                );
                return Stack(
                  children: [
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: i == 0 ? y0 + 104.0 : null,
                      bottom: switch (i) {
                        0 => null,
                        // Au-dessus de la liste des missions.
                        1 => m.h - (y0 + 438.0 + bas) + 16.0,
                        // Au-dessus de la barre de navigation.
                        _ => 78.0 + m.bas + 20.0,
                      },
                      child: Center(child: bulle),
                    ),
                  ],
                );
              },
            ),
          ),
          transitionsBuilder: (context, a, _, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      );
    }
  }

  // --- Caresse et regard ---

  Offset? _dansLeCadre(Offset global) {
    final box = _cadre.currentContext?.findRenderObject();
    return box is RenderBox && box.attached ? box.globalToLocal(global) : null;
  }

  void _regarde(Offset global) {
    if (_nuit) return;
    final q = _dansLeCadre(global);
    if (q == null) return;
    _phil.regarde((q.dx - 215.0) / 1.3, (q.dy - (_y0 + 240.0 + _bas)) / 1.6);
  }

  void _touche(Offset q) {
    final t = DateTime.now();
    if (t.difference(_derniere).inMilliseconds < 500 || widget.reveal < 1) {
      return;
    }
    _derniere = t;
    _caresses++;
    if (_nuit) {
      // Il ouvre un œil, bâille, puis se rendort.
      _lit
        ..met('etat', 1)
        ..geste(PhilGeste.baille);
      _dit(auHasard(PhilApp.paroles('nuit')));
      PhilSons.vib(const [10]);
      _rendort?.cancel();
      _rendort = Timer(const Duration(milliseconds: 4200), () {
        if (mounted) _lit.met('etat', 0);
      });
      return;
    }
    if (_occupe) return;
    final surprise = _caresses % 5 == 0;
    _phil.geste(surprise ? PhilGeste.surpris : PhilGeste.caresse);
    if (!surprise) _effets.currentState?.coeurs(q, 4);
    PhilSons.joue('caresse', 0.4);
    PhilSons.vib(const [8, 30, 8, 30, 8]);
    if (_caresses.isOdd) _dit(auHasard(PhilApp.paroles('caresse')), 1800);
  }

  // --- S'occuper de lui ---

  Future<void> _ouvreSoins() async {
    final choix = await showCapyFeuille<String>(context,
        builder: (context) => const _FeuilleSoins());
    if (choix == null || !mounted) return;
    switch (choix) {
      case 'respirer':
        return widget.onOnglet(HomeNavTab.breathe);
      case 'manifester':
        return widget.onOnglet(HomeNavTab.manifest);
    }
    if (_nuit) return _dit('Demain, promis. Là, je dors.');
    if (_occupe) return;
    switch (choix) {
      case 'mange':
        _phil.geste(PhilGeste.mange);
        _dit('Miam, de la pastèque !');
        for (final ms in const [1000, 1240, 1480, 1720, 1960]) {
          _plusTard(ms, () {
            PhilSons.joue('pop', 0.16, 1.5);
            PhilSons.vib(const [5]);
          });
        }
      case 'danse':
        _occupe = true;
        _phil.humeur(PhilHumeur.danse);
        _dit('J’adore cette chanson !');
        PhilSons.joue('mission', 0.3);
        _effets.currentState?.feuilles(14);
        _plusTard(6400, _repos);
      case 'sieste':
        _occupe = true;
        _couche
          ..met('etat', 0)
          ..met('decor', 1);
        setState(() {
          _philCache = true;
          _sieste = true;
        });
        _dit('Cinq petites minutes…');
        _plusTard(6000, () {
          _couche.geste('reveil');
          _plusTard(2100, () {
            setState(() {
              _sieste = false;
              _philCache = false;
            });
            _repos();
            _dit('Ça va mieux !');
          });
        });
      case 'balade':
        _occupe = true;
        _phil.humeur(PhilHumeur.marche);
        _dit('Je reviens !');
        unawaited(_balade.forward(from: 0.0).whenComplete(() {
          if (!mounted) return;
          _repos();
          _dit('Quelle belle balade.');
        }));
    }
  }

  /// Fin d'une activité : il reprend l'humeur du jour.
  void _repos() {
    _occupe = false;
    _humeurMontree = null;
    if (mounted) setState(() {});
  }

  Future<void> _ouvreHumeur() => showCapyFeuille<void>(context,
      builder: (context) => const _FeuilleHumeur());

  void _toucheMission(DailyMission mission) {
    if (DailyMissions.instance.isDone(mission)) {
      _dit('C’est déjà fait. Merci !');
      if (!_nuit) _phil.geste(PhilGeste.oui);
      return;
    }
    widget.onOpenMission(mission);
  }

  // --- Dessin ---

  /// Position horizontale de Phil' pendant la balade : il sort à droite et
  /// revient par la gauche.
  (double, bool) _pas(double t) {
    if (t <= 0.0 || t >= 1.0) return (0.0, true);
    if (t < 0.44) return (330.0 * t / 0.44, true);
    if (t < 0.46) return (330.0, false);
    return (-330.0 * (1.0 - (t - 0.46) / 0.54), true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [DailyMissions.instance, PhilShop.instance, homeDecor]),
      builder: (context, _) => CapyCadre(builder: _dessine),
    );
  }

  Widget _dessine(BuildContext context, CapyMesures m) {
    final nuit = _nuit;
    final decor = homeDecor.value;
    final sol = nuit ? kHomeNightGround : decor.ground;
    final bloc = nuit ? kHomeNightBlock : decor.plus;
    final petit = m.petit;
    final bain = decor == HomeDecor.bain && !nuit;
    final zs = bain ? 0.9 : (petit ? 0.68 : 0.75);
    final bas = petit ? -74.0 : 0.0;
    final y0 = m.haut;
    _y0 = y0;
    _bas = bas;
    final origine = y0 + bas;

    final missions = DailyMissions.instance;
    final jour = kDailyMissions;
    final faites = JourneeDePhil.faites;
    final humeur = JourneeDePhil.humeur();
    if (!nuit && !_occupe && _humeurMontree != humeur) {
      _humeurMontree = humeur;
      _phil.humeur(humeur);
    }
    var tenue = tenueDePhil;
    if (bain) {
      tenue = PhilTenue(chapeau: 'serviette', lunettes: tenue.lunettes);
    }
    _phil.tenue(tenue);

    final philHaut =
        bain ? 146.0 + 300.0 * (1.0 - zs) : 118.0 + 298.0 * (1.0 - zs);
    final bulleBas = nuit
        ? 168.0
        : bain
            ? (petit ? 232.0 : 224.0)
            : 158.0 + (1.0 - zs) * 225.0;
    final reste = jour.length - faites;
    // Les missions faites passent en bas de la liste.
    final ordre = [
      ...jour.where((x) => !missions.isDone(x)),
      ...jour.where(missions.isDone),
    ];
    final montre = widget.reveal >= 1;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: nuit || decor.darkTop
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _regarde(e.position),
        onPointerMove: (e) => _regarde(e.position),
        child: ColoredBox(
          color: sol,
          child: Stack(
            key: _cadre,
            clipBehavior: Clip.hardEdge,
            children: [
              // Le lieu.
              Positioned(
                left: 0.0,
                top: origine,
                width: 390.0,
                height: 844.0,
                child: CapyLieu(
                  decor: decor,
                  nuit: nuit,
                  audessus: origine,
                  pose: _arrivee.pose,
                  poseId: _poseId,
                ),
              ),
              // Phil'.
              if (nuit)
                Positioned(
                  left: 99.0,
                  top: origine + 170.0,
                  width: 192.0,
                  height: 243.0,
                  child: Phil(
                    key: const ValueKey('lit'),
                    controller: _lit,
                    planche: 'PhilLit',
                    label: 'Phil’ dort dans son lit',
                  ),
                )
              else
                Positioned(
                  left: 195.0 - 126.0 * zs,
                  top: origine + philHaut,
                  width: 252.0 * zs,
                  height: 308.0 * zs,
                  child: AnimatedOpacity(
                    opacity: montre && !_philCache ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 350),
                    child: AnimatedBuilder(
                      animation: _balade,
                      builder: (context, child) {
                        final (dx, visible) = _pas(_balade.value);
                        return Transform.translate(
                          offset: Offset(dx, 0.0),
                          child: Opacity(
                              opacity: visible ? 1.0 : 0.0, child: child),
                        );
                      },
                      child: ClipRect(
                        clipper: bain
                            ? _SansLeBas(82.0 * zs + (petit ? 14.0 : 0.0))
                            : null,
                        child: Phil(
                          key: const ValueKey('phil'),
                          controller: _phil,
                          humeur: humeur,
                          tenue: tenue,
                        ),
                      ),
                    ),
                  ),
                ),
              if (nuit && !_calme)
                for (var i = 0; i < 3; i++)
                  Positioned(
                    left: 262.0 + i * 9.0,
                    top: origine + 232.0 - i * 22.0,
                    child: _Zz(taille: 17.0 + i * 5.0, retard: i * 0.7),
                  ),
              // La sieste : il se couche sur son coussin.
              if (!nuit)
                Positioned(
                  left: 45.0,
                  top: origine + 258.0,
                  width: 300.0,
                  height: 190.0,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _sieste ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 350),
                      child: _sieste || _philCache
                          ? Phil(
                              controller: _couche,
                              planche: 'PhilCouche',
                              label: 'Phil’ fait la sieste',
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              // Ce qui passe devant lui (le bord du bain).
              if (!nuit && decor.devant != null)
                Positioned(
                  left: 0.0,
                  top: origine,
                  width: 390.0,
                  height: 844.0,
                  child: IgnorePointer(
                    child: Image.asset(decor.devant!,
                        fit: BoxFit.fill, gaplessPlayback: true),
                  ),
                ),
              // Sa bulle.
              if (_bulle != null)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: m.h - (origine + bulleBas),
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedOpacity(
                        opacity: _bulleVisible ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: AnimatedScale(
                          scale: _bulleVisible ? 1.0 : 0.8,
                          duration: const Duration(milliseconds: 200),
                          child: CapyEntree.pop(
                            key: ValueKey(_bulleId),
                            child: CapyBulle(
                              _bulle!,
                              maxWidth: _bulle!.length < 27
                                  ? 270.0
                                  : _bulle!.length < 44
                                      ? 196.0
                                      : 236.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // Zone de caresse.
              Positioned(
                left: 105.0,
                top: origine + 230.0,
                width: 180.0,
                height: 200.0,
                child: Semantics(
                  button: true,
                  label: 'Caresser Phil’',
                  onTap: () => _touche(Offset(195.0, origine + 260.0)),
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      _doigt = e.localPosition;
                      _frotte = 0.0;
                    },
                    onPointerMove: (e) {
                      final avant = _doigt;
                      if (avant == null) return;
                      _frotte += (e.localPosition - avant).distance;
                      _doigt = e.localPosition;
                      if (_frotte > 90.0) {
                        _frotte = 0.0;
                        _touche(
                            e.localPosition + Offset(105.0, origine + 230.0));
                      }
                    },
                    onPointerUp: (e) {
                      if (_frotte < 40.0 && _doigt != null) {
                        _touche(
                            e.localPosition + Offset(105.0, origine + 230.0));
                      }
                      _doigt = null;
                    },
                    onPointerCancel: (_) => _doigt = null,
                  ),
                ),
              ),
              // L'humeur et les missions, qui défilent sur le décor.
              Positioned(
                left: 0.0,
                right: 0.0,
                top: origine + 438.0,
                bottom: 78.0 + m.bas,
                child: AnimatedOpacity(
                  opacity: widget.reveal >= 3 ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 500),
                  child: LayoutBuilder(
                    builder: (context, c) => ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: const [
                          Color(0x00000000),
                          Color(0xFF000000),
                          Color(0xFF000000),
                          Color(0x00000000),
                        ],
                        stops: [
                          0.0,
                          16.0 / r.height,
                          1.0 - 18.0 / r.height,
                          1.0,
                        ],
                      ).createShader(r),
                      child: ListView(
                        padding:
                            const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _BlocHumeur(
                            fond: bloc,
                            nuit: nuit,
                            visage: nuit
                                ? capyImg('visage_dort')
                                : JourneeDePhil.visage(
                                    JourneeDePhil.rang(faites)),
                            jauge: JourneeDePhil.jauge(faites),
                            onTap: _ouvreHumeur,
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(7.0, 15.0, 6.0, 11.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    reste > 0
                                        ? 'Encore $reste mission${reste > 1 ? 's' : ''} aujourd’hui'
                                        : 'Tout est fait, bravo\u00a0!',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: capyTexte(
                                        17.0, FontWeight.w600, Colors.white),
                                  ),
                                ),
                                Semantics(
                                  button: true,
                                  label: 'S’occuper de Phil’',
                                  excludeSemantics: true,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      PhilSons.tap();
                                      _ouvreSoins();
                                    },
                                    child: Container(
                                      width: 32.0,
                                      height: 32.0,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                          color: bloc, shape: BoxShape.circle),
                                      child: const CapyPicto(CapyTrait.plus,
                                          taille: 17.0, couleur: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final mission in ordre)
                            Padding(
                              key: ValueKey(mission),
                              padding: const EdgeInsets.only(bottom: 10.0),
                              child: _LigneMission(
                                mission: mission,
                                faite: missions.isDone(mission),
                                avance: missions.progress(mission),
                                onTap: () => _toucheMission(mission),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: CapyEffets(key: _effets)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coupe le bas de Phil' (il est dans l'eau du bain).
class _SansLeBas extends CustomClipper<Rect> {
  _SansLeBas(this.bas);

  final double bas;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-20.0, -40.0, size.width + 20.0, size.height - bas);

  @override
  bool shouldReclip(_SansLeBas old) => old.bas != bas;
}

/// Le décor d'un lieu, dans un cadre de 390 × 844 sans Phil'.
/// Un lieu où vit Phil' (l'arrière du décor), dans le repère de 390 × 844.
/// La boutique s'en sert aussi pour ses vignettes et ses essayages.
class CapyLieu extends StatelessWidget {
  const CapyLieu({
    super.key,
    required this.decor,
    this.nuit = false,
    this.audessus = 0.0,
    this.meubles,
    this.fige = false,
    this.pose,
    this.poseId = 0,
    this.sursaut,
    this.sursautId = 0,
  });

  final HomeDecor decor;
  final bool nuit;

  /// Hauteur à couvrir au-dessus du cadre (barre d'état).
  final double audessus;

  /// Meubles de la cabane à montrer (essayage), sinon ceux de l'utilisateur.
  final Map<String, String>? meubles;

  /// Vignette : rien ne bouge.
  final bool fige;

  /// Emplacement du meuble qui vient d'être acheté : il tombe en place
  /// (620 ms, après 260 ms). [poseId] change pour rejouer la chute.
  final String? pose;
  final int poseId;

  /// Emplacement du meuble qui change de couleur : petit sursaut (240 ms).
  final String? sursaut;
  final int sursautId;

  @override
  Widget build(BuildContext context) {
    Widget image(String chemin, {bool plein = false}) => Positioned(
          left: 0.0,
          top: plein ? 0.0 : PhilRoom.top,
          width: 390.0,
          height: plein ? 844.0 : PhilRoom.height,
          child: Image.asset(chemin,
              fit: BoxFit.fill,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium),
        );
    Widget ciel(Color couleur) => Positioned(
          left: 0.0,
          top: -audessus - 1.0,
          width: 390.0,
          height: math.max(0.0, audessus) + 2.0,
          child: ColoredBox(color: couleur),
        );
    final calme = fige || MediaQuery.disableAnimationsOf(context);

    final List<Widget> calques;
    if (nuit) {
      calques = [
        ciel(kHomeNightGround),
        image('assets/images/capy/decors/nuit_arriere.webp', plein: true),
      ];
    } else if (decor == HomeDecor.cabane) {
      final shop = PhilShop.instance;
      final room = meubles ?? shop.state.room;
      final pieces = shop.catalog == null ? null : shop.roomOf(room);
      // Le poêle de départ a sa flamme ; un autre meuble la remplace.
      final poele = !room.containsKey('coin');
      calques = [
        if (pieces == null)
          image(decor.image)
        else
          Positioned(
            left: 0.0,
            top: PhilRoom.top,
            child: PhilRoom(
              pieces: pieces,
              k: 1.0,
              wrap: calme
                  ? null
                  : (piece, child) {
                      if (piece.slot == pose) {
                        return _Chute(
                            key: ValueKey('chute-$poseId'), child: child);
                      }
                      if (piece.slot == sursaut) {
                        return _Sursaut(
                            key: ValueKey('sursaut-$sursautId'), child: child);
                      }
                      return child;
                    },
            ),
          ),
        if (poele)
          Positioned.fill(
            child: DecorVivant('cabane',
                seulement: const {'flamme_ext', 'flamme_int'}, fige: fige),
          ),
      ];
    } else {
      calques = [
        if (decor.haut != null) ciel(decor.haut!),
        image(decor.image, plein: decor.plein),
        if (decor.vivant)
          Positioned.fill(child: DecorVivant(decor.name, fige: fige)),
        if (decor == HomeDecor.foret && !fige)
          const Positioned.fill(child: _Pluie()),
      ];
    }
    return Stack(clipBehavior: Clip.none, children: calques);
  }
}

/// Le meuble neuf tombe de 90 points, s'écrase un peu, puis se pose
/// (`p.pose` dans `maison.js`).
class _Chute extends StatelessWidget {
  const _Chute({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 880),
        child: child,
        builder: (context, v, child) {
          // 260 ms d'attente, puis 620 ms.
          final t = Curves.easeOut
              .transform(((v * 880.0 - 260.0) / 620.0).clamp(0.0, 1.0));
          double entre(double a, double b, double u) => a + (b - a) * u;
          final double dy, sx, sy, o;
          if (t < 0.6) {
            final u = t / 0.6;
            dy = entre(-90.0, 0.0, u);
            sx = entre(1.06, 1.04, u);
            sy = entre(1.06, 0.92, u);
            o = u;
          } else if (t < 0.8) {
            final u = (t - 0.6) / 0.2;
            dy = 0.0;
            sx = entre(1.04, 0.98, u);
            sy = entre(0.92, 1.04, u);
            o = 1.0;
          } else {
            final u = (t - 0.8) / 0.2;
            dy = 0.0;
            sx = entre(0.98, 1.0, u);
            sy = entre(1.04, 1.0, u);
            o = 1.0;
          }
          return Opacity(
            opacity: o,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(0.0, dy, 0.0, 1.0)
                ..scaleByDouble(sx, sy, 1.0, 1.0),
              child: child,
            ),
          );
        },
      );
}

/// Changement de couleur : 0,96, puis 1,03, puis 1 (240 ms).
class _Sursaut extends StatelessWidget {
  const _Sursaut({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 240),
        child: child,
        builder: (context, t, child) => Transform.scale(
          scale: t < 0.5
              ? 0.96 + 0.07 * (t / 0.5)
              : 1.03 - 0.03 * ((t - 0.5) / 0.5),
          child: child,
        ),
      );
}

/// Morceaux animés d'un décor (`phil_decor_vivant.json`) : flammes, nuages,
/// reflets, lucioles. 60 images par seconde, en boucle.
class DecorVivant extends StatefulWidget {
  const DecorVivant(this.decor, {super.key, this.seulement, this.fige = false});

  final String decor;
  final Set<String>? seulement;

  /// Vignette : les morceaux sont posés, sans bouger.
  final bool fige;

  @override
  State<DecorVivant> createState() => _DecorVivantState();
}

class _DecorVivantState extends State<DecorVivant>
    with SingleTickerProviderStateMixin {
  final _temps = ValueNotifier(0.0);
  late final Ticker _ticker =
      createTicker((d) => _temps.value = d.inMicroseconds / 1e6);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final calme = widget.fige || MediaQuery.disableAnimationsOf(context);
    if (calme && _ticker.isActive) _ticker.stop();
    if (!calme && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _temps.dispose();
    super.dispose();
  }

  static double _valeur(List piste, double image) {
    var avant = piste.first as List;
    for (final cle in piste) {
      final c = cle as List;
      if ((c[0] as num) >= image) {
        final a = (avant[0] as num).toDouble(), b = (c[0] as num).toDouble();
        final u = b == a ? 0.0 : (image - a) / (b - a);
        return (avant[1] as num) + ((c[1] as num) - (avant[1] as num)) * u;
      }
      avant = c;
    }
    return (avant[1] as num).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final morceaux = [
      for (final m
          in (PhilApp.vivant[widget.decor] as Map?)?['morceaux'] as List? ??
              const [])
        if (widget.seulement?.contains((m as Map)['id']) ?? true) m as Map,
    ];
    if (morceaux.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final m in morceaux)
              () {
                final r = [
                  for (final v in m['rect'] as List) (v as num).toDouble()
                ];
                final p = m['pivot'] as List?;
                final pivot = p == null
                    ? Offset(r[2] / 2.0, r[3] / 2.0)
                    : Offset((p[0] as num) - r[0], (p[1] as num) - r[1]);
                final pistes = m['pistes'] as Map? ?? const {};
                final duree = (m['duree_images'] as num?)?.toDouble() ?? 60.0;
                final image = Image.asset('$kHomeV2Dir/vivant/${m['image']}',
                    fit: BoxFit.fill, gaplessPlayback: true);
                return Positioned(
                  left: r[0],
                  top: r[1],
                  width: r[2],
                  height: r[3],
                  child: ValueListenableBuilder<double>(
                    valueListenable: _temps,
                    child: image,
                    builder: (context, t, child) {
                      final i = (t * 60.0) % duree;
                      double v(String nom, double defaut) => pistes[nom] is List
                          ? _valeur(pistes[nom] as List, i)
                          : defaut;
                      final transform = Matrix4.identity()
                        ..translateByDouble(v('dx', 0.0) + pivot.dx,
                            v('dy', 0.0) + pivot.dy, 0.0, 1.0)
                        ..rotateZ(v('r', 0.0) * math.pi / 180.0)
                        ..scaleByDouble(v('sx', 100.0) / 100.0,
                            v('sy', 100.0) / 100.0, 1.0, 1.0)
                        ..translateByDouble(-pivot.dx, -pivot.dy, 0.0, 1.0);
                      return Opacity(
                        opacity: v('o', 1.0).clamp(0.0, 1.0),
                        child: Transform(transform: transform, child: child),
                      );
                    },
                  ),
                );
              }(),
          ],
        ),
      ),
    );
  }
}

/// La pluie de la forêt : 22 gouttes.
class _Pluie extends StatefulWidget {
  const _Pluie();

  @override
  State<_Pluie> createState() => _PluieState();
}

class _PluieState extends State<_Pluie> with SingleTickerProviderStateMixin {
  final _temps = ValueNotifier(0.0);
  late final Ticker _ticker =
      createTicker((d) => _temps.value = d.inMicroseconds / 1e6);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final calme = MediaQuery.disableAnimationsOf(context);
    if (calme && _ticker.isActive) _ticker.stop();
    if (!calme && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ClipRect(
          child:
              CustomPaint(size: Size.infinite, painter: _PluiePainter(_temps)),
        ),
      );
}

class _PluiePainter extends CustomPainter {
  _PluiePainter(this.temps) : super(repaint: temps);

  final ValueNotifier<double> temps;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(const Rect.fromLTWH(0.0, -70.0, 390.0, 520.0));
    final p = Paint()..color = const Color(0x8CCFE6E2);
    for (var i = 0; i < 22; i++) {
      final duree = 0.75 + (i % 5) * 0.09;
      final u = ((temps.value + i * 0.13) / duree) % 1.0;
      final x = (i * 53) % 390 - 14.0 * u;
      final y = -30.0 + 460.0 * u;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, 2.5, 16.0), const Radius.circular(2.0)),
          p);
    }
  }

  @override
  bool shouldRepaint(_PluiePainter old) => false;
}

/// Un « z » qui monte au-dessus du lit.
class _Zz extends StatefulWidget {
  const _Zz({required this.taille, required this.retard});

  final double taille;
  final double retard;

  @override
  State<_Zz> createState() => _ZzState();
}

class _ZzState extends State<_Zz> with SingleTickerProviderStateMixin {
  late final _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(Duration(milliseconds: (widget.retard * 1000).round()), () {
      if (mounted) _c.repeat();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          final o = !_c.isAnimating
              ? 0.0
              : t < 0.25
                  ? t / 0.25
                  : t < 0.7
                      ? 1.0
                      : 1.0 - (t - 0.7) / 0.3;
          return Opacity(
            opacity: o.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(14.0 * t, 8.0 - 42.0 * t),
              child: Transform.scale(scale: 0.6 + 0.55 * t, child: child),
            ),
          );
        },
        child: ExcludeSemantics(
          child: Text('z',
              textScaler: TextScaler.noScaling,
              style: capyTexte(widget.taille, FontWeight.w700, Colors.white)),
        ),
      );
}

class _BlocHumeur extends StatelessWidget {
  const _BlocHumeur({
    required this.fond,
    required this.nuit,
    required this.visage,
    required this.jauge,
    required this.onTap,
  });

  final Color fond;
  final bool nuit;
  final String visage;
  final double jauge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilSons.tap();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          padding: const EdgeInsets.fromLTRB(14.0, 11.0, 18.0, 12.0),
          decoration: BoxDecoration(
              color: fond, borderRadius: BorderRadius.circular(27.0)),
          child: Row(
            children: [
              Container(
                width: 52.0,
                height: 52.0,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                child: Image.asset(visage, width: 42.0, gaplessPlayback: true),
              ),
              const SizedBox(width: 14.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nuit ? 'Phil’ se repose' : 'Humeur de Phil’',
                        style: capyTexte(15.0, FontWeight.w600, Colors.white)),
                    const SizedBox(height: 6.0),
                    CapyJauge(
                      valeur: jauge,
                      couleur: nuit
                          ? const Color(0xFF8FA0EA)
                          : const Color(0xFFFFB42E),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une mission : icône, titre, avancement, pièces, case à cocher.
class _LigneMission extends StatelessWidget {
  const _LigneMission({
    required this.mission,
    required this.faite,
    required this.avance,
    required this.onTap,
  });

  final DailyMission mission;
  final bool faite;
  final int avance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enCours = !faite && mission.target > 1 && avance > 0;
    return CapyLigne(
      onTap: onTap,
      label: '${mission.shortTitle}'
          '${faite ? ', faite' : ', ${mission.points} pièces'}'
          '${enCours ? ', $avance sur ${mission.target}' : ''}',
      opacite: faite ? 0.72 : 1.0,
      taille: 15.3,
      gap: 9.0,
      padding: const EdgeInsets.fromLTRB(10.0, 7.0, 11.0, 9.0),
      avant: CapyTuile(capyIcone('mission_${mission.name}'), taille: 46.0),
      titre: mission.shortTitle,
      uneLigne: true,
      sous: enCours ? '$avance sur ${mission.target}' : null,
      apres: [
        if (!faite)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${mission.points}',
                  style: capyTexte(15.5, FontWeight.w600, kCapyGris)),
              const SizedBox(width: 4.0),
              Image.asset(capyImg('piece_plate'), width: 23.0, height: 23.0),
            ],
          ),
        Container(
          width: 42.0,
          height: 42.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: faite ? kCapyVert : const Color(0xFFF1EFEA),
            borderRadius: BorderRadius.circular(15.0),
            boxShadow: [
              BoxShadow(
                color: faite ? kCapyVertOmbre : const Color(0xFFDAD7D0),
                offset: const Offset(0.0, 4.0),
              ),
            ],
          ),
          child: CapyPicto(CapyTrait.coche,
              couleur: faite ? Colors.white : const Color(0xFFC9C4BA)),
        ),
      ],
    );
  }
}

/// « L'humeur de Phil' » : les cinq visages, celui du moment entouré.
class _FeuilleHumeur extends StatelessWidget {
  const _FeuilleHumeur();

  @override
  Widget build(BuildContext context) {
    final n = JourneeDePhil.faites, t = JourneeDePhil.total;
    final k = JourneeDePhil.rang(n);
    const noms = ['Triste', 'Ronchon', 'Content', 'Joyeux', 'Aux anges'];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('L’humeur de Phil’', textAlign: TextAlign.center, style: capyH2),
        Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 18.0),
          child: Text(
            'Elle suit tes missions du jour. '
            '${n >= t ? 'Là, il est aux anges\u00a0!' : 'Encore ${t - n}, et il sera aux anges.'}',
            textAlign: TextAlign.center,
            style: capyP.copyWith(color: kCapyGris),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 22.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 5; i++)
                SizedBox(
                  width: 62.0,
                  child: Column(
                    children: [
                      Container(
                        width: 58.0,
                        height: 58.0,
                        margin: const EdgeInsets.only(bottom: 6.0),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == k
                              ? const Color(0xFFFFE5A0)
                              : const Color(0xFFF2ECE0),
                          boxShadow: i == k
                              ? const [
                                  BoxShadow(
                                      color: kCapyJaune, spreadRadius: 3.5),
                                ]
                              : null,
                        ),
                        child: Opacity(
                          opacity: i > k ? 0.45 : 1.0,
                          child:
                              Image.asset(JourneeDePhil.visage(i), width: 46.0),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(noms[i],
                            maxLines: 1,
                            style: capyTexte(
                                12.5,
                                i == k ? FontWeight.w700 : FontWeight.w500,
                                i == k ? kCapyInk : kCapyGris)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        CapyBouton('Compris', onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}

/// « S'occuper de Phil' » : quatre petits plaisirs, et deux exercices sans
/// pièces.
class _FeuilleSoins extends StatelessWidget {
  const _FeuilleSoins();

  @override
  Widget build(BuildContext context) {
    const soins = [
      ('mange', 'Goûter', 'p_mange'),
      ('danse', 'Danser', 'p_danse'),
      ('sieste', 'Sieste', 'p_sieste'),
      ('balade', 'Balade', 'p_debout'),
    ];
    const exercices = [
      ('respirer', 'Respirer un moment', 'mission_breathing'),
      ('manifester', 'Écrire dans le carnet', 'mission_gratitude'),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('S’occuper de Phil’', textAlign: TextAlign.center, style: capyH2),
        Padding(
          padding: const EdgeInsets.only(top: 6.0, bottom: 16.0),
          child: Text('Juste pour le plaisir.',
              textAlign: TextAlign.center,
              style: capyP.copyWith(color: kCapyGris)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 22.0),
          child: Row(
            children: [
              for (final (i, s) in soins.indexed) ...[
                if (i > 0) const SizedBox(width: 10.0),
                Expanded(
                  child: CapyRelief(
                    onTap: () => Navigator.of(context).pop(s.$1),
                    label: s.$2,
                    rayon: 22.0,
                    creux: 4.0,
                    ombre: const Color(0xFFE6DFD0),
                    padding: const EdgeInsets.fromLTRB(4.0, 9.0, 4.0, 9.0),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 66.0,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                  maxHeight: 66.0, maxWidth: 64.0),
                              child: Image.asset(capyImg(s.$3),
                                  fit: BoxFit.contain),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(s.$2,
                            maxLines: 1,
                            style: capyTexte(13.5, FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4.0, 0.0, 4.0, 10.0),
          child: Text('Autres exercices, sans pièces',
              style: capyH2.copyWith(fontSize: 16.0)),
        ),
        for (final (i, e) in exercices.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: i == 0 ? 9.0 : 4.0),
            child: CapyLigne(
              onTap: () => Navigator.of(context).pop(e.$1),
              minHeight: 60.0,
              avant: CapyTuile(capyIcone(e.$3), taille: 42.0),
              titre: e.$2,
              apres: const [CapySuite()],
            ),
          ),
      ],
    );
  }
}
