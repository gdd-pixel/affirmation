import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_cover.dart';
import 'carnet_theme.dart';

/// Animations du carnet (fiche, point 4). Courbes en cubic-bezier.
abstract final class CarnetCurves {
  static const straighten = Cubic(0.4, 0.0, 0.2, 1.0);
  static const swing = Cubic(0.5, 0.0, 0.7, 0.6);
  static const turn = Cubic(0.45, 0.05, 0.55, 0.95);
}

/// Perspective de 1500. Angle négatif comme dans la fiche (CSS) : le bord
/// libre vient vers nous en partant à gauche.
Matrix4 _rotateY(double angle) => Matrix4.identity()
  ..setEntry(3, 2, 1 / 1500)
  ..rotateY(-angle);

// ---------------------------------------------------------------------------
// Ouvrir et refermer

/// Durées (ms).
const kOpenMs = 1150;
const kCloseMs = 1100;
const _phase1 = 460 / kOpenMs;

/// Moment où la page apparaît sous la couverture.
const kPageShownAt = 420 / kOpenMs;

/// La couverture qui s'ouvre : 0 à 460 ms, elle se redresse et grandit de
/// 1 à 1,574, dos calé à x = 22 ; 460 à 1150 ms, elle tourne autour du dos
/// jusqu'à −128°. [t] va de 0 (fermé) à 1 (ouvert). Refermer : l'inverse, et
/// à 88 % le carnet se tasse à 0,985.
class CoverFlight extends StatelessWidget {
  const CoverFlight({
    super.key,
    required this.t,
    required this.look,
    required this.dorure,
    required this.title,
    required this.prenom,
    this.closing = false,
  });

  final double t;
  final CarnetLook look;
  final String dorure;
  final String title;
  final String prenom;
  final bool closing;

