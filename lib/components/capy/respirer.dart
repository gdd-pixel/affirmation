// La respiration du capybara (docs/phil/app/prototype/respirer.js) :
// le choix de l'exercice (`ECRANS.respirer`), la séance (`ECRANS.seance`)
// et l'écran d'après (`ECRANS.bravoresp`).
//
// Les décors viennent de `assets/jsons/phil_respiration.json`
// (`RespirationCatalog`), les rythmes de `kBreathingRhythms`, les sons d'air
// et les vibrations de `RespFeedback` : seuls le dessin et Phil' changent.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '/components/breathing_session.dart';
import '/respiration/respiration_catalog.dart';
import '/respiration/respiration_choice.dart'
    show kRespSwapCurve, rhythmOf, techniqueLabel;
import '/respiration/respiration_session.dart'
    show BreathFeedback, BreathMoment;
import 'capy_donnees.dart';
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'phil.dart';

/// Accessoires de la tête (`ACCN` du prototype) : le rang est celui de
/// `respiration.<id>.acc` dans `phil_app.json`.
const _accessoires = [
  'rien',
  'serviette',
  'bandeau',
  'nuit',
  'jaunes',
  'feuille'
];
const _accParDefaut = {
  'coherence': 1,
  'relax': 3,
  'sigh': 5,
  'bellows': 2,
  'square': 4,
};

/// « serviette », « nuit »… : ce que Phil' porte sur la tête pour [id].
String accessoireResp(String id) {
  final r = (PhilApp.j['respiration'] as Map?)?[id] as Map?;
  final n = (r?['acc'] as num?)?.toInt() ?? _accParDefaut[id] ?? 0;
  return _accessoires[n.clamp(0, _accessoires.length - 1)];
}

/// « Cohérence cardiaque, 5-5 » : le nom de la technique (`tech` de
/// `phil_app.json`).
String techniqueResp(String id) {
  final r = (PhilApp.j['respiration'] as Map?)?[id] as Map?;
  return r?['tech'] as String? ?? techniqueLabel(rhythmOf(id));
}

/// Sur un écran court, le décor remonte (`dy` de `sceneR`).
double remonteeScene(String id, double utile) {
  const part = {
    'coherence': 0.42,
    'relax': 0.4,
    'sigh': 0.24,
    'bellows': 0.3,
    'square': 0.08,
  };
  return math.min(0.0, ((utile - 844.0) * (part[id] ?? 0.3)).roundToDouble());
}

bool _sombre(Color c) => c.computeLuminance() < 0.35;

// ---------------------------------------------------------------------------
// Le décor d'un exercice, avec Phil' en situation.

/// Décor de 390 × 844 d'un exercice : ses calques, ses petites animations,
/// et Phil' (calme dans l'eau, endormi, en barque, sur son trampoline, au
/// réveil). [glisse] décale chaque calque selon sa profondeur (changement
/// d'exercice).
class CapyScene extends StatefulWidget {
  const CapyScene({
    super.key,
    required this.catalogue,
    required this.exercice,
    this.petit = false,
    this.glisse = const AlwaysStoppedAnimation(0.0),
  });

  final RespirationCatalog catalogue;
  final RespExercise exercice;

  /// Écran moins haut que la maquette : le nuage de la mer est plus petit
  /// et plus bas, pour ne pas toucher la phrase.
  final bool petit;
  final Animation<double> glisse;

  @override
  State<CapyScene> createState() => CapySceneState();
}

