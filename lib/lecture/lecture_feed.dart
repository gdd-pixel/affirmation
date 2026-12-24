import 'dart:math' as math;

import '/components/accueil_v2/home_v2_style.dart';
import '/custom_code/phil_haptics.dart';
import '/lecture/paysages.dart';
import 'package:flutter/material.dart';

/// Écran de lecture (docs/phil/lecture/FICHE.md) : en-tête, catégorie,
/// affirmation et cœur, posés sur le paysage du thème. Mesures en points
/// pour 390 × 844, à partir du bas de la barre d'état.

const _cardShadow = Color(0xFFD9D6CF);
const _scene = Duration(milliseconds: 1100);

/// Une affirmation du fil.
@immutable
class LectureItem {
  const LectureItem({required this.text, this.label, required this.liked});

  final String text;
  final String? label;
  final bool liked;
}

/// Bouton blanc en relief de l'en-tête : 44 + 4 de relief, coins 16.
class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.child,
    required this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilHaptics.selectionClick();
          onTap();
        },
        child: SizedBox(
          width: 48.0,
          height: 48.0,
          child: Stack(
            children: [
              Positioned(
                left: 0.0,
                right: 0.0,
                top: 4.0,
                height: 44.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _cardShadow,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                ),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                top: 0.0,
                height: 44.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Center(child: child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête : Catégories, sélecteur « Pour toi » / « Favoris », Réglages.
class LectureHeader extends StatelessWidget {
  const LectureHeader({
    super.key,
    required this.scene,
    required this.favorites,
    required this.onFeed,
    required this.onCategories,
    required this.onSettings,
  });

  final LandscapeScene scene;
  final bool favorites;
  final ValueChanged<bool> onFeed;
  final VoidCallback onCategories;
  final VoidCallback onSettings;

  static const height = 76.0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    Widget tab(String label, bool fav) {
      final selected = fav == favorites;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!selected) PhilHaptics.selectionClick();
              onFeed(fav);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(14.0),
              ),
              alignment: Alignment.center,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: selected ? kHomeV2Ink : scene.text),
                duration: const Duration(milliseconds: 300),
                builder: (context, color, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      style: homeV2Text(15.0, FontWeight.w600, color!)),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Stack(
          children: [
            Positioned(
              left: 16.0,
              top: 22.0,
              child: _HeaderButton(
                label: 'Catégories',
                onTap: onCategories,
                child: HomeSticker(homeSticker('haut_categories'), size: 30.0),
              ),
            ),
            Positioned(
              left: 84.0,
              right: 84.0,
              top: 24.0,
              height: 46.0,
              child: Container(
                padding: const EdgeInsets.all(4.0),
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(20, 30, 20, 0.12),
                  borderRadius: BorderRadius.circular(18.0),
                ),
                child: Row(
                  children: [
                    tab('Pour toi', false),
                    tab('Favoris', true),
                  ],
                ),
              ),
            ),
            Positioned(
              left: width - 16.0 - 48.0,
              top: 22.0,
              child: _HeaderButton(
                label: 'Réglages',
                onTap: onSettings,
                child: HomeSticker(homeSticker('haut_reglages'), size: 32.0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Le fil : une affirmation à la fois. Glisser vers le haut = suivante,
/// vers le bas = précédente. Double toucher = aimer.
class LectureFeed extends StatefulWidget {
  const LectureFeed({
    super.key,
    required this.scene,
    required this.count,
    required this.item,
    required this.onLike,
    required this.onChanged,
    this.nudge,
    this.showHeart = true,
    this.contentTop = 122.0 - LectureHeader.height,
  });

  /// Haut de la pastille dans le fil (y = 122 sur l'écran, sous l'en-tête).
  final double contentTop;

  /// Cœur affiché sous l'affirmation (pas dans l'aperçu d'un thème).
  final bool showHeart;

  final LandscapeScene scene;
  final int count;
  final LectureItem Function(int index) item;

  /// Touche le cœur (aimer ou ne plus aimer).
  final void Function(int index) onLike;

  /// Nouvelle affirmation affichée.
  final ValueChanged<int> onChanged;
  final LandscapeNudge? nudge;

  @override
  State<LectureFeed> createState() => _LectureFeedState();
}

class _LectureFeedState extends State<LectureFeed>
    with TickerProviderStateMixin {
  int _index = 0;
  int? _previous;

  /// −1 : le texte part vers le haut (suivante) ; +1 vers le bas.
  double _direction = -1.0;

  late final _out = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220), value: 1.0);
  late final _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600), value: 1.0);

  /// Cœur : 0,8 → 1,14 → 1 en 350 ms ; petits cœurs en 850 ms.
  late final _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 350), value: 1.0);
  late final _burst = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 850));

  @override
  void dispose() {
    _out.dispose();
    _in.dispose();
    _pop.dispose();
    _burst.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  /// Le fil tourne en boucle ; la liste peut aussi rétrécir (favori retiré).
  int _wrap(int i) => widget.count == 0 ? 0 : i % widget.count;

  void _go(int delta) {
    if (widget.count == 0) return;
    if (_index + delta < 0) return;
    setState(() {
      _previous = _index;
      _index += delta;
      _direction = delta > 0 ? -1.0 : 1.0;
    });
    _out.forward(from: 0.0);
    _in.forward(from: 0.0);
    if (!_still) widget.nudge?.kick(_direction);
    widget.onChanged(_index);
  }

  void _like({bool onlyLike = false}) {
    if (widget.count == 0) return;
    final liked = widget.item(_wrap(_index)).liked;
    if (onlyLike && liked) {
      _celebrate();
      return;
    }
    widget.onLike(_wrap(_index));
    if (!liked) _celebrate();
  }

  void _celebrate() {
    if (_still) return;
    _pop.forward(from: 0.0);
    _burst.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scene = widget.scene;
    final count = widget.count;
    final textWidth = math.min(334.0, width - 56.0);

    Widget content(int index) {
      final item = widget.item(_wrap(index));
      return _Affirmation(
        item: item,
        scene: scene,
        width: textWidth,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0.0;
        if (v < -150.0) {
          _go(1);
        } else if (v > 150.0) {
          _go(-1);
        }
      },
      onDoubleTap: () => _like(onlyLike: true),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (count > 0) ...[
            if (_previous != null && !_out.isCompleted)
              AnimatedBuilder(
                animation: _out,
                builder: (context, child) => Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: widget.contentTop + (_still ? 0.0 : 26.0 * _direction * _out.value),
                  child: Opacity(opacity: 1.0 - _out.value, child: child),
                ),
                child: content(_previous!),
              ),
            AnimatedBuilder(
              animation: _in,
              builder: (context, child) {
                final t = Curves.easeOutCubic.transform(_in.value);
                return Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: widget.contentTop +
                      (_still ? 0.0 : -34.0 * _direction * (1.0 - t)),
                  child: Opacity(
                    opacity: _previous == null ? 1.0 : Curves.easeOut.transform(_in.value),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(key: ValueKey(_index), child: content(_index)),
            ),
            if (widget.showHeart) Positioned(
              left: 0.0,
              right: 0.0,
              // Cœur à y = 668 : 26 au-dessus de la barre de navigation.
              bottom: 26.0,
              child: Center(
                child: _HeartButton(
                  liked: widget.item(_wrap(_index)).liked,
                  pop: _pop,
                  burst: _burst,
                  onTap: _like,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Catégorie et affirmation (33 / 42, réduite jusqu'à 24 au-delà de cinq
/// lignes).
class _Affirmation extends StatelessWidget {
  const _Affirmation({
    required this.item,
    required this.scene,
    required this.width,
  });

  final LectureItem item;
  final LandscapeScene scene;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.15);
    var size = 33.0;
    while (size > 24.0) {
      final painter = TextPainter(
        text: TextSpan(
            text: item.text,
            style: homeV2Text(size, FontWeight.w600, scene.text,
                lineHeight: size * 42.0 / 33.0)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width);
      final lines = painter.computeLineMetrics().length;
      painter.dispose();
      if (lines <= 5) break;
      size -= 1.0;
    }
    // Lignes équilibrées (comme `text-wrap: balance` des maquettes) : la
    // plus petite largeur qui garde le même nombre de lignes.
    final style = homeV2Text(size, FontWeight.w600, scene.text,
        lineHeight: size * 42.0 / 33.0);
    int linesAt(double w) {
      final painter = TextPainter(
        text: TextSpan(text: item.text, style: style),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: w);
      final n = painter.computeLineMetrics().length;
      painter.dispose();
      return n;
    }

    final target = linesAt(width);
    var textWidth = width;
    if (target > 1) {
      var lo = width / 2.0;
      var hi = width;
      for (var i = 0; i < 8; i++) {
        final mid = (lo + hi) / 2.0;
        if (linesAt(mid) > target) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      textWidth = hi.ceilToDouble() + 1.0;
    }
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: scene.text),
      duration: _scene,
      builder: (context, color, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.label != null)
            AnimatedContainer(
              duration: _scene,
              height: 32.0,
              padding: const EdgeInsets.symmetric(horizontal: 18.0),
              decoration: BoxDecoration(
                color: Colors.white
                    .withValues(alpha: scene.night ? 0.18 : 0.55),
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Center(
                widthFactor: 1.0,
                child: Text(item.label!,
                    maxLines: 1,
                    textScaler: scaler,
                    style: homeV2Text(14.0, FontWeight.w600, color!)),
              ),
            ),
          const SizedBox(height: 20.0),
          SizedBox(
            width: textWidth,
            child: Text(
              item.text,
              textAlign: TextAlign.center,
              textScaler: scaler,
              style: homeV2Text(size, FontWeight.w600, color!,
                  lineHeight: size * 42.0 / 33.0),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cœur : bouton blanc 76 × 72 relief compris, coins 26.
class _HeartButton extends StatelessWidget {
  const _HeartButton({
    required this.liked,
    required this.pop,
    required this.burst,
    required this.onTap,
  });

  final bool liked;
  final Animation<double> pop;
  final Animation<double> burst;
  final VoidCallback onTap;

  static double _scale(double t) {
    if (t >= 1.0) return 1.0;
    if (t < 0.5) return 0.8 + (1.14 - 0.8) * Curves.easeOut.transform(t / 0.5);
    return 1.14 + (1.0 - 1.14) * Curves.easeInOut.transform((t - 0.5) / 0.5);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: liked ? 'Retirer des favoris' : 'Ajouter aux favoris',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 76.0,
          height: 72.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: burst,
                    builder: (context, _) => CustomPaint(
                      painter: _HeartBurstPainter(burst.value),
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: pop,
                builder: (context, child) =>
                    Transform.scale(scale: _scale(pop.value), child: child),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: 6.0,
                      height: 66.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: _cardShadow,
                          borderRadius: BorderRadius.circular(26.0),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      top: 0.0,
                      height: 66.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26.0),
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: liked
                                ? HomeSticker(homeSticker('coeur'),
                                    key: const ValueKey(true), size: 44.0)
                                : const CustomPaint(
                                    key: ValueKey(false),
                                    size: Size(34.0, 31.0),
                                    painter: _HeartOutlinePainter(),
                                  ),
                          ),
                        ),
                      ),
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

Path _heartPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.5, h * 0.96)
    ..cubicTo(w * 0.1, h * 0.68, -w * 0.02, h * 0.4, w * 0.08, h * 0.2)
    ..cubicTo(w * 0.18, h * 0.0, w * 0.42, -h * 0.02, w * 0.5, h * 0.2)
    ..cubicTo(w * 0.58, -h * 0.02, w * 0.82, h * 0.0, w * 0.92, h * 0.2)
    ..cubicTo(w * 1.02, h * 0.4, w * 0.9, h * 0.68, w * 0.5, h * 0.96)
    ..close();
}

class _HeartOutlinePainter extends CustomPainter {
  const _HeartOutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _heartPath(size),
      Paint()
        ..color = kHomeV2Ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_HeartOutlinePainter old) => false;
}

/// 6 petits cœurs qui partent du bouton en 850 ms.
class _HeartBurstPainter extends CustomPainter {
  _HeartBurstPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.0 || t >= 1.0) return;
    final c = size.center(Offset.zero);
    final e = Curves.easeOutCubic.transform(t);
    final opacity = t < 0.6 ? 1.0 : (1.0 - t) / 0.4;
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + (i - 2.5) * 0.42;
      final p = c + Offset(math.cos(a), math.sin(a)) * (40.0 + 46.0 * e);
      final s = 12.0 + 2.0 * (i % 2);
      canvas.save();
      canvas.translate(p.dx - s / 2, p.dy - s / 2);
      final path = _heartPath(Size(s, s * 0.9));
      canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(alpha: opacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4);
      canvas.drawPath(path,
          Paint()..color = const Color(0xFFF0525F).withValues(alpha: opacity));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_HeartBurstPainter old) => old.t != t;
}
