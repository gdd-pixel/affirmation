import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '/backend/phil_coins.dart';
import 'capy_ui.dart';

/// Effets du prototype (`core.js`) : feuilles qui tombent, cœurs, pièces qui
/// volent vers la pastille.

final _hasard = math.Random();

class _Grain {
  _Grain(this.debut, this.duree, this.peint);

  /// Départ et durée, en secondes.
  final double debut, duree;
  final void Function(Canvas canvas, double t) peint;
}

/// Calque des feuilles et des cœurs, à poser au-dessus d'un écran dessiné
/// dans le cadre de 390 points. Ne prend pas les touchers.
class CapyEffets extends StatefulWidget {
  const CapyEffets({super.key});

  @override
  State<CapyEffets> createState() => CapyEffetsState();
}

class CapyEffetsState extends State<CapyEffets>
    with SingleTickerProviderStateMixin {
  final _grains = <_Grain>[];
  final _temps = ValueNotifier(0.0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    // Créé dès l'arrivée : un ticker ne peut pas naître dans dispose.
    _ticker = createTicker((d) {
      final t = d.inMicroseconds / 1e6;
      _grains.removeWhere((g) => t > g.debut + g.duree);
      if (_grains.isEmpty) {
        _ticker.stop();
      }
      _temps.value = t;
    });
  }

  static final _feuille = Path()
    ..moveTo(0, 12)
    ..cubicTo(-9, 5, -9, -6, 0, -12)
    ..cubicTo(9, -6, 9, 5, 0, 12)
    ..close();

  static final _coeur = Path()
    ..moveTo(12, 20)
    ..cubicTo(4, 14.5, 2.5, 10, 4.2, 7)
    ..cubicTo(6, 4, 10, 4.3, 12, 7.5)
    ..cubicTo(14, 4.3, 18, 4, 19.8, 7)
    ..cubicTo(21.5, 10, 20, 14.5, 12, 20)
    ..close();

  bool get _calme => MediaQuery.disableAnimationsOf(context);

  double get _maintenant => _ticker.isActive ? _temps.value : 0.0;

  void _ajoute(Iterable<_Grain> grains) {
    if (!mounted) return;
    if (!_ticker.isActive) {
      _grains.clear();
      _temps.value = 0.0;
      _grains.addAll(grains);
      _ticker.start();
    } else {
      _grains.addAll(grains);
    }
  }

  /// Feuilles d'arbre qui tombent sur tout l'écran (fête).
  void feuilles([int n = 26]) {
    if (_calme) return;
    final h = context.size?.height ?? 844.0;
    final t0 = _maintenant;
    const couleurs = [
      Color(0xFF5CBD74),
      Color(0xFF7FD08A),
      Color(0xFFFFB545),
      Color(0xFFFF8D7A),
      Color(0xFFFFD84F),
    ];
    _ajoute([
      for (var i = 0; i < n; i++)
        () {
          final x = _hasard.nextDouble() * 380.0 + 7.0;
          final dx = (_hasard.nextDouble() - 0.5) * 120.0;
          final r = _hasard.nextDouble() * 360.0;
          final paint = Paint()
            ..color = couleurs[_hasard.nextInt(couleurs.length)];
          return _Grain(
            t0 + _hasard.nextDouble() * 0.9,
            2.6 + _hasard.nextDouble() * 2.2,
            (canvas, t) {
              final double px, py;
              if (t < 0.5) {
                final u = t / 0.5;
                px = dx * u;
                py = -10.0 + (h * 0.5) * u;
              } else {
                final u = (t - 0.5) / 0.5;
                px = dx + (dx * -0.4 - dx) * u;
                py = -10.0 + h * 0.5 + (h * 0.5 + 50.0) * u;
              }
              canvas
                ..save()
                ..translate(x + px, py)
                ..rotate((r + 420.0 * t) * math.pi / 180.0)
                ..scale(14.0 / 18.0)
                ..drawPath(_feuille, paint)
                ..restore();
            },
          );
        }(),
    ]);
  }

  /// Petits cœurs qui s'envolent de [p].
  void coeurs(Offset p, [int n = 5]) {
    if (_calme || n <= 0) return;
    final t0 = _maintenant;
    _ajoute([
      for (var i = 0; i < n; i++)
        () {
          final dx = (_hasard.nextDouble() - 0.5) * 110.0;
          final dy = -60.0 - _hasard.nextDouble() * 70.0;
          final s = 0.6 + _hasard.nextDouble() * 0.7;
          return _Grain(
            t0 + i * 0.05,
            0.85 + _hasard.nextDouble() * 0.25,
            (canvas, t) {
              final e = Curves.easeOut.transform(t);
              final double x, y, k, o;
              if (e < 0.4) {
                final u = e / 0.4;
                x = dx * 0.6 * u;
                y = dy * 0.6 * u;
                k = s * u;
                o = 1.0;
              } else {
                final u = (e - 0.4) / 0.6;
                x = dx * (0.6 + 0.4 * u);
                y = dy * (0.6 + 0.4 * u);
                k = s * (1.0 - 0.2 * u);
                o = 1.0 - u;
              }
              canvas
                ..save()
                ..translate(p.dx + x, p.dy + y)
                ..scale(k * 22.0 / 24.0)
                ..translate(-12.0, -12.0)
                ..drawPath(
                    _coeur,
                    Paint()
                      ..color = const Color(0xFFFF6B7D).withValues(alpha: o))
                ..restore();
            },
          );
        }(),
    ]);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _GrainsPainter(_grains, _temps),
          ),
        ),
      );
}