class CapySceneState extends State<CapyScene>
    with SingleTickerProviderStateMixin {
  final _phil = PhilController();
  final _temps = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker(_tic);
  final _timers = <Timer>[];
  Duration _dernier = Duration.zero;
  bool _anime = false;

  /// La mer : orage, puis éclaircie, et ainsi de suite.
  bool _orage = true;
  double _barque = 0.0;

  String get _id => widget.exercice.id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final calme = MediaQuery.disableAnimationsOf(context);
    if (calme && _ticker.isActive) _ticker.stop();
    if (!calme && !_ticker.isActive) _ticker.start();
    if (!calme && !_anime) {
      _anime = true;
      _vit();
    }
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _ticker.dispose();
    _temps.dispose();
    super.dispose();
  }

  void _tic(Duration d) {
    final dt = math.min(0.1, (d - _dernier).inMicroseconds / 1e6);
    _dernier = d;
    _barque = (_barque + dt / (_orage ? 2.0 : 5.0)) % 1.0;
    _temps.value = d.inMicroseconds / 1e6;
  }

  void _plusTard(int ms, VoidCallback f) {
    _timers.removeWhere((t) => !t.isActive);
    _timers.add(Timer(Duration(milliseconds: ms), () {
      if (mounted) f();
    }));
  }

  /// Ce que Phil' fait tout seul dans son décor.
  void _vit() {
    switch (_id) {
      case 'bellows':
        void saute() {
          _phil.geste(PhilGeste.joie);
          _plusTard(1750, saute);
        }
        _plusTard(500, saute);
      case 'square':
        void baille() {
          _phil.geste(PhilGeste.baille);
          _plusTard(2300, () => _phil.humeur(PhilHumeur.joyeux));
          _plusTard(7200, () {
            _phil.humeur(PhilHumeur.fatigue);
            baille();
          });
        }
        _plusTard(900, baille);
      case 'sigh':
        void tourne() {
          // À l'appel, on quitte l'état courant.
          setState(() => _orage = !_orage);
          if (_orage) {
            _phil.humeur(PhilHumeur.triste);
          } else {
            _phil.humeur(PhilHumeur.calme);
            _plusTard(1500, () {
              if (!_orage) _phil.humeur(PhilHumeur.joyeux);
            });
          }
          _plusTard(_orage ? 4200 : 4600, tourne);
        }
        _plusTard(4200, tourne);
    }
  }

  /// Une caresse (toucher sur Phil').
  void caresse() => _phil.geste(PhilGeste.caresse);

  // --- dessin ---

  static double _allerRetour(double u) =>
      Curves.easeInOut.transform(u < 0.5 ? u * 2.0 : 2.0 - u * 2.0);

  Widget _suit(Widget Function(double t, Widget child) f, Widget child) =>
      ValueListenableBuilder<double>(
        valueListenable: _temps,
        child: child,
        builder: (context, t, child) => f(t, child!),
      );

  Widget _image(String chemin) => Image.asset(chemin,
      fit: BoxFit.fill,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium);

  Widget _calque(double prof, List<Widget> enfants, {bool miroir = false}) {
    final k = 60.0 + 300.0 * prof;
    Widget contenu = Stack(clipBehavior: Clip.none, children: enfants);
    if (miroir) contenu = Transform.flip(flipX: true, child: contenu);
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: widget.glisse,
        child: contenu,
        builder: (context, child) => Transform.translate(
            offset: Offset(widget.glisse.value * k, 0.0), child: child),
      ),
    );
  }

  /// Le rideau ondule (6 s).
  Widget _rideau(Widget image) => _suit(
        (t, child) => Transform(
          alignment: Alignment.topCenter,
          transform: Matrix4.skewX(
              (-1.5 + 3.0 * _allerRetour((t / 6.0) % 1.0)) * math.pi / 180.0),
          child: child,
        ),
        image,
      );

  /// Le réveil sonne : six secousses toutes les 6,5 s.
  static double _sonnerie(double u) {
    const cles = [0.76, 0.78, 0.80, 0.82, 0.84, 0.86, 0.88, 1.0];
    const angles = [0.0, 9.0, -9.0, 9.0, -9.0, 9.0, -9.0, 0.0];
    if (u <= cles.first) return 0.0;
    for (var i = 1; i < cles.length; i++) {
      if (u <= cles[i]) {
        final v = Curves.ease
            .transform((u - cles[i - 1]) / (cles[i] - cles[i - 1]));
        return angles[i - 1] + (angles[i] - angles[i - 1]) * v;
      }
    }
    return 0.0;
  }

  List<Widget> _calqueImage(RespLayer c) {
    final x = widget.exercice;
    final r = c.image!.rect;
    final nom = c.image!.path.split('/').last.replaceAll('.webp', '');
    Widget image = _image(c.image!.path);
    var rect = r;
    if (nom.contains('rideau')) {
      image = _rideau(image);
    } else if (nom == 'reveil_reveil') {
      image = _suit(
        (t, child) => Transform.rotate(
          angle: _sonnerie((t / 6.5) % 1.0) * math.pi / 180.0,
          alignment: const Alignment(0.0, 0.8),
          child: child,
        ),
        image,
      );
    } else if (nom == 'mer_nuage') {
      if (widget.petit) {
        rect = rect.shift(const Offset(0.0, 36.0));
        image = Transform.scale(scale: 0.8, child: image);
      }
      image = TweenAnimationBuilder<double>(
        tween: Tween(end: _orage ? 0.0 : 330.0),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeInOut,
        child: image,
        builder: (context, dx, child) =>
            Transform.translate(offset: Offset(dx, 0.0), child: child),
      );
    } else if (nom == 'mer_soleil' || nom == 'mer_arc_en_ciel') {
      image = AnimatedOpacity(
        opacity: _orage ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 1400),
        curve: Curves.ease,
        child: image,
      );
    }
    final sol = nom == 'calme_eau' ||
        nom == 'energie_sol' ||
        nom.contains('couette') ||
        nom.contains('plan_de_travail');
    return [
      // Le mur monte jusqu'en haut de l'écran, sous la barre d'état.
      if (nom == 'reveil_mur')
        Positioned(
          left: r.left,
          top: r.top - 199.0,
          width: r.width,
          height: 200.0,
          child: const ColoredBox(color: Color(0xFFFFE9B8)),
        ),
      Positioned.fromRect(rect: rect, child: image),
      if (sol)
        Positioned(
          left: -60.0,
          top: r.bottom - 2.0,
          width: 510.0,
          height: 240.0,
          child: ColoredBox(color: x.colors.sessionGround),
        ),
    ];
  }

  Widget _phil0(double l, double t, double w, double h, PhilHumeur humeur,
          [String chapeau = '']) =>
      Positioned(
        left: l,
        top: t,
        width: w,
        height: h,
        child: Phil(
          controller: _phil,
          humeur: humeur,
          tenue: PhilTenue(chapeau: chapeau),
          label: 'Phil’, ${widget.exercice.title.toLowerCase()}',
        ),
      );

  List<Widget> _calquePhil() {
    final cat = widget.catalogue;
    switch (_id) {
      case 'coherence':
        return [_phil0(6, 128, 378, 462, PhilHumeur.calme, 'serviette')];
      case 'relax':
        return [
          _phil0(6, 104, 360, 440, PhilHumeur.dort, 'nuit'),
          for (var i = 0; i < 3; i++)
            Positioned(
              left: 318.0 + i * 10.0,
              top: 330.0 - i * 26.0,
              child: _suit(
                (t, child) {
                  final u = (t - i * 0.7) / 3.0;
                  if (u < 0.0) return const SizedBox.shrink();
                  final p = u % 1.0;
                  final v = Curves.ease.transform(p);
                  final o = p < 0.25
                      ? p / 0.25
                      : p < 0.7
                          ? 1.0
                          : (1.0 - p) / 0.3;
                  return Opacity(
                    opacity: o.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(14.0 * v, 8.0 - 42.0 * v),
                      child:
                          Transform.scale(scale: 0.6 + 0.55 * v, child: child),
                    ),
                  );
                },
                ExcludeSemantics(
                  child: Text('z',
                      style: capyTexte(
                          20.0 + i * 5.0, FontWeight.w700, Colors.white)),
                ),
              ),
            ),
        ];
      case 'sigh':
        final barque = cat.extra('barque').path;
        final goutte = cat.extra('goutte').path;
        return [
          Positioned(
            left: 40.0,
            top: 150.0,
            width: 310.0,
            height: 360.0,
            child: _suit(
              (t, child) {
                final v = _allerRetour(_barque);
                return Transform(
                  alignment: const Alignment(0.0, 0.8),
                  transform: Matrix4.rotationZ(
                      (-2.4 + 4.8 * v) * math.pi / 180.0)
                    ..translateByDouble(0.0, 2.0 - 7.0 * v, 0.0, 1.0),
                  child: child,
                );
              },
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _phil0(14, -22, 282, 345, PhilHumeur.triste),
                  Positioned(
                    left: 0.0,
                    top: 232.0,
                    width: 310.0,
                    child: Image.asset(barque,
                        fit: BoxFit.fitWidth,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium),
                  ),
                ],
              ),
            ),
          ),
          if (_orage)
            for (final (p, retard) in cat.extraPositions('goutte'))
              Positioned(
                left: p.dx,
                top: p.dy,
                width: 9.0,
                height: 21.0,
                child: _suit(
                  (t, child) {
                    final u = (t - retard) / 0.8;
                    if (u < 0.0) return const SizedBox.shrink();
                    final q = u % 1.0;
                    final o = q < 0.25 ? q / 0.25 : (1.0 - q) / 0.75;
                    return Opacity(
                      opacity: o.clamp(0.0, 1.0),
                      child: Transform.translate(
                          offset: Offset(0.0, 52.0 * Curves.ease.transform(q)),
                          child: child),
                    );
                  },
                  _image(goutte),
                ),
              ),
        ];
      case 'bellows':
        return [_phil0(54, 176, 282, 345, PhilHumeur.joyeux, 'bandeau')];
      case 'square':
        return [_phil0(27, 62, 336, 411, PhilHumeur.fatigue)];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.exercice;
    final cat = widget.catalogue;
    final calques = <Widget>[];
    for (final c in x.layers) {
      if (c.image != null) {
        calques.add(_calque(c.depth, _calqueImage(c)));
      } else if (c.phil) {
        calques.add(_calque(c.depth, _calquePhil()));
      } else if (c.wave != null) {
        calques.add(_calque(c.depth, [
          Positioned.fill(
            child: CustomPaint(painter: _VaguePainter(c.wave!, _temps)),
          ),
        ]));
      } else if (c.rays != null) {
        calques.add(_calque(c.depth, [
          Positioned.fill(
            child: CustomPaint(painter: _RayonsPainter(c.rays!, _temps)),
          ),
        ]));
      } else if (c.mirrorOf != null) {
        final source = x.layer(c.mirrorOf!);
        if (source?.image != null) {
          calques.add(_calque(
            c.depth,
            [
              Positioned.fromRect(
                rect: source!.image!.rect,
                child: _rideau(_image(source.image!.path)),
              ),
            ],
            miroir: true,
          ));
        }
      }
      // « voile_gris » : rien (le ciel d'orage n'est pas dessiné).
    }
    if (x.id == 'square') {
      // La fumée de la tasse.
      final fumee = cat.extra('fumee').path;
      calques.add(_calque(0.95, [
        for (final (p, retard) in cat.extraPositions('fumee'))
          Positioned(
            left: p.dx,
            top: p.dy - 34.0,
            width: 10.0,
            height: 36.0,
            child: _suit(
              (t, child) {
                final u = (t - retard) / 2.6;
                if (u < 0.0) return const SizedBox.shrink();
                final q = u % 1.0;
                final o = q < 0.4 ? 0.9 * q / 0.4 : 0.9 * (1.0 - q) / 0.6;
                return Opacity(
                  opacity: o.clamp(0.0, 1.0),
                  child: Transform.translate(
                      offset: Offset(0.0, 6.0 - 26.0 * Curves.ease.transform(q)),
                      child: child),
                );
              },
              _image(fumee),
            ),
          ),
      ]));
    }
    return SizedBox(
      width: 390.0,
      height: 844.0,
      child: Stack(clipBehavior: Clip.none, children: calques),
    );
  }
}