  @override
  Widget build(BuildContext context) {
    final closed = CarnetFrame.of(context);
    final open = CarnetFrame.of(context, chrome: 88.0);
    const w = 280.0;
    const spine = 25.0;
    const bigScale = 1.574;

    final p1 = CarnetCurves.straighten.transform((t / _phase1).clamp(0.0, 1.0));
    final p2 = CarnetCurves.swing
        .transform(((t - _phase1) / (1 - _phase1)).clamp(0.0, 1.0));

    // Place de la couverture (coin haut gauche, échelle) : fermée, puis
    // agrandie sur la page.
    final startLeft = closed.left + 48.0 * closed.k;
    final startTop = closed.top + 120.0 * closed.k;
    final startScale = closed.k;
    final endScale = bigScale * open.k;
    final endLeft = (22.0 - spine * bigScale) * open.k;
    final endTop = open.top + 77.0 * open.k;
    var scale = _lerp(startScale, endScale, p1);
    // Refermer : à 88 % du trajet retour, le carnet se tasse à 0,985.
    if (closing && t < 0.12) {
      final b = math.sin((t / 0.12) * math.pi);
      scale *= 1 - 0.015 * b;
    }
    final left = _lerp(startLeft, endLeft, p1);
    final top = _lerp(startTop, endTop, p1);
    final tilt = _lerp(-1.5, 0.0, p1) * math.pi / 180;
    final angle = -128.0 * p2 * math.pi / 180;

    final cover = CarnetCover(
      look: look,
      dorure: dorure,
      title: title,
      prenom: prenom,
    );
    final pivot = Alignment(-1 + 2 * spine / w, 0);
    return Positioned(
      left: left,
      top: top,
      width: w,
      height: kCoverSize.height,
      child: Transform.scale(
        scale: scale / 1.0,
        alignment: Alignment.topLeft,
        child: Transform.rotate(
          angle: tilt,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Le dos ne bouge pas.
              Positioned.fill(
                child: ClipRect(
                  clipper: const _Band(0, spine),
                  child: cover,
                ),
              ),
              // Le plat tourne autour du dos ; vu de dos après 90°, c'est
              // l'intérieur de la couverture (toile unie).
              Positioned.fill(
                child: Transform(
                  alignment: pivot,
                  transform: _rotateY(angle),
                  child: angle.abs() < math.pi / 2
                      ? ClipRect(
                          clipper: const _Band(spine, w),
                          child: cover,
                        )
                      : Padding(
                          padding: const EdgeInsets.only(left: spine),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                  look.carnet.toile, Colors.black, 0.12),
                              borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(9.0)),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

class _Band extends CustomClipper<Rect> {
  const _Band(this.from, this.to);

  final double from;
  final double to;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(from, -20, math.min(to, size.width + 20), size.height + 20);

  @override
  bool shouldReclip(_Band old) => old.from != from || old.to != to;
}

// ---------------------------------------------------------------------------
// Tourner la page

/// Tourne la page quand [turnKey] change : la page s'enroule autour du dos
/// (x = 0 de la page) jusqu'à −132° en 720 ms, ombre de 0 à 16 %, dos de la
/// page caché après 90°. En arrière ([dir] < 0) : l'inverse. [dir] = 0 :
/// simple fondu. « Réduire les animations » : fondu de 200 ms.
class PageTurner extends StatefulWidget {
  const PageTurner({
    super.key,
    required this.turnKey,
    required this.dir,
    required this.child,
    this.onTurn,
  });

  final Object turnKey;
  final int dir;
  final Widget child;
  final VoidCallback? onTurn;

  @override
  State<PageTurner> createState() => _PageTurnerState();
}

class _PageTurnerState extends State<PageTurner>
    with SingleTickerProviderStateMixin {
  // Créé dès le départ : le créer à la fermeture (page jamais tournée)
  // ferait chercher un ancêtre d'un écran déjà retiré.
  late final AnimationController _c;
  Widget? _old;
  int _dir = 0;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 720));
  }

  // Clés globales : la page garde son état (champs, images) pendant et
  // après le tour, même si elle change de place dans l'arbre.
  GlobalKey _curKey = GlobalKey();
  GlobalKey _oldKey = GlobalKey();

  @override
  void didUpdateWidget(PageTurner old) {
    super.didUpdateWidget(old);
    if (old.turnKey != widget.turnKey) {
      _old = old.child;
      _oldKey = _curKey;
      _curKey = GlobalKey();
      _dir = widget.dir;
      final reduce = MediaQuery.disableAnimationsOf(context);
      _c.duration = Duration(milliseconds: reduce || _dir == 0 ? 200 : 720);
      if (_dir != 0) widget.onTurn?.call();
      _c.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _old = null);
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = KeyedSubtree(key: _curKey, child: widget.child);
    final old = _old;
    if (old == null) {
      return Stack(children: [Positioned.fill(child: current)]);
    }
    final previous = KeyedSubtree(key: _oldKey, child: old);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        if (reduce || _dir == 0) {
          return Stack(children: [
            Positioned.fill(
                child: IgnorePointer(
                    child: Opacity(opacity: 1 - t, child: previous))),
            Positioned.fill(child: Opacity(opacity: t, child: current)),
          ]);
        }
        final p = CarnetCurves.turn.transform(t);
        // En avant : l'ancienne page s'enroule par-dessus la nouvelle.
        // En arrière : la nouvelle page revient par-dessus l'ancienne.
        final forward = _dir > 0;
        final amount = forward ? p : 1 - p;
        final angle = amount * -132 * math.pi / 180;
        final hidden = angle.abs() >= math.pi / 2;
        Widget turning(Widget child) => Transform(
              alignment: Alignment.centerLeft,
              transform: _rotateY(angle),
              child: Opacity(
                opacity: hidden ? 0.0 : 1.0,
                child: Stack(
                  children: [
                    Positioned.fill(child: child),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(
                            color:
                                Colors.black.withValues(alpha: 0.16 * amount)),
                      ),
                    ),
                  ],
                ),
              ),
            );
        return Stack(
          children: forward
              ? [
                  Positioned.fill(child: current),
                  Positioned.fill(
                      child: IgnorePointer(child: turning(previous))),
                ]
              : [
                  Positioned.fill(child: IgnorePointer(child: previous)),
                  Positioned.fill(child: turning(current)),
                ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Un élément arrive sur la page

/// Sticker (620 ms) : part d'en bas à 0,62, monte à 1,16 au-dessus de sa
/// place, retombe à 0,96 puis 1. Photo (600 ms) : arrive du bas en tournant
/// de 26°, se pose.
class ElementArrival extends StatefulWidget {
  const ElementArrival({
    super.key,
    required this.photo,
    required this.child,
    this.onLanded,
  });

  final bool photo;
  final Widget child;
  final VoidCallback? onLanded;

  @override
  State<ElementArrival> createState() => _ElementArrivalState();
}

class _ElementArrivalState extends State<ElementArrival>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.photo ? 600 : 620),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() => widget.onLanded?.call());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: _c, child: widget.child);
    }
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        double scale;
        double dy;
        double rot = 0;
        if (widget.photo) {
          final p = Curves.easeOutCubic.transform(t);
          scale = _lerp(0.8, 1.0, p);
          dy = _lerp(320.0, 0.0, p);
          rot = _lerp(26.0, 0.0, p) * math.pi / 180;
        } else {
          // 0 → 0,55 : monte de la pochette à 1,16 ; puis 0,96 ; puis 1.
          if (t < 0.55) {
            final p = Curves.easeOutCubic.transform(t / 0.55);
            scale = _lerp(0.62, 1.16, p);
            dy = _lerp(300.0, -14.0, p);
          } else if (t < 0.8) {
            final p = Curves.easeInOut.transform((t - 0.55) / 0.25);
            scale = _lerp(1.16, 0.96, p);
            dy = _lerp(-14.0, 0.0, p);
          } else {
            final p = Curves.easeOut.transform((t - 0.8) / 0.2);
            scale = _lerp(0.96, 1.0, p);
            dy = 0;
          }
        }
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

/// Le ruban d'une photo se déroule (260 ms, à 620 ms).
class RibbonUnroll extends StatelessWidget {
  const RibbonUnroll({super.key, required this.child, this.delayed = true});