class _GrainsPainter extends CustomPainter {
  _GrainsPainter(this.grains, this.temps) : super(repaint: temps);

  final List<_Grain> grains;
  final ValueNotifier<double> temps;

  @override
  void paint(Canvas canvas, Size size) {
    final t = temps.value;
    for (final g in grains) {
      final u = (t - g.debut) / g.duree;
      if (u >= 0.0 && u <= 1.0) g.peint(canvas, u);
    }
  }

  @override
  bool shouldRepaint(_GrainsPainter old) => false;
}

/// Rayons qui tournent lentement derrière un cadeau (coffre, paliers).
class CapyRayons extends StatefulWidget {
  const CapyRayons(
      {super.key, this.couleur = Colors.white, this.opacite = 0.35});

  final Color couleur;
  final double opacite;

  @override
  State<CapyRayons> createState() => _CapyRayonsState();
}

class _CapyRayonsState extends State<CapyRayons>
    with SingleTickerProviderStateMixin {
  late final _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 40));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          size: Size.infinite,
          painter: _RayonsPainter(
              _c, widget.couleur.withValues(alpha: widget.opacite)),
        ),
      );
}

class _RayonsPainter extends CustomPainter {
  _RayonsPainter(this.tour, this.couleur) : super(repaint: tour);

  final Animation<double> tour;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2.0, size.height / 2.0)
      ..rotate(tour.value * 2.0 * math.pi)
      ..scale(900.0 / 400.0);
    final p = Paint()..color = couleur;
    final rayon = Path()
      ..moveTo(0, 0)
      ..lineTo(-24, -200)
      ..lineTo(24, -200)
      ..close();
    for (var i = 0; i < 12; i++) {
      canvas
        ..drawPath(rayon, p)
        ..rotate(math.pi / 6.0);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RayonsPainter old) => old.couleur != couleur;
}

/// Nombre qui compte de [de] à [a] (courbe du prototype : 1 − (1 − t)³).
class CapyCompte extends StatelessWidget {
  const CapyCompte({
    super.key,
    required this.de,
    required this.a,
    required this.style,
    this.avant = '',
    this.duree = const Duration(milliseconds: 700),
  });

  final int de, a;
  final TextStyle style;
  final String avant;
  final Duration duree;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: de.toDouble(), end: a.toDouble()),
        duration: duree,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text('$avant${v.round()}',
            maxLines: 1, textScaler: TextScaler.noScaling, style: style),
      );
}

enum CapyPastilleSorte { pieces, serie }

/// Pastille blanche du haut de l'écran : 40 de haut, l'icône déborde à
/// gauche (48, à −9 ; −5). Pour les pièces, elle suit le solde affiché et
/// rebondit quand une pièce arrive.
class CapyPastille extends StatefulWidget {
  const CapyPastille.pieces({super.key, this.onTap})
      : sorte = CapyPastilleSorte.pieces,
        valeur = null;

  const CapyPastille.serie({super.key, required int this.valeur, this.onTap})
      : sorte = CapyPastilleSorte.serie;

  final CapyPastilleSorte sorte;
  final int? valeur;
  final VoidCallback? onTap;