/// Une vague qui défile (`vagueH`).
class _VaguePainter extends CustomPainter {
  _VaguePainter(this.v, this.temps) : super(repaint: temps);

  final RespWave v;
  final ValueListenable<double> temps;

  @override
  void paint(Canvas canvas, Size size) {
    final u = (temps.value / v.seconds) % 1.0;
    final dx = v.direction > 0 ? -130.0 * u : -130.0 * (1.0 - u);
    final y = v.y, c = v.trough;
    final p = Path()..moveTo(-130.0, y);
    // Deux longueurs d'onde de plus que le prototype, dont la vague
    // s'arrête avant le bord droit en fin de boucle.
    for (var x = -130.0; x < 780.0; x += 130.0) {
      p
        ..cubicTo(x + 45, y, x + 62, y - c * 0.6, x + 88, y - c * 0.6)
        ..cubicTo(x + 84, y - c * 0.27, x + 104, y, x + 130, y);
    }
    p
      ..lineTo(780.0, 1100.0)
      ..lineTo(-130.0, 1100.0)
      ..close();
    canvas
      ..save()
      ..translate(-60.0 + dx, 0.0)
      ..drawPath(p, Paint()..color = v.fill)
      ..drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6.0
            ..strokeJoin = StrokeJoin.round
            ..color = v.stroke)
      ..restore();
  }

  @override
  bool shouldRepaint(_VaguePainter old) => old.v != v;
}

/// Les rayons du soleil qui tournent.
class _RayonsPainter extends CustomPainter {
  _RayonsPainter(this.r, this.temps) : super(repaint: temps);

  final RespRays r;
  final ValueListenable<double> temps;

