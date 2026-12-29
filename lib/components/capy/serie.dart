import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/backend/phil_coins.dart';
import '/backend/phil_serie.dart';
import 'capy_donnees.dart';
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'phil.dart';

/// La série de jours (`docs/phil/app/prototype/serie.js`) : la fête de la
/// première mission du jour, le cadeau d'un palier, et l'écran « Ta série »
/// avec les jours de repos et le calendrier.

const _orange = Color(0xFFFF8A4C);
const _orangeOmbre = Color(0xFFD8682D);
const _creme = Color(0xFFEFECE5);
const _repos = Color(0xFFCFEAF6);
const _reposTrait = Color(0xFF3D9CCB);
const _ambre = Color(0xFFFFB42E);

String _s(int n) => n > 1 ? 's' : '';

/// Le flocon d'un jour de repos.
class _Flocon extends StatelessWidget {
  const _Flocon(this.taille);

  final double taille;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(taille), painter: _FloconPainter());
}

class _FloconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24.0;
    final trait = Paint()
      ..color = _reposTrait
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8 * k
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset(12 * k, 3 * k), Offset(12 * k, 21 * k), trait)
      ..drawLine(Offset(4 * k, 7.5 * k), Offset(20 * k, 16.5 * k), trait)
      ..drawLine(Offset(20 * k, 7.5 * k), Offset(4 * k, 16.5 * k), trait);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Les sept jours de la semaine en cours, de lundi à dimanche : une flamme
/// pour un jour fait, un flocon pour un jour de repos, aujourd'hui entouré.
/// [clair] : sur un fond de couleur. [attend] : la flamme d'aujourd'hui
/// n'est pas encore posée (elle arrive avec un rebond quand il repasse à
/// faux).
class SemaineSerie extends StatelessWidget {
  const SemaineSerie({super.key, this.clair = false, this.attend = false});

  final bool clair;
  final bool attend;

  static const _lettres = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PhilSerie.instance,
      builder: (context, _) {
        final etat = PhilSerie.instance.etat;
        final aujourdhui = jourDe(DateTime.now());
        final lundi = aujourdhui
            .subtract(Duration(days: aujourdhui.weekday - DateTime.monday));
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 7; i++)
              _Jour(
                lettre: _lettres[i],
                etat: etat.etat(lundi.add(Duration(days: i))),
                aujourdhui: lundi.add(Duration(days: i)) == aujourdhui,
                clair: clair,
                attend: attend,
              ),
          ],
        );
      },
    );
  }
}

class _Jour extends StatefulWidget {
  const _Jour({
    required this.lettre,
    required this.etat,
    required this.aujourdhui,
    required this.clair,
    required this.attend,
  });

  final String lettre;
  final JourSerie? etat;
  final bool aujourdhui, clair, attend;

  @override
  State<_Jour> createState() => _JourState();
}

class _JourState extends State<_Jour> with SingleTickerProviderStateMixin {
  late final _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420), value: 1.0);

  @override
  void didUpdateWidget(_Jour ancien) {
    super.didUpdateWidget(ancien);
    if (widget.aujourdhui && ancien.attend && !widget.attend) {
      _pop.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final fait = w.etat == JourSerie.fait;
    final repos = w.etat == JourSerie.repos;
    final flamme = fait && !(w.attend && w.aujourdhui);
    final fond = fait
        ? (w.clair ? Colors.white : const Color(0xFFFFE3CF))
        : repos
            ? _repos
            : w.clair
                ? Colors.white.withValues(alpha: 0.25)
                : _creme;
    return Semantics(
      label: fait
          ? 'Jour fait'
          : repos
              ? 'Jour de repos'
              : null,
      child: SizedBox(
        width: 38.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pop,
              builder: (context, child) {
                // 0,4 → 1,25 → 1, avec rebond.
                final t = _pop.value;
                final s = t >= 1.0
                    ? 1.0
                    : t < 0.5
                        ? 0.4 + 0.85 * Curves.easeOut.transform(t * 2.0)
                        : 1.25 -
                            0.25 * Curves.easeInOut.transform(t * 2.0 - 1.0);
                return Transform.scale(scale: s, child: child);
              },
              child: Container(
                width: 36.0,
                height: 36.0,
                margin: const EdgeInsets.only(bottom: 5.0),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: fond,
                  borderRadius: BorderRadius.circular(13.0),
                  border: w.aujourdhui && w.etat == null
                      ? Border.all(
                          color: w.clair ? Colors.white : _ambre, width: 2.5)
                      : null,
                ),
                child: flamme
                    ? Image.asset(capyIcone('haut_flamme'), width: 30.0)
                    : repos
                        ? const _Flocon(20.0)
                        : null,
              ),
            ),
            Text(
              w.lettre,
              textScaler: TextScaler.noScaling,
              style: capyTexte(
                  12.5,
                  w.aujourdhui ? FontWeight.w700 : FontWeight.w600,
                  w.clair
                      ? Colors.white
                      : w.aujourdhui
                          ? kCapyInk
                          : kCapyGris),
            ),
          ],
        ),
      ),
    );
  }
}