  @override
  State<CapyPastille> createState() => CapyPastilleState();
}

class CapyPastilleState extends State<CapyPastille>
    with SingleTickerProviderStateMixin {
  late final _bat = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 350));
  bool _bas = false;

  bool get _pieces => widget.sorte == CapyPastilleSorte.pieces;

  @override
  void initState() {
    super.initState();
    if (_pieces) _visibles.add(this);
  }

  @override
  void dispose() {
    _visibles.remove(this);
    _bat.dispose();
    super.dispose();
  }

  /// Une pièce arrive : petit rebond.
  void bat() {
    if (mounted) _bat.forward(from: 0.0);
  }

  /// Point d'arrivée des pièces, en coordonnées de l'écran.
  Offset? get cible {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return box.localToGlobal(const Offset(14.0, 18.0));
  }

  bool get surEcran =>
      mounted && (ModalRoute.of(context)?.isCurrent ?? true) && cible != null;

  @override
  Widget build(BuildContext context) {
    Widget corps(int valeur) => AnimatedBuilder(
          animation: _bat,
          builder: (context, child) {
            // 40 % : 1,16, puis retour.
            final t = _bat.value;
            final s = _bat.isAnimating
                ? 1.0 +
                    0.16 *
                        (t < 0.4
                            ? Curves.easeOut.transform(t / 0.4)
                            : 1.0 - Curves.easeIn.transform((t - 0.4) / 0.6))
                : 1.0;
            return Transform.scale(
                scale: (_bas ? 0.95 : 1.0) * s, child: child);
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 40.0,
                padding: const EdgeInsets.only(left: 40.0, right: 14.0),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.0),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1F281E14), offset: Offset(0.0, 3.0)),
                  ],
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: valeur.toDouble()),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Text(
                    '${v.round()}',
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: capyTexte(17.0, FontWeight.w700),
                  ),
                ),
              ),
              Positioned(
                left: -9.0,
                top: -5.0,
                width: 48.0,
                height: 50.0,
                child: Center(
                  child: Image.asset(
                    _pieces ? capyImg('piece') : capyIcone('haut_flamme'),
                    width: 48.0,
                    height: 48.0,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ],
          ),
        );

    Widget pastille(int valeur) => Semantics(
          button: widget.onTap != null,
          label: _pieces ? '$valeur pièces' : 'Série de $valeur jours',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _bas = true),
            onTapUp: (_) => setState(() => _bas = false),
            onTapCancel: () => setState(() => _bas = false),
            onTap: widget.onTap == null
                ? null
                : () {
                    PhilSons.tap();
                    widget.onTap!();
                  },
            child: corps(valeur),
          ),
        );

    if (!_pieces) return pastille(widget.valeur ?? 0);
    return ListenableBuilder(
      listenable: PhilCoins.instance,
      builder: (context, _) => pastille(PhilCoins.instance.shown),
    );
  }
}

/// Pastilles des pièces affichées : la dernière de l'écran visible reçoit
/// les pièces qui volent.
final _visibles = <CapyPastilleState>[];

/// Des pièces jaillissent de [depuis] (coordonnées de l'écran), puis volent
/// une à une vers la pastille des pièces, qui rebondit. [arrivee] est appelé
/// quand la première se pose : c'est le moment de faire compter la pastille
/// (`PhilCoins.release`). Sans pastille à l'écran, [arrivee] est appelé tout
/// de suite.
Future<void> volPieces(
  BuildContext context, {
  required Offset depuis,
  required int nombre,
  required VoidCallback arrivee,
}) async {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final pastille = _visibles.reversed.where((p) => p.surEcran).firstOrNull;
  final cible = pastille?.cible;
  if (overlay == null ||
      pastille == null ||
      cible == null ||
      MediaQuery.disableAnimationsOf(context)) {
    arrivee();
    return;
  }
  final k = MediaQuery.sizeOf(context).width / 390.0;
  final fini = Completer<void>();
  late final OverlayEntry entree;
  entree = OverlayEntry(
    builder: (context) => _Vol(
      depuis: depuis,
      cible: cible,
      nombre: nombre,
      k: k,
      pose: (i) {
        PhilSons.joue('piece_${1 + i % 4}', 0.32);
        PhilSons.vib(const [6]);
        pastille.bat();
        if (i == 0) arrivee();
      },
      fini: () {
        entree.remove();
        PhilSons.joue('pieces_fin', 0.35);
        if (!fini.isCompleted) fini.complete();
      },
    ),
  );
  overlay.insert(entree);
  return fini.future;
}