  @override
  void paint(Canvas canvas, Size size) {
    final demi = r.length * math.tan(r.openingDeg / 2.0 * math.pi / 180.0);
    final rayon = Path()
      ..moveTo(0.0, 0.0)
      ..lineTo(-demi, -r.length)
      ..lineTo(demi, -r.length)
      ..close();
    final paint = Paint()..color = r.color.withValues(alpha: 0.55);
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(2.0 * math.pi * ((temps.value / r.turnSeconds) % 1.0));
    for (var i = 0; i < r.count; i++) {
      canvas
        ..drawPath(rayon, paint)
        ..rotate(2.0 * math.pi / r.count);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RayonsPainter old) => old.r != r;
}

// ---------------------------------------------------------------------------
// Écran 1 : choisir son exercice.

/// Le choix : Phil' dans le décor de l'exercice, « Commencer », la durée,
/// les cinq têtes en boucle. On change d'exercice en glissant ou en
/// touchant une tête ; une caresse sur Phil' fait monter des cœurs.
class CapyRespirer extends StatefulWidget {
  const CapyRespirer({
    super.key,
    required this.catalogue,
    required this.exercice,
    required this.minutes,
    required this.onExercice,
    required this.onMinutes,
    required this.onCommence,
    this.navBar,
  });

  final RespirationCatalog catalogue;
  final String exercice;
  final int minutes;
  final ValueChanged<String> onExercice;
  final VoidCallback onMinutes;
  final VoidCallback onCommence;
  final Widget? navBar;