/// Après une mission : si c'est la première de la journée, la flamme
/// s'allume et la série gagne un jour ; à un palier, Phil' reçoit son cadeau.
Future<void> feteSerieDuJour(BuildContext context) async {
  final serie = PhilSerie.instance;
  final avant = serie.aFeter;
  if (avant == null) return;
  final nav = Navigator.of(context, rootNavigator: true);
  await nav.push<void>(
      capyRoute((_) => _SerieFete(avant: avant), venue: CapyVenue.fondu));
  serie.feteMontree();
}

class _SerieFete extends StatefulWidget {
  const _SerieFete({required this.avant});

  /// La série avant la mission du jour.
  final int avant;

  @override
  State<_SerieFete> createState() => _SerieFeteState();
}

class _SerieFeteState extends State<_SerieFete>
    with SingleTickerProviderStateMixin {
  final _flamme = PhilController();
  final _timers = <Timer>[];
  late final _nombre = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 620));
  late final int _n = PhilSerie.instance.etat.serie;
  late final Palier? _palier = _trouvePalier();
  late final Palier? _prochain =
      PhilApp.paliers.where((p) => p.jours > _n).firstOrNull;
  bool _titre = false;
  bool _jour = false;
  bool _bouton = false;
  bool _sorti = false;

  Palier? _trouvePalier() {
    final paliers = PhilApp.paliers;
    final seuil =
        PhilSerie.instance.etat.palierAOffrir(paliers.map((p) => p.jours));
    return paliers.where((p) => p.jours == seuil).firstOrNull;
  }

  void _plusTard(int ms, VoidCallback f) =>
      _timers.add(Timer(Duration(milliseconds: ms), () {
        if (mounted) f();
      }));

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['mission', 'coche', 'achat']);
    _flamme.met('allumee', false);
    _plusTard(650, () {
      _flamme
        ..met('allumee', true)
        ..geste('allume');
      PhilSons.joue('mission', 0.5);
      PhilSons.vib(const [30, 50, 80]);
    });
    _plusTard(1080, () => _nombre.forward());
    _plusTard(1340, () => setState(() => _titre = true));
    _plusTard(1850, () {
      setState(() => _jour = true);
      PhilSons.joue('coche', 0.45);
      PhilSons.vib(const [16]);
    });
    _plusTard(2150, () => setState(() => _bouton = true));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_sorti || !_bouton) return;
    _sorti = true;
    final p = _palier;
    if (p != null) {
      // Le cadeau est acquis dès maintenant, quoi qu'il arrive ensuite.
      await PhilSerie.instance.palierOffert(p.jours);
      await offreArticle(p.emplacement, p.article);
      await PhilCoins.instance
          .earnBonus('palier_${p.jours}', p.pieces, hold: true);
      if (mounted) await showPalierFete(context, p);
      PhilCoins.instance.release('palier_${p.jours}');
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    final p = _palier, pro = _prochain;
    final reste = pro == null ? 0 : pro.jours - n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _continue();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: _orange,
          child: CapyCadre(
            builder: (context, c) {
              final h = c.h;
              final fy = h * 0.10 + c.haut * 0.5;
              final fh = (h * 0.37).clamp(0.0, 312.0);
              return Stack(
                children: [
                  const Positioned.fill(child: CapyRayons(opacite: 0.13)),
                  Positioned(
                    left: 195.0 - fh / 2.6,
                    top: fy,
                    width: fh / 1.3,
                    height: fh,
                    child: Phil(
                      controller: _flamme,
                      fichier: 'effets',
                      planche: 'Flamme',
                      label: 'Flamme de la série',
                    ),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: fy + fh - 6.0,
                    height: 88.0,
                    child: AnimatedBuilder(
                      animation: _nombre,
                      builder: (context, _) {
                        // L'ancien nombre s'en va (160 ms), le nouveau
                        // arrive d'en bas avec un rebond (460 ms).
                        final t = _nombre.value * 620.0;
                        final double dy, s, o;
                        final int valeur;
                        if (t < 160.0) {
                          final u = t / 160.0;
                          valeur = widget.avant;
                          dy = -40.0 * u;
                          s = 1.0 - 0.1 * u;
                          o = 1.0 - u;
                        } else {
                          final u =
                              Curves.easeOut.transform((t - 160.0) / 460.0);
                          valeur = n;
                          if (u < 0.6) {
                            final v = u / 0.6;
                            dy = 50.0 - 58.0 * v;
                            s = 0.6 + 0.56 * v;
                            o = v;
                          } else {
                            final v = (u - 0.6) / 0.4;
                            dy = -8.0 + 8.0 * v;
                            s = 1.16 - 0.16 * v;
                            o = 1.0;
                          }
                        }
                        return Opacity(
                          opacity: o.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0.0, dy),
                            child: Transform.scale(
                              scale: s,
                              child: Text(
                                '$valeur',
                                textAlign: TextAlign.center,
                                textScaler: TextScaler.noScaling,
                                style: capyTexte(88.0, FontWeight.w700,
                                        Colors.white, 1.0)
                                    .copyWith(fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ]),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: fy + fh + 86.0,
                    child: AnimatedSlide(
                      offset: Offset(0.0, _titre ? 0.0 : 0.5),
                      duration: const Duration(milliseconds: 350),
                      child: AnimatedOpacity(
                        opacity: _titre ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 350),
                        child: Text('jour${_s(n)} avec Phil’',
                            textAlign: TextAlign.center,
                            style: capyH2.copyWith(
                                fontSize: 22.0, color: Colors.white)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24.0,
                    right: 24.0,
                    bottom: 122.0 + c.bas * 0.5,
                    child: CapyEntree(
                      delai: const Duration(milliseconds: 900),
                      child: Container(
                        padding:
                            const EdgeInsets.fromLTRB(14.0, 16.0, 14.0, 14.0),
                        decoration: BoxDecoration(
                          color: const Color(0x47A03C0F),
                          borderRadius: BorderRadius.circular(28.0),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SemaineSerie(clair: true, attend: !_jour),
                            const SizedBox(height: 12.0),
                            Text(
                              p != null
                                  ? 'Palier atteint, un cadeau t’attend\u00a0!'
                                  : pro != null
                                      ? 'Encore $reste jour${_s(reste)} avant '
                                          'ton prochain cadeau.'
                                      : 'Tu as tous les cadeaux. Respect\u00a0!',
                              textAlign: TextAlign.center,
                              style: capyP.copyWith(
                                  fontSize: 14.5, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24.0,
                    right: 24.0,
                    bottom: 42.0 + c.bas * 0.5,
                    child: IgnorePointer(
                      ignoring: !_bouton,
                      child: AnimatedOpacity(
                        opacity: _bouton ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 300),
                        child: CapyBouton(
                          p != null ? 'Voir mon cadeau' : 'Continuer',
                          style: CapyBoutonStyle.blanc,
                          onTap: _continue,
                          enfant: Text(
                            p != null ? 'Voir mon cadeau' : 'Continuer',
                            style: capyTexte(
                                17.5, FontWeight.w700, const Color(0xFFB8471C)),
                          ),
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

/// Le cadeau d'un palier : le paquet s'ouvre, Phil' essaie son nouveau
/// vêtement. « Le lui mettre » : il le garde sur lui.
Future<void> showPalierFete(BuildContext context, Palier palier) =>
    Navigator.of(context, rootNavigator: true).push<void>(
        capyRoute((_) => _PalierFete(palier: palier), venue: CapyVenue.fondu));

class _PalierFete extends StatefulWidget {
  const _PalierFete({required this.palier});

  final Palier palier;

  @override
  State<_PalierFete> createState() => _PalierFeteState();
}

class _PalierFeteState extends State<_PalierFete> {
  final _cadeau = PhilController();
  final _phil = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  final _timers = <Timer>[];
  late final PhilTenue _tenue = tenueDePhil;
  bool _ouvert = false;
  bool _essaie = false;
  bool _texte = false;
  bool _bouton = false;
  bool _sorti = false;

  void _plusTard(int ms, VoidCallback f) =>
      _timers.add(Timer(Duration(milliseconds: ms), () {
        if (mounted) f();
      }));

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['achat']);
    _plusTard(1700, _ouvre);
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _ouvre() {
    if (_ouvert) return;
    setState(() => _ouvert = true);
    final p = widget.palier;
    _cadeau.geste('ouvre');
    PhilSons.joue('achat', 0.5);
    PhilSons.vib(const [20, 60, 90]);
    _plusTard(800, () {
      setState(() => _essaie = true);
      _effets.currentState?.feuilles(28);
      // Le temps que Phil' soit à l'écran.
      _plusTard(60, () => _phil.geste('essaye'));
      _plusTard(480, () => _phil.tenue(_tenue.avec(p.emplacement, p.article)));
      _plusTard(700, () => setState(() => _texte = true));
      _plusTard(1000, () => setState(() => _bouton = true));
      _plusTard(2100, () => _phil.geste('joie'));
    });
  }

  Future<void> _met() async {
    if (_sorti || !_bouton) return;
    _sorti = true;
    final p = widget.palier;
    await porteArticle(p.emplacement, p.article);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palier;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _bouton ? _met() : _ouvre();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: const Color(0xFF7F8FDC),
          child: CapyCadre(
            builder: (context, c) {
              final h = c.h;
              return Stack(
                children: [
                  const Positioned.fill(child: CapyRayons(opacite: 0.15)),
                  Positioned(
                    left: 24.0,
                    right: 24.0,
                    top: h * 0.09 + c.haut * 0.5,
                    child: CapyEntree(
                      child: Text('${p.duree} ensemble\u00a0!',
                          textAlign: TextAlign.center,
                          style: capyH1.copyWith(
                              fontSize: 29.0, color: Colors.white)),
                    ),
                  ),
                  if (_essaie)
                    Positioned(
                      left: 45.0,
                      top: h * 0.5 - 250.0,
                      width: 300.0,
                      height: 300.0 * 1.2222,
                      child: Phil(
                        controller: _phil,
                        humeur: PhilHumeur.joyeux,
                        tenue: _tenue,
                        label: 'Phil’ essaie son cadeau',
                      ),
                    ),
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    bottom: 134.0 + c.bas * 0.5,
                    child: AnimatedSlide(
                      offset: Offset(0.0, _texte ? 0.0 : 0.6),
                      duration: const Duration(milliseconds: 350),
                      child: AnimatedOpacity(
                        opacity: _texte ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 350),
                        child: Text(
                            '${p.nom}, et ${p.pieces} pièce${_s(p.pieces)}',
                            textAlign: TextAlign.center,
                            style:
                                capyTexte(18.0, FontWeight.w600, Colors.white)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 24.0,
                    right: 24.0,
                    bottom: 42.0 + c.bas * 0.5,
                    child: IgnorePointer(
                      ignoring: !_bouton,
                      child: AnimatedOpacity(
                        opacity: _bouton ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 300),
                        child: CapyBouton('Le lui mettre', onTap: _met),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 75.0,
                    top: h * 0.5 - 190.0,
                    width: 240.0,
                    height: 350.0,
                    child: IgnorePointer(
                      ignoring: _essaie,
                      child: AnimatedOpacity(
                        opacity: _essaie ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 300),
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

/// Ouvre l'écran « Ta série » (il monte du bas).
Future<void> showSerie(BuildContext context) =>
    Navigator.of(context, rootNavigator: true)
        .push<void>(capyRoute((_) => const SerieEcran(), venue: CapyVenue.bas));

class SerieEcran extends StatefulWidget {
  const SerieEcran({super.key});

  @override
  State<SerieEcran> createState() => _SerieEcranState();
}

class _SerieEcranState extends State<SerieEcran> {
  final _flamme = PhilController();
  Timer? _t;
  late DateTime _mois;

  static const _moisNoms = [
    'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet', //
    'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
  ];

  @override
  void initState() {
    super.initState();
    final j = DateTime.now();
    _mois = DateTime(j.year, j.month, 1);
    final serie = PhilSerie.instance;
    unawaited(serie.metAJour());
    final etat = serie.etat;
    _flamme.met('allumee', serie.montree > 0);
    if (etat.faitLe(j)) {
      _t = Timer(const Duration(milliseconds: 420), () {
        if (mounted) _flamme.geste('allume');
      });
    }
    serie.addListener(_change);
  }

  void _change() {
    _flamme.met('allumee', PhilSerie.instance.montree > 0);
  }

  @override
  void dispose() {
    PhilSerie.instance.removeListener(_change);
    _t?.cancel();
    super.dispose();
  }

  void _autreMois(int sens) {
    setState(() => _mois = DateTime(_mois.year, _mois.month + sens, 1));
    unawaited(PhilSerie.instance.chargeJours(_mois));
  }

  Future<void> _ouvreRepos() async {
    await showCapyFeuille<void>(context, builder: (_) => const _FeuilleRepos());
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: _orange,
        child: CapyCadre(
          builder: (context, c) => ListenableBuilder(
            listenable: PhilSerie.instance,
            builder: (context, _) {
              final serie = PhilSerie.instance;
              final etat = serie.etat;
              final n = serie.montree;
              final fait = etat.faitLe(DateTime.now());
              return Stack(
                children: [
                  Positioned.fill(
                    child: SingleChildScrollView(
                      padding:
                          EdgeInsets.fromLTRB(20.0, c.haut, 20.0, 40.0 + c.bas),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 32.0),
                            child: Text('Ta série',
                                textAlign: TextAlign.center,
                                style: capyH2.copyWith(
                                    color: Colors.white, height: 1.185)),
                          ),
                          _entete(n),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Text(
                              fait
                                  ? 'C’est fait pour aujourd’hui. À demain\u00a0!'
                                  : n > 0
                                      ? 'Fais une mission aujourd’hui pour '
                                          'garder ta flamme.'
                                      : 'Fais une mission pour allumer ta '
                                          'flamme.',
                              textAlign: TextAlign.center,
                              style: capyP.copyWith(color: Colors.white),
                            ),
                          ),
                          const _Carte(
                            padding:
                                EdgeInsets.fromLTRB(14.0, 16.0, 14.0, 14.0),
                            child: SemaineSerie(),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _Carte(
                                    padding: const EdgeInsets.all(14.0),
                                    child: _chiffre(
                                        '${etat.record}', 'Ton record'),
                                  ),
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: CapyRelief(
                                    onTap: _ouvreRepos,
                                    label: '${etat.repos} '
                                        'jour${_s(etat.repos)} de repos',
                                    rayon: 26.0,
                                    ombre: _orangeOmbre,
                                    padding: const EdgeInsets.all(14.0),
                                    child: _chiffre(
                                      '${etat.repos}',
                                      'Jour${_s(etat.repos)} de repos',
                                      apres: const _Flocon(22.0),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _cadeaux(etat, n),
                          const SizedBox(height: 14.0),
                          _calendrier(etat),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16.0,
                    top: 22.0 + c.haut,
                    child: CapyRond(CapyTrait.ferme,
                        label: 'Fermer',
                        onTap: () => Navigator.of(context).pop()),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// La flamme et le nombre de jours.
  Widget _entete(int n) => SizedBox(
        height: 184.0,
        child: Transform.translate(
          offset: const Offset(-7.0, 2.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 142.0,
                height: 184.0,
                child: Phil(
                  controller: _flamme,
                  fichier: 'effets',
                  planche: 'Flamme',
                  label: 'Flamme',
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$n',
                      textScaler: TextScaler.noScaling,
                      style:
                          capyTexte(74.0, FontWeight.w700, Colors.white, 1.0)),
                  Text('jour${_s(n)} avec Phil’',
                      style: capyTexte(18.0, FontWeight.w600, Colors.white)),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _chiffre(String valeur, String sous, {Widget? apres}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(valeur, style: capyTexte(24.0, FontWeight.w700)),
              if (apres != null) ...[const SizedBox(width: 7.0), apres],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child:
                Text(sous, style: capyTexte(13.5, FontWeight.w500, kCapyGris)),
          ),
        ],
      );

  Widget _cadeaux(SerieEtat etat, int n) {
    final paliers = PhilApp.paliers;
    return _Carte(
      padding: const EdgeInsets.fromLTRB(16.0, 18.0, 16.0, 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tes cadeaux', style: capyTexte(16.5, FontWeight.w700)),
          const SizedBox(height: 14.0),
          for (final (i, p) in paliers.indexed)
            Builder(builder: (context) {
              final ok =
                  etat.paliers.contains(p.jours) || etat.record >= p.jours;
              final avant = i == 0 ? 0 : paliers[i - 1].jours;
              final part =
                  ok ? 1.0 : ((n - avant) / (p.jours - avant)).clamp(0.0, 1.0);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 7.0),
                child: Row(
                  children: [
                    Container(
                      width: 58.0,
                      height: 58.0,
                      alignment: Alignment.center,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: ok ? const Color(0xFFFFE7A8) : _creme,
                        borderRadius: BorderRadius.circular(19.0),
                      ),
                      child: Opacity(
                        opacity: ok ? 1.0 : 0.55,
                        child: Image.asset(p.image, width: 56.0),
                      ),
                    ),
                    const SizedBox(width: 14.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(p.nom,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: capyTexte(15.0, FontWeight.w600)),
                          Container(
                            height: 10.0,
                            margin: const EdgeInsets.only(top: 7.0),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: _creme,
                              borderRadius: BorderRadius.circular(5.0),
                            ),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: part,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _orange,
                                  borderRadius: BorderRadius.circular(5.0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14.0),
                    SizedBox(
                      width: 62.0,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ok
                            ? Semantics(
                                label: 'Reçu',
                                child: const CapyPicto(CapyTrait.coche,
                                    couleur: Color(0xFF43A566), epais: 3.6),
                              )
                            : Text(p.duree,
                                textAlign: TextAlign.right,
                                style: capyTexte(
                                    13.0, FontWeight.w600, kCapyGris)),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _calendrier(SerieEtat etat) {
    final a = _mois.year, m = _mois.month;
    final decalage = (DateTime(a, m, 1).weekday + 6) % 7;
    final nombre = DateTime(a, m + 1, 0).day;
    final auj = DateTime.now();
    final courant = a == auj.year && m == auj.month;
    final cases = <Widget?>[
      for (var i = 0; i < decalage; i++) null,
      for (var j = 1; j <= nombre; j++) _caseDuMois(etat, DateTime(a, m, j)),
    ];
    while (cases.length % 7 != 0) {
      cases.add(null);
    }
    Widget fleche(int sens, bool actif) => Opacity(
          opacity: actif ? 1.0 : 0.25,
          child: Semantics(
            button: true,
            enabled: actif,
            label: sens < 0 ? 'Mois précédent' : 'Mois suivant',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: actif
                  ? () {
                      PhilSons.tap();
                      _autreMois(sens);
                    }
                  : null,
              child: SizedBox.square(
                dimension: 36.0,
                child: Center(
                  child: Transform.scale(
                    scaleX: sens.toDouble() * -1.0,
                    child: const CapyPicto(CapyTrait.retour, taille: 20.0),
                  ),
                ),
              ),
            ),
          ),
        );
    return _Carte(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                fleche(-1, true),
                Text('${_moisNoms[m - 1]} $a',
                    style: capyTexte(16.0, FontWeight.w600)),
                fleche(1, !courant),
              ],
            ),
          ),
          Row(
            children: [
              for (final l in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                Expanded(
                  child: Text(l,
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: capyTexte(12.0, FontWeight.w600, kCapyGris)),
                ),
            ],
          ),
          for (var r = 0; r < cases.length; r += 7)
            Padding(
              padding: const EdgeInsets.only(top: 5.0),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: 5.0),
                    Expanded(
                      child: cases[r + i] ?? const SizedBox(height: 36.0),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _caseDuMois(SerieEtat etat, DateTime jour) {
    final e = etat.etat(jour);
    final auj = jourDe(jour) == jourDe(DateTime.now());
    final fait = e == JourSerie.fait, repos = e == JourSerie.repos;
    return Container(
      height: 36.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fait
            ? _orange
            : repos
                ? _repos
                : null,
        borderRadius: BorderRadius.circular(12.0),
        border: auj && e == null ? Border.all(color: _ambre, width: 2.5) : null,
      ),
      child: Text(
        '${jour.day}',
        textScaler: TextScaler.noScaling,
        semanticsLabel: fait
            ? '${jour.day}, fait'
            : repos
                ? '${jour.day}, jour de repos'
                : null,
        style: capyTexte(
            13.5,
            FontWeight.w600,
            fait
                ? Colors.white
                : repos
                    ? const Color(0xFF26759C)
                    : auj
                        ? kCapyInk
                        : const Color(0xFF9A9187)),
      ),
    );
  }
}

/// Carte blanche de l'écran de la série (arrondi 26, relief orange).
class _Carte extends StatelessWidget {
  const _Carte({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26.0),
          boxShadow: const [
            BoxShadow(color: _orangeOmbre, offset: Offset(0.0, 5.0)),
          ],
        ),
        child: child,
      );
}

/// « Les jours de repos » : ce qu'ils font, et en ajouter un pour 60 pièces.
class _FeuilleRepos extends StatefulWidget {
  const _FeuilleRepos();

  @override
  State<_FeuilleRepos> createState() => _FeuilleReposState();
}

class _FeuilleReposState extends State<_FeuilleRepos> {
  final _bouton = GlobalKey<CapySecoueState>();
  bool _occupe = false;

  Future<void> _ajoute() async {
    if (_occupe) return;
    if (PhilCoins.instance.balance < kReposPrix) {
      return capyManque(context, kReposPrix, bouton: _bouton);
    }
    _occupe = true;
    final champs = await PhilCoins.instance.spend(kReposPrix);
    if (champs == null) {
      _occupe = false;
      if (mounted) capyManque(context, kReposPrix, bouton: _bouton);
      return;
    }
    await PhilSerie.instance.ajouteRepos(champs: champs);
    PhilSons.joue('achat', 0.5);
    PhilSons.vib(const [20]);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final plein = PhilSerie.instance.etat.repos >= kReposMax;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Image.asset(capyImg('p_sieste'), height: 104.0)),
        Padding(
          padding: const EdgeInsets.only(top: 12.0),
          child: Text('Les jours de repos',
              textAlign: TextAlign.center, style: capyH2),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 20.0),
          child: Text(
              'Tu rates un jour\u00a0? Un jour de repos protège ta série, '
              'tout seul. Tu peux en garder deux.',
              textAlign: TextAlign.center,
              style: capyP.copyWith(color: kCapyGris)),
        ),
        CapySecoue(
          key: _bouton,
          child: plein
              ? const CapyBouton('Tu en as deux, parfait', onTap: null)
              : CapyBouton(
                  'En ajouter un, $kReposPrix pièces',
                  onTap: _ajoute,
                  enfant: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('En ajouter un, $kReposPrix',
                          style: capyTexte(17.5, FontWeight.w700)),
                      const SizedBox(width: 8.0),
                      Image.asset(capyImg('piece_plate'), width: 26.0),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 12.0),
        Center(
          child: CapyLien('Fermer', onTap: () => Navigator.of(context).pop()),
        ),
      ],
    );
  }
}