class _Vol extends StatefulWidget {
  const _Vol({
    required this.depuis,
    required this.cible,
    required this.nombre,
    required this.k,
    required this.pose,
    required this.fini,
  });

  final Offset depuis, cible;
  final int nombre;
  final double k;
  final ValueChanged<int> pose;
  final VoidCallback fini;

  @override
  State<_Vol> createState() => _VolState();
}

class _VolState extends State<_Vol> with SingleTickerProviderStateMixin {
  late final int _total = 820 + (widget.nombre - 1) * 70;
  late final _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: _total));
  late final List<Offset> _milieux;
  late final List<bool> _poses;

  static const _temps = Cubic(0.2, 0.8, 0.3, 1.0);
  static const _chute = Cubic(0.5, 0.0, 0.8, 0.6);

  @override
  void initState() {
    super.initState();
    _milieux = [
      for (var i = 0; i < widget.nombre; i++)
        () {
          final an = _hasard.nextDouble() * 6.28;
          final ra = (26.0 + _hasard.nextDouble() * 44.0) * widget.k;
          return widget.depuis +
              Offset(math.cos(an) * ra, math.sin(an) * ra - 24.0 * widget.k);
        }(),
    ];
    _poses = List.filled(widget.nombre, false);
    _c
      ..addListener(_suit)
      ..forward().whenComplete(widget.fini);
  }

  void _suit() {
    final ms = _c.value * _total;
    for (var i = 0; i < widget.nombre; i++) {
      if (!_poses[i] && ms >= 820 + i * 70) {
        _poses[i] = true;
        widget.pose(i);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taille = 30.0 * widget.k;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final ms = _c.value * _total;
          return Stack(
            children: [
              for (var i = 0; i < widget.nombre; i++)
                if (!_poses[i])
                  () {
                    final p =
                        _temps.transform((ms / (820 + i * 70)).clamp(0.0, 1.0));
                    final Offset pos;
                    final double s, o;
                    if (p < 0.34) {
                      final u = p / 0.34;
                      pos = Offset.lerp(widget.depuis, _milieux[i], u)!;
                      s = 0.3 + 0.8 * u;
                      o = u;
                    } else {
                      final u = _chute.transform((p - 0.34) / 0.66);
                      pos = Offset.lerp(_milieux[i], widget.cible, u)!;
                      s = 1.1 - 0.3 * u;
                      o = 1.0;
                    }
                    return Positioned(
                      left: pos.dx - taille / 2.0,
                      top: pos.dy - taille / 2.0,
                      width: taille,
                      height: taille,
                      child: Opacity(
                        opacity: o.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: s,
                          child: Image.asset(capyImg('piece_plate')),
                        ),
                      ),
                    );
                  }(),
            ],
          );
        },
      ),
    );
  }
}

/// Fait « non » : son enfant se secoue de gauche à droite (300 ms).
class CapySecoue extends StatefulWidget {
  const CapySecoue({super.key, required this.child});

  final Widget child;

  @override
  State<CapySecoue> createState() => CapySecoueState();
}

class CapySecoueState extends State<CapySecoue>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300));

  static const _pas = [0.0, -7.0, 7.0, -4.0, 0.0];

  void secoue() {
    if (mounted) _c.forward(from: 0.0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value * (_pas.length - 1);
          final i = t.floor().clamp(0, _pas.length - 2);
          final x = _pas[i] + (_pas[i + 1] - _pas[i]) * (t - i);
          return Transform.translate(offset: Offset(x, 0.0), child: child);
        },
        child: widget.child,
      );
}

/// Pas assez de pièces pour [prix] (`manque` dans `boutique.js`) : son de
/// refus, le bouton se secoue, et un mot dit combien il en manque.
void capyManque(BuildContext context, int prix,
    {GlobalKey<CapySecoueState>? bouton}) {
  PhilSons.joue('refus', 0.4);
  PhilSons.vib(const [20, 30, 20]);
  bouton?.currentState?.secoue();
  final n = prix - PhilCoins.instance.balance;
  capyToast(context, 'Il te manque $n pièce${n > 1 ? 's' : ''}',
      icone: Image.asset(capyImg('piece')));
}