  @override
  State<CapyRespirer> createState() => _CapyRespirerState();
}

class _CapyRespirerState extends State<CapyRespirer>
    with SingleTickerProviderStateMixin {
  late final _change = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 750));
  final _effets = GlobalKey<CapyEffetsState>();
  final _scenes = <String, GlobalKey<CapySceneState>>{};
  late String _id = _connu(widget.exercice);
  String? _avant;
  int _sens = 0;
  int _pouls = 0;
  double? _depart, _doigt;
  bool _charge = false;

  /// Rang de chaque tête au dernier affichage (pour la faire glisser).
  Map<String, int> _rangs = const {};

  RespirationCatalog get _cat => widget.catalogue;
  List<String> get _ordre => _cat.order;

  String _connu(String id) => _cat.exercises.containsKey(id) ? id : _ordre[0];

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['onglet', 'caresse', 'mission', 'toucher']);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_charge) return;
    _charge = true;
    // Les décors sont prêts avant qu'on change d'exercice.
    final images = <String>{
      for (final e in _cat.exercises.values) ...[
        e.sessionGround.path,
        for (final l in e.layers)
          if (l.image != null) l.image!.path,
        capyImg('tete_${accessoireResp(e.id)}'),
      ],
      for (final k in const ['barque', 'goutte', 'fumee']) _cat.extra(k).path,
    };
    for (final chemin in images) {
      unawaited(precacheImage(AssetImage(chemin), context)
          .catchError((Object _) {}));
    }
  }

  @override
  void didUpdateWidget(CapyRespirer ancien) {
    super.didUpdateWidget(ancien);
    final id = _connu(widget.exercice);
    if (widget.exercice != ancien.exercice && id != _id) {
      // Réglage relu après coup (préférences) : sans animation.
      setState(() {
        _avant = null;
        _id = id;
      });
    }
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  void _met(String id, int sens) {
    if (_change.isAnimating || id == _id) return;
    PhilSons.joue('onglet', 0.35);
    PhilSons.vib(const [8]);
    final calme = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _avant = calme ? null : _id;
      _id = id;
      _sens = sens;
    });
    widget.onExercice(id);
    if (calme) return;
    _change.forward(from: 0.0).whenComplete(() {
      if (mounted) setState(() => _avant = null);
    });
  }

  void _voisin(int sens) {
    final i = _ordre.indexOf(_id);
    _met(_ordre[(i + sens + _ordre.length) % _ordre.length], sens);
  }

  Widget _scene(String id, CapyMesures m,
      {required Animation<double> glisse, required Animation<double> fondu}) {
    final x = _cat.exercises[id]!;
    return Positioned.fill(
      key: ValueKey('scene-$id'),
      child: FadeTransition(
        opacity: fondu,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: ColoredBox(color: x.background)),
            Positioned(
              left: 0.0,
              top: m.haut + remonteeScene(id, m.utile),
              child: CapyScene(
                key: _scenes[id] ??= GlobalKey<CapySceneState>(),
                catalogue: _cat,
                exercice: x,
                // Dès que le décor remonte, le nuage toucherait la phrase.
                petit: m.utile < 820.0,
                glisse: glisse,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bouton(String texte, double largeur, double taille, Color couleur,
          {required VoidCallback onTap, String? label, bool son = true}) =>
      CapyRelief(
        onTap: onTap,
        label: label ?? texte,
        son: son,
        width: largeur,
        height: 58.0,
        rayon: 29.0,
        creux: 4.0,
        ombre: const Color(0x33140A28),
        alignment: Alignment.center,
        child: Text(texte,
            maxLines: 1, style: capyTexte(taille, FontWeight.w700, couleur)),
      );

  Widget _tetes() {
    final i = _ordre.indexOf(_id);
    const xs = [-146.0, -82.0, 0.0, 82.0, 146.0];
    const tailles = [0.6, 0.72, 1.0, 0.72, 0.6];
    const voiles = [0.8, 0.95, 1.0, 0.95, 0.8];
    final rangs = <String, int>{};
    final enfants = <Widget>[];
    for (final (k, r) in _ordre.indexed) {
      final d = ((k - i + 7) % 5) - 2;
      rangs[r] = d;
      final x = _cat.exercises[r]!;
      // Celle qui passe d'un bout à l'autre ne traverse pas la rangée.
      final saute = ((_rangs[r] ?? d) - d).abs() > 2;
      final duree = Duration(milliseconds: saute ? 0 : 500);
      enfants.add(AnimatedPositioned(
        key: ValueKey(r),
        duration: duree,
        curve: Curves.ease,
        left: 154.0 + xs[d + 2],
        top: d == 0 ? 0.0 : 6.0,
        width: 82.0,
        height: 82.0,
        child: AnimatedOpacity(
          duration: duree,
          opacity: voiles[d + 2],
          child: AnimatedScale(
            duration: duree,
            curve: Curves.ease,
            scale: tailles[d + 2],
            child: Semantics(
              button: true,
              selected: d == 0,
              label: x.title,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: d == 0 ? null : () => _met(r, d.sign),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: x.thumbBackground,
                    borderRadius: BorderRadius.circular(28.0),
                    boxShadow: d == 0
                        ? const [
                            BoxShadow(color: Colors.white, spreadRadius: 4.0)
                          ]
                        : null,
                  ),
                  child: Center(
                    child: ExcludeSemantics(
                      child: Image.asset(
                          capyImg('tete_${accessoireResp(r)}'),
                          width: 70.0,
                          gaplessPlayback: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
    }
    _rangs = rangs;
    return SizedBox(
      height: 96.0,
      child: Stack(clipBehavior: Clip.none, children: enfants),
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = _cat.exercises[_id]!;
    final courbe = CurvedAnimation(parent: _change, curve: kRespSwapCurve);
    final sens = _sens.toDouble();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _sombre(x.background)
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Material(
        color: x.background,
        child: CapyCadre(
          builder: (context, m) {
            final yb = math.min(562.0, m.utile - 282.0);
            final enCours = _avant != null;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                if (enCours)
                  _scene(_avant!, m,
                      glisse: Tween(begin: 0.0, end: -sens).animate(courbe),
                      fondu: kAlwaysCompleteAnimation),
                _scene(
                  _id,
                  m,
                  glisse: enCours
                      ? Tween(begin: sens, end: 0.0).animate(courbe)
                      : const AlwaysStoppedAnimation(0.0),
                  fondu: enCours
                      ? CurvedAnimation(
                          parent: _change, curve: const Interval(0.0, 0.6))
                      : kAlwaysCompleteAnimation,
                ),
                // Glisser : exercice suivant ; toucher Phil' : une caresse.
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) =>
                        _depart = _doigt = d.localPosition.dx,
                    onHorizontalDragUpdate: (d) => _doigt = d.localPosition.dx,
                    onHorizontalDragCancel: () => _depart = _doigt = null,
                    onHorizontalDragEnd: (_) {
                      final dx = (_doigt ?? 0.0) - (_depart ?? 0.0);
                      _depart = _doigt = null;
                      if (dx.abs() >= 44.0) _voisin(dx < 0 ? 1 : -1);
                    },
                    onTapUp: (d) {
                      final y = d.localPosition.dy - m.haut;
                      if (y <= 170.0 || y >= yb - 20.0) return;
                      _scenes[_id]?.currentState?.caresse();
                      PhilSons.joue('caresse', 0.35);
                      PhilSons.vib(const [8, 30, 8]);
                      _effets.currentState?.coeurs(d.localPosition, 3);
                    },
                  ),
                ),
                Positioned(
                  left: 20.0,
                  right: 20.0,
                  top: m.haut + 26.0,
                  child: IgnorePointer(
                    child: Column(
                      key: ValueKey('titre-$_id'),
                      children: [
                        CapyEntree(
                          child: Semantics(
                            header: true,
                            child: Text(x.title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: capyTexte(
                                    28.0, FontWeight.w700, x.colors.title)),
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        CapyEntree(
                          delai: const Duration(milliseconds: 60),
                          child: Text(x.phrase,
                              textAlign: TextAlign.center,
                              style: capyTexte(
                                  15.5, FontWeight.w500, x.colors.title)),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: m.haut + yb,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _bouton('Commencer', 248.0, 17.0,
                              x.colors.buttonText,
                              son: false, onTap: () {
                            PhilSons.joue('mission', 0.25);
                            PhilSons.vib(const [14]);
                            widget.onCommence();
                          }),
                          const SizedBox(width: 10.0),
                          TweenAnimationBuilder<double>(
                            key: ValueKey(_pouls),
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration:
                                Duration(milliseconds: _pouls == 0 ? 0 : 200),
                            builder: (context, u, child) => Transform.scale(
                                scale: 1.0 + 0.08 * math.sin(u * math.pi),
                                child: child),
                            child: _bouton(
                              '${widget.minutes}\u00a0min',
                              84.0,
                              16.0,
                              x.colors.buttonText,
                              label: 'Durée\u00a0: ${widget.minutes} '
                                  'minute${widget.minutes > 1 ? 's' : ''}',
                              onTap: () {
                                setState(() => _pouls++);
                                widget.onMinutes();
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20.0),
                      _tetes(),
                      Transform.translate(
                        offset: const Offset(0.0, -4.0),
                        child: Text(
                          techniqueResp(_id),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: capyTexte(14.0, FontWeight.w600, Colors.white)
                              .copyWith(shadows: const [
                            Shadow(
                                color: Color(0x2E000000),
                                offset: Offset(0.0, 1.0),
                                blurRadius: 2.0),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.navBar != null)
                  Positioned(
                      left: 0.0, right: 0.0, bottom: 0.0, child: widget.navBar!),
                Positioned.fill(child: CapyEffets(key: _effets)),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Écran 2 : la séance.

/// La séance : la tête de Phil' dans le cercle, un mot, les secondes.
/// Décompte 3-2-1, pause, arrêt avec une question. Le cercle se remplit à
/// l'inspiration et se vide à l'expiration ; la tête suit.
class CapySeance extends StatefulWidget {
  const CapySeance({
    super.key,
    required this.exercice,
    required this.cycles,
    required this.feedback,
    required this.onFinie,
    required this.onArret,
    this.onboarding = false,
  });

  final RespExercise exercice;

  /// Nombre de respirations.
  final int cycles;

  /// Sons d'air et vibrations de chaque phase.
  final BreathFeedback feedback;
  final VoidCallback onFinie;

  /// La croix : avant le décompte, ou après « Arrêter ».
  final VoidCallback onArret;

  /// Dans l'onboarding, la croix pose toujours la question.
  final bool onboarding;

  /// Aperçu : séance figée à cet instant (secondes), en pause ou non.
  static double? debugTemps;
  static bool debugPause = false;

  @override
  State<CapySeance> createState() => CapySeanceState();
}

class CapySeanceState extends State<CapySeance>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tic);
  final _tete = PhilController();
  Duration _dernier = Duration.zero;

  /// Avant le départ : 0,9 s d'attente, puis 3, 2, 1 (0,85 s chacun).
  double _attente = 0.0;
  int _compte = 0;
  bool _parti = false;

  double _t = 0.0;
  bool _pause = false;
  bool _finie = false;
  bool _fige = false;
  bool _question = false;
  int _phase = -1;

  RespExercise get _ex => widget.exercice;
  BreathingRhythm get _rythme => rhythmOf(_ex.id);
  double get _total => (widget.cycles * _rythme.cycleSeconds).toDouble();
  String get _acc => 'acc_${accessoireResp(_ex.id)}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(WakelockPlus.enable().catchError((Object _) {}));
    widget.feedback
      ..sounds = PhilSons.sons.value
      ..vibrations = PhilSons.vibrations.value;
    PhilSons.prepare(const ['decompte', 'respire_retiens', 'respire_fin']);
    final debug = CapySeance.debugTemps;
    if (debug != null) {
      _parti = true;
      _fige = true;
      _t = debug;
      _pause = CapySeance.debugPause;
      _phase = BreathMoment.at(_rythme, _t).key;
    }
    _ticker.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    widget.feedback.stop();
    unawaited(WakelockPlus.disable().catchError((Object _) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Appel ou arrière-plan : la séance se met en pause.
    if (state != AppLifecycleState.resumed && _parti && !_finie) {
      _metPause(true);
    }
  }

  void _tic(Duration now) {
    final dt = math.min(0.1, (now - _dernier).inMicroseconds / 1e6);
    _dernier = now;
    if (_fige || _finie) return;
    if (!_parti) {
      _attente += dt;
      if (_attente >= 0.9) {
        final n = 3 - ((_attente - 0.9) / 0.85).floor();
        if (n <= 0) {
          _parti = true;
          _compte = 0;
        } else if (n != _compte) {
          _compte = n;
          PhilSons.joue('decompte', 0.35);
          PhilSons.vib(const [10]);
        }
      }
      setState(() {});
      return;
    }
    if (_pause) return;
    _t += dt;
    if (_t >= _total) {
      _finie = true;
      widget.feedback.stop();
      PhilSons.vib(const [20, 50, 20, 50, 60]);
      PhilSons.joue('respire_fin', 0.5);
      setState(() {});
      widget.onFinie();
      return;
    }
    final m = BreathMoment.at(_rythme, _t);
    if (m.key != _phase) {
      _phase = m.key;
      _entre(m);
    }
    _tete.pose([_pose(m)]);
    setState(() {});
  }

  void _entre(BreathMoment m) {
    widget.feedback.phase(m, _ex);
    if (m.phase == BreathPhase.holdIn || m.phase == BreathPhase.holdOut) {
      PhilSons.joue('respire_retiens', 0.2);
    }
  }

  /// Remplissage du cercle (0 à 1) à l'instant [m].
  static double remplissage(BreathMoment m, {required bool soupir}) {
    final q = m.progress;
    final l = q * q * (3.0 - 2.0 * q);
    final haut = soupir ? 0.78 : 1.0;
    return switch (m.phase) {
      BreathPhase.inhale => l * haut,
      BreathPhase.inhaleMore => haut + l * (1.0 - haut),
      BreathPhase.holdIn => 1.0,
      BreathPhase.exhale => 1.0 - l,
      BreathPhase.holdOut => 0.0,
    };
  }

  double _f(BreathMoment m) => remplissage(m, soupir: _ex.id == 'sigh');

  /// La tête : l'animation de la phase, posée au bon instant (les
  /// animations `inspire` et `expire` durent 4 s, `bloque` et `bas` 2 s).
  (String, double) _pose(BreathMoment m) => switch (m.phase) {
        BreathPhase.inhale ||
        BreathPhase.inhaleMore =>
          ('inspire', math.min(3.99, _f(m) * 4.0)),
        BreathPhase.holdIn => ('bloque', m.inPhase % 2.0),
        BreathPhase.exhale => ('expire', math.min(3.99, m.progress * 4.0)),
        BreathPhase.holdOut => ('bas', m.inPhase % 2.0),
      };

  void _metPause(bool v) {
    if (v == _pause || _finie) return;
    setState(() => _pause = v);
    if (v) {
      widget.feedback.stop();
    } else if (_parti && !_fige) {
      // Reprise au bon endroit de la phase.
      widget.feedback.phase(BreathMoment.at(_rythme, _t), _ex);
    }
  }

  /// La croix (ou le retour du téléphone).
  Future<void> ferme() async {
    if (_question || _finie) return;
    if (!_parti && !widget.onboarding) return widget.onArret();
    final enPause = _pause;
    if (!_pause) _metPause(true);
    _question = true;
    final v = await capyQuestion(
      context,
      titre: 'Arrêter maintenant\u00a0?',
      texte: 'Tu peux reprendre là où tu en étais.',
      oui: 'Continuer à respirer',
      non: 'Arrêter',
    );
    _question = false;
    if (!mounted) return;
    if (v == false) {
      widget.onArret();
    } else if (!enPause) {
      _metPause(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final co = _ex.colors;
    final m = _parti ? BreathMoment.at(_rythme, math.min(_t, _total)) : null;
    final f = m == null ? 0.0 : _f(m);
    final restantes = math.max(1, widget.cycles - (m?.cycle ?? 0));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _sombre(co.sessionBackground)
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Material(
        color: co.sessionBackground,
        child: CapyCadre(
          builder: (context, c) {
            final cy = math.min(372.0, c.utile * 0.44);
            final sol = _ex.sessionGround;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: sol.rect.left,
                  // Posé en bas ; sur un écran court, il descend pour
                  // laisser les secondes lisibles.
                  top: math.max(
                      c.h - sol.rect.height - math.min(0.0, c.bas - 36.0),
                      c.haut + cy + 274.0),
                  width: sol.rect.width,
                  height: sol.rect.height,
                  child: Image.asset(sol.path,
                      fit: BoxFit.fill, gaplessPlayback: true),
                ),
                Positioned(
                  left: 0.0,
                  top: c.haut + cy - 195.0,
                  width: 390.0,
                  height: 390.0,
                  child: CustomPaint(painter: _AnneauPainter(f, co.ring)),
                ),
                Positioned(
                  left: 75.0,
                  top: c.haut + cy - 112.0,
                  width: 240.0,
                  height: 220.0,
                  child: AnimatedOpacity(
                    opacity: _pause ? 0.6 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: _fige ? 1.0 : 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 700),
                      builder: (context, u, child) {
                        final v = const Cubic(0.2, 1.2, 0.4, 1.0).transform(u);
                        return Opacity(
                          opacity: v.clamp(0.0, 1.0),
                          child: Transform.scale(
                              scale: 0.5 + 0.5 * v, child: child),
                        );
                      },
                      child: Phil(
                        controller: _tete,
                        planche: 'PhilTeteFace',
                        fige: true,
                        pose: [
                          (_acc, 0.0),
                          if (m == null) ('inspire', 0.0) else _pose(m),
                        ],
                        label: 'Phil’ respire avec toi',
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16.0,
                  top: c.haut + 22.0,
                  child: CapyRond(CapyTrait.ferme,
                      label: 'Arrêter', onTap: ferme),
                ),
                Positioned(
                  right: 16.0,
                  top: c.haut + 22.0,
                  child: CapyRond(
                    _pause ? CapyTrait.joue : CapyTrait.pause,
                    label: _pause ? 'Reprendre' : 'Pause',
                    onTap: () {
                      if (!_parti || _finie) return;
                      _metPause(!_pause);
                    },
                  ),
                ),
                if (m != null)
                  Positioned(
                    left: 70.0,
                    right: 70.0,
                    top: c.haut + 35.0,
                    child: Text(
                      'Encore $restantes '
                      'respiration${restantes > 1 ? 's' : ''}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style:
                          capyTexte(16.0, FontWeight.w600, co.sessionText),
                    ),
                  ),
                Positioned(
                  left: 20.0,
                  right: 20.0,
                  top: c.haut + cy + 190.0,
                  child: Semantics(
                    liveRegion: true,
                    child: m == null
                        ? Text(
                            _ex.id == 'bellows'
                                ? 'Respire vite et fort. '
                                    'Arrête-toi si la tête tourne.'
                                : 'Installe-toi, et suis-moi…',
                            textAlign: TextAlign.center,
                            style: capyTexte(18.0, FontWeight.w700,
                                co.sessionText, 25.0 / 18.0),
                          )
                        : _pause
                            ? Text('En pause',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: capyTexte(
                                    38.0, FontWeight.w700, co.sessionText))
                            : TweenAnimationBuilder<double>(
                                key: ValueKey(_phase),
                                tween: Tween(
                                    begin: _fige ? 1.0 : 0.0, end: 1.0),
                                duration: const Duration(milliseconds: 320),
                                builder: (context, u, child) => Opacity(
                                  opacity: u,
                                  child: Transform.translate(
                                      offset: Offset(0.0, 10.0 * (1.0 - u)),
                                      child: child),
                                ),
                                child: Text(m.word,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    style: capyTexte(38.0, FontWeight.w700,
                                        co.sessionText)),
                              ),
                  ),
                ),
                if (m != null && m.duration > 1.0)
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: c.haut + cy + 240.0,
                    child: ExcludeSemantics(
                      child: Text('${m.secondsLeft}\u00a0s',
                          textAlign: TextAlign.center,
                          style: capyTexte(
                              20.0, FontWeight.w600, co.sessionText)),
                    ),
                  ),
                if (!_parti && _compte > 0)
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: c.haut + math.max(82.0, cy - 282.0),
                    child: () {
                      final u = ((_attente - 0.9) / 0.85) % 1.0;
                      final o = u < 0.3
                          ? u / 0.3
                          : u < 0.75
                              ? 1.0
                              : (1.0 - u) / 0.25;
                      final s = u < 0.3
                          ? 1.5 - 0.5 * u / 0.3
                          : 1.0 - 0.2 * (u - 0.3) / 0.7;
                      return Opacity(
                        opacity: o.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: s,
                          child: Text('$_compte',
                              textAlign: TextAlign.center,
                              style: capyTexte(c.petit ? 46.0 : 60.0,
                                  FontWeight.w700, co.sessionText, 1.1)),
                        ),
                      );
                    }(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Le cercle : un disque clair, un anneau, et l'anneau de couleur qui se
/// remplit dans le sens des aiguilles depuis le haut.
class _AnneauPainter extends CustomPainter {
  _AnneauPainter(this.f, this.couleur);

  final double f;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas
      ..drawCircle(c, 146.0,
          Paint()..color = Colors.white.withValues(alpha: 0.22 + 0.24 * f))
      ..drawCircle(
          c,
          158.0,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 15.0
            ..color = Colors.white.withValues(alpha: 0.5));
    if (f < 0.012) return;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: 158.0),
      -math.pi / 2.0,
      2.0 * math.pi * f.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15.0
        ..strokeCap = StrokeCap.round
        ..color = couleur,
    );
  }

  @override
  bool shouldRepaint(_AnneauPainter old) =>
      old.f != f || old.couleur != couleur;
}

// ---------------------------------------------------------------------------
// Écran 3 : après la séance.

/// « Bravo ! » : Phil' saute de joie dans le jardin, le bilan de la séance,
/// puis « Comment te sens-tu ? ». [onTermine] reçoit la réponse : 0 apaisé,
/// 1 un peu mieux, 2 encore tendu.
class CapyBravoResp extends StatefulWidget {
  const CapyBravoResp({
    super.key,
    required this.titre,
    required this.minutes,
    required this.respirations,
    required this.onTermine,
  });

  /// « Se calmer ».
  final String titre;
  final int minutes;
  final int respirations;
  final ValueChanged<int> onTermine;

  @override
  State<CapyBravoResp> createState() => _CapyBravoRespState();
}

class _CapyBravoRespState extends State<CapyBravoResp> {
  final _phil = PhilController();
  final _effets = GlobalKey<CapyEffetsState>();
  final _timers = <Timer>[];
  int _r = -1;

  static const _ciel = Color(0xFFAEE6F8);
  static const _bleu = Color(0xFF4A86C5);

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(const ['coche']);
    _timers.add(Timer(const Duration(milliseconds: 500), () {
      if (mounted) _phil.geste(PhilGeste.joie);
    }));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _effets.currentState?.feuilles(18);
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _choisit(int r) {
    PhilSons.joue('coche', 0.35);
    PhilSons.vib(const [8]);
    setState(() => _r = r);
    _phil.humeur(
        const [PhilHumeur.auxAnges, PhilHumeur.content, PhilHumeur.calme][r]);
    if (r < 2) _phil.geste(PhilGeste.oui);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.minutes;
    const reponses = [
      ('visage_joyeux', '{Apaisé|Apaisée}'),
      ('visage_content', 'Un peu mieux'),
      ('visage_tendu', 'Encore {tendu|tendue}'),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: _bleu,
        child: CapyCadre(
          builder: (context, m) {
            final hs = math.min(326.0, m.utile - 478.0);
            final w = math.min(230.0, (hs - 52.0) * 0.92);
            final h = w * 1.2222;
            final decor = m.haut + hs - 326.0;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: 0.0,
                  height: math.max(0.0, decor) + 1.0,
                  child: const ColoredBox(color: _ciel),
                ),
                Positioned(
                  left: 0.0,
                  top: decor,
                  width: 390.0,
                  height: 844.0,
                  child: Image.asset(
                      'assets/images/capy/decors/jardin_arriere.webp',
                      fit: BoxFit.fill),
                ),
                // Le panneau bleu, au bord bombé.
                Positioned(
                  left: -20.0,
                  right: -20.0,
                  top: m.haut + hs - 22.0,
                  bottom: -4.0,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: _bleu,
                      borderRadius: BorderRadius.vertical(
                          top: Radius.elliptical(215.0, 26.0)),
                      boxShadow: [
                        BoxShadow(
                            color: Color(0xFF6FA5DC), offset: Offset(0.0, -7.0)),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: m.haut + 44.0,
                  child: Semantics(
                    header: true,
                    child: Text('Bravo\u00a0!',
                        textAlign: TextAlign.center,
                        style: capyH1.copyWith(color: const Color(0xFF17452F))),
                  ),
                ),
                Positioned(
                  left: 195.0 - w / 2.0,
                  top: m.haut + hs + 10.0 - h * 0.966,
                  width: w,
                  height: h,
                  child: Phil(
                    controller: _phil,
                    humeur: PhilHumeur.joyeux,
                    tenue: tenueDePhil,
                    label: 'Phil’ saute de joie',
                  ),
                ),
                Positioned(
                  left: 20.0,
                  right: 20.0,
                  top: m.haut + hs + 22.0,
                  child: CapyEntree(
                    child: Text(
                      '$n minute${n > 1 ? 's' : ''} rien que pour toi',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: capyH1.copyWith(
                          color: Colors.white, fontSize: 23.0),
                    ),
                  ),
                ),
                Positioned(
                  left: 20.0,
                  right: 20.0,
                  top: m.haut + hs + 54.0,
                  child: CapyEntree(
                    child: Text(
                      '${widget.respirations} '
                      'respiration${widget.respirations > 1 ? 's' : ''}, '
                      '${widget.titre.toLowerCase()}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: capyP.copyWith(color: Colors.white),
                    ),
                  ),
                ),
                Positioned(
                  left: 24.0,
                  right: 24.0,
                  top: m.haut + hs + 98.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Comment te sens-tu\u00a0?',
                          style:
                              capyTexte(16.0, FontWeight.w600, Colors.white)),
                      const SizedBox(height: 2.0),
                      for (final (i, (visage, texte)) in reponses.indexed)
                        Padding(
                          padding: const EdgeInsets.only(top: 10.0),
                          child: CapyEntree(
                            delai: Duration(milliseconds: 150 + i * 70),
                            child: CapyLigne(
                              onTap: () => _choisit(i),
                              son: false,
                              active: _r == i,
                              ombre: const Color(0xFFC9D6E6),
                              avant: SizedBox(
                                width: 48.0,
                                height: 48.0,
                                child: Center(
                                  child: Image.asset(capyImg(visage),
                                      width: 46.0),
                                ),
                              ),
                              titre: accordCapy(texte),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 24.0,
                  right: 24.0,
                  bottom: m.bas + 36.0,
                  child: CapyBouton('Terminer',
                      onTap: _r < 0 ? null : () => widget.onTermine(_r)),
                ),
                Positioned.fill(child: CapyEffets(key: _effets)),
              ],
            );
          },
        ),
      ),
    );
  }
}