  final Widget child;
  final bool delayed;

  @override
  Widget build(BuildContext context) {
    if (!delayed) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 880),
      builder: (context, v, child) {
        final p = ((v * 880 - 620) / 260).clamp(0.0, 1.0);
        return ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: Curves.easeOut.transform(p),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Le sceau

/// Le sceau tombe (500 ms) : de 90 au-dessus, de 2,1 à 0,9 à mi-temps, puis
/// 1,07, puis 1. À l'impact : une onde dorée s'ouvre jusqu'à 1,7, dix éclats
/// partent. [onImpact] : la page tremble, le son et la vibration.
class SealDrop extends StatefulWidget {
  const SealDrop({
    super.key,
    required this.child,
    required this.color,
    this.onImpact,
    this.onDone,
  });

  final Widget child;
  final Color color;
  final VoidCallback? onImpact;

  /// Fin de l'animation : le sceau reste posé, immobile.
  final VoidCallback? onDone;

  @override
  State<SealDrop> createState() => _SealDropState();
}

class _SealDropState extends State<SealDrop>
    with SingleTickerProviderStateMixin {
  // 500 ms de chute, puis 600 ms pour l'onde et les éclats.
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  bool _hit = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_hit && _c.value >= 250 / 1100) {
        _hit = true;
        widget.onImpact?.call();
      }
    });
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(
        opacity:
            CurvedAnimation(parent: _c, curve: const Interval(0, 200 / 1100)),
        child: widget.child,
      );
    }
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final ms = _c.value * 1100;
        double scale;
        double dy;
        if (ms < 250) {
          final p = Curves.easeIn.transform(ms / 250);
          scale = _lerp(2.1, 0.9, p);
          dy = _lerp(-90.0, 0.0, p);
        } else if (ms < 380) {
          scale = _lerp(0.9, 1.07, Curves.easeOut.transform((ms - 250) / 130));
          dy = 0;
        } else if (ms < 500) {
          scale =
              _lerp(1.07, 1.0, Curves.easeInOut.transform((ms - 380) / 120));
          dy = 0;
        } else {
          scale = 1;
          dy = 0;
        }
        final wave = ((ms - 250) / 600).clamp(0.0, 1.0);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (ms >= 250 && wave < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ImpactPainter(wave, widget.color),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(
                scale: scale,
                child:
                    Opacity(opacity: (ms / 60).clamp(0.0, 1.0), child: child),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ImpactPainter extends CustomPainter {
  const _ImpactPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ease = Curves.easeOutCubic.transform(t);
    // Onde dorée jusqu'à 1,7.
    canvas.drawCircle(
      c,
      r * _lerp(0.9, 1.7, ease),
      Paint()
        ..color = color.withValues(alpha: 0.55 * (1 - t))
        ..style = PaintingStyle.stroke
        ..strokeWidth = _lerp(6.0, 1.0, ease),
    );
    // Dix éclats.
    final spark = Paint()..color = color.withValues(alpha: 1 - t);
    for (var i = 0; i < 10; i++) {
      final a = i * 2 * math.pi / 10 + 0.3;
      final d = r * _lerp(0.8, 1.9, ease);
      canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * d, _lerp(4.0, 1.0, t), spark);
    }
  }

  @override
  bool shouldRepaint(_ImpactPainter old) => old.t != t || old.color != color;
}

/// La page tremble de 5 à l'impact du sceau.
class PageShake extends StatefulWidget {
  const PageShake({super.key, required this.shakeKey, required this.child});

  /// Change à chaque secousse (null : rien).
  final Object? shakeKey;
  final Widget child;

  @override
  State<PageShake> createState() => _PageShakeState();
}

/// La page garde toujours la même place dans l'arbre : une secousse ne la
/// reconstruit pas (sinon le sceau rejouerait sa chute).
class _PageShakeState extends State<PageShake>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320), value: 1);

  @override
  void didUpdateWidget(PageShake old) {
    super.didUpdateWidget(old);
    if (widget.shakeKey != null &&
        widget.shakeKey != old.shakeKey &&
        !MediaQuery.disableAnimationsOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (context, child) {
          final v = _c.value;
          return Transform.translate(
            offset: Offset(5 * math.sin(v * math.pi * 6) * (1 - v), 0),
            child: child,
          );
        },
      );
}

/// Barre d'outils : monte de 110 en 400 ms. Boutons du haut : descendent de
/// 30 en 350 ms. Rejoue quand [playKey] change.
class SlideIn extends StatelessWidget {
  const SlideIn({
    super.key,
    required this.playKey,
    required this.from,
    required this.ms,
    required this.child,
  });

  final Object playKey;
  final double from;
  final int ms;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(playKey),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: reduce ? 200 : ms),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => reduce
          ? Opacity(opacity: v, child: child)
          : Transform.translate(
              offset: Offset(0, from * (1 - v)), child: child),
      child: child,
    );
  }
}
