import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import '/backend/schema/enums/enums.dart';
import '/boutique/boutique_page.dart' show ShopBackButton, ShopCheck;
import '/components/accueil_v2/home_v2_style.dart';
import '/custom_code/phil_haptics.dart';
import '/lecture/themes_page.dart' show CrownPainter;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Écran Catégories en mosaïque (docs/phil/categories/FICHE.md). Seul
/// l'affichage est ici : cocher, favoris et paywall restent dans
/// `category_widget.dart`.

const _background = Color(0xFF3F8F70);
const _yellow = Color(0xFFFFCF5C);
const _yellowShadow = Color(0xFFDFA437);
const _whiteShadow = Color.fromRGBO(20, 50, 35, 0.22);

/// Une carte de `phil_categories.json`, dans un repère de 358 de large.
class MosaicCard {
  const MosaicCard({
    required this.id,
    required this.category,
    required this.rect,
    required this.tilt,
    required this.motion,
    required this.twoLines,
  });

  final String id;

  /// Null pour « Mes favoris ».
  final Category? category;
  final Rect rect;

  /// Inclinaison en degrés.
  final double tilt;
  final String motion;
  final bool twoLines;

  String layer(String name) => 'assets/images/categories/${id}_$name.webp';
}

class MosaicLayout {
  const MosaicLayout(this.height, this.cards);

  final double height;
  final List<MosaicCard> cards;

  static MosaicLayout? _loaded;
  static MosaicLayout? get loaded => _loaded;
  static Future<MosaicLayout>? _loading;

  static Future<MosaicLayout> load() => _loading ??= () async {
        final text =
            await rootBundle.loadString('assets/jsons/phil_categories.json');
        return _loaded = parse(jsonDecode(text) as Map<String, dynamic>);
      }();

  static MosaicLayout parse(Map<String, dynamic> json) {
    double n(Object? v) => (v as num).toDouble();
    return MosaicLayout(n(json['hauteur']), [
      for (final c in (json['cartes'] as List).cast<Map<String, dynamic>>())
        MosaicCard(
          id: c['id'] as String,
          category: c['categorie'] == null
              ? null
              : deserializeEnum<Category>(c['categorie'] as String),
          rect: Rect.fromLTWH(n(c['x']), n(c['y']), n(c['w']), n(c['h'])),
          tilt: n(c['inclinaison']),
          motion: c['mouvement'] as String,
          twoLines: c['deuxLignes'] as bool? ?? false,
        ),
    ]);
  }
}

/// État d'une carte pour l'affichage.
enum MosaicMark { none, check, crown, chevron }

class CategoriesMosaic extends StatefulWidget {
  const CategoriesMosaic({
    super.key,
    required this.selectedCount,
    required this.showPremium,
    required this.label,
    required this.mark,
    required this.selected,
    required this.onTapCard,
    required this.onPremium,
    this.onBack,
    this.initialScroll = 0.0,
  });

  final int selectedCount;
  final bool showPremium;
  final String Function(MosaicCard card) label;
  final MosaicMark Function(MosaicCard card) mark;
  final bool Function(MosaicCard card) selected;
  final void Function(MosaicCard card) onTapCard;
  final VoidCallback onPremium;
  final VoidCallback? onBack;

  /// Développement : position de départ (captures).
  final double initialScroll;

  @override
  State<CategoriesMosaic> createState() => _CategoriesMosaicState();
}

class _CategoriesMosaicState extends State<CategoriesMosaic>
    with SingleTickerProviderStateMixin {
  late final _scroll =
      ScrollController(initialScrollOffset: widget.initialScroll);

  /// `d` de la fiche : pilote le calque `_phil` de toutes les cartes.
  final _drive = ValueNotifier<double>(0.0);
  double _elan = 0.0;
  double _velocity = 0.0;
  double _lastOffset = 0.0;
  Duration _lastTick = Duration.zero;
  double _pending = 0.0;
  late final Ticker _ticker = createTicker(_tick);

  @override
  void initState() {
    super.initState();
    unawaited(MosaicLayout.load().then((_) {
      if (mounted) setState(() {});
    }));
    _lastOffset = widget.initialScroll;
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _ticker.dispose();
    _drive.dispose();
    super.dispose();
  }

  void _onScroll() {
    final offset = _scroll.offset;
    _elan += offset - _lastOffset;
    _lastOffset = offset;
    if (MediaQuery.disableAnimationsOf(context)) {
      _elan = 0.0;
      return;
    }
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _pending = 0.0;
      unawaited(_ticker.start());
    }
  }

  /// Calcul de la fiche, à pas fixes de 1/60 s.
  void _tick(Duration elapsed) {
    _pending += (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    var d = _drive.value;
    var steps = 0;
    while (_pending >= 1.0 / 60.0 && steps < 4) {
      _pending -= 1.0 / 60.0;
      steps++;
      final target = (_elan / 22.0).clamp(-1.0, 1.0);
      _elan *= 0.6;
      _velocity = (_velocity + (target - d) * 0.12) * 0.8;
      d += _velocity;
    }
    if (steps == 4) _pending = 0.0;
    if (d.abs() < 0.004 && _velocity.abs() < 0.004 && _elan.abs() < 0.004) {
      _drive.value = 0.0;
      _velocity = 0.0;
      _elan = 0.0;
      _ticker.stop();
      return;
    }
    _drive.value = d;
  }

  @override
  Widget build(BuildContext context) {
    final layout = MosaicLayout.loaded;
    final width = MediaQuery.sizeOf(context).width;
    final k = (width - 32.0) / 358.0;
    final count = widget.selectedCount;
    final shift = widget.showPremium ? 90.0 : 0.0;
    return ColoredBox(
      color: _background,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Stack(
          children: [
            // Zone qui défile, à partir de y = 88.
            Positioned.fill(
              top: 88.0,
              child: layout == null
                  ? const SizedBox.shrink()
                  : SingleChildScrollView(
                      controller: _scroll,
                      child: SizedBox(
                        height: 22.0 + shift + layout.height * k + 30.0,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (widget.showPremium)
                              Positioned(
                                left: 16.0,
                                right: 16.0,
                                top: 6.0,
                                height: 76.0,
                                child: _PremiumBanner(onTap: widget.onPremium),
                              ),
                            for (final card in layout.cards)
                              Positioned(
                                left: 16.0 + card.rect.left * k,
                                top: 22.0 + shift + card.rect.top * k,
                                width: card.rect.width * k,
                                height: card.rect.height * k,
                                child: _MosaicCardView(
                                  card: card,
                                  label: widget.label(card),
                                  mark: widget.mark(card),
                                  selected: widget.selected(card),
                                  drive: _drive,
                                  onTap: () => widget.onTapCard(card),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
            ),
            if (widget.onBack != null)
              Positioned(
                left: 16.0,
                top: 22.0,
                child: ShopBackButton(onTap: widget.onBack!),
              ),
            Positioned(
              left: 70.0,
              right: 70.0,
              top: 26.0,
              child: Text('Catégories',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: homeV2Text(21.0, FontWeight.w700, Colors.white,
                      lineHeight: 28.0)),
            ),
            Positioned(
              left: 16.0,
              right: 16.0,
              top: 60.0,
              child: Text(
                  count <= 1
                      ? '$count catégorie dans ton fil'
                      : '$count catégories dans ton fil',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: homeV2Text(15.0, FontWeight.w500, Colors.white,
                      lineHeight: 20.0)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumBanner extends StatelessWidget {
  const _PremiumBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Débloque toutes les catégories',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          PhilHaptics.selectionClick();
          onTap();
        },
        child: Stack(
          children: [
            Positioned.fill(
              top: 6.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _yellowShadow,
                  borderRadius: BorderRadius.circular(24.0),
                ),
              ),
            ),
            Positioned.fill(
              bottom: 6.0,
              child: Container(
                decoration: BoxDecoration(
                  color: _yellow,
                  borderRadius: BorderRadius.circular(24.0),
                ),
                padding: const EdgeInsets.only(left: 14.0, right: 18.0),
                child: Row(
                  children: [
                    Container(
                      width: 44.0,
                      height: 44.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      child: const CustomPaint(
                          size: Size(24.0, 18.0), painter: CrownPainter()),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Débloque toutes les catégories',
                                maxLines: 1,
                                style: homeV2Text(
                                    15.0, FontWeight.w700, kHomeV2Ink,
                                    lineHeight: 19.0)),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Accède aux affirmations premium',
                                maxLines: 1,
                                style: homeV2Text(13.5, FontWeight.w500,
                                    kHomeV2Ink.withValues(alpha: 0.85),
                                    lineHeight: 19.0)),
                          ),
                        ],
                      ),
                    ),
                    const CustomPaint(
                        size: Size(10.0, 16.0), painter: _Chevron()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chevron extends CustomPainter {
  const _Chevron({this.stroke = 3.0});

  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.2, size.height * 0.1)
        ..lineTo(size.width * 0.8, size.height * 0.5)
        ..lineTo(size.width * 0.2, size.height * 0.9),
      Paint()
        ..color = kHomeV2Ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Chevron old) => false;
}

class _MosaicCardView extends StatefulWidget {
  const _MosaicCardView({
    required this.card,
    required this.label,
    required this.mark,
    required this.selected,
    required this.drive,
    required this.onTap,
  });

  final MosaicCard card;
  final String label;
  final MosaicMark mark;
  final bool selected;
  final ValueListenable<double> drive;
  final VoidCallback onTap;

  @override
  State<_MosaicCardView> createState() => _MosaicCardViewState();
}

class _MosaicCardViewState extends State<_MosaicCardView>
    with SingleTickerProviderStateMixin {
  /// Toucher : 0,93 → 1,04 → 1 en 320 ms ; coche 0 → 1,25 → 1.
  late final _press = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320), value: 1.0);

  static final _cardScale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween(begin: 0.93, end: 1.04)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 55),
    TweenSequenceItem(
        tween: Tween(begin: 1.04, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 45),
  ]);
  static final _checkScale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.25)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 60),
    TweenSequenceItem(
        tween: Tween(begin: 1.25, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40),
  ]);

  bool _checkPop = false;

  @override
  void didUpdateWidget(_MosaicCardView old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _checkPop = true;
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _tap() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      _checkPop = false;
      unawaited(_press.forward(from: 0.0));
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final selected = widget.selected;
    final mark = widget.mark;
    return Semantics(
      button: true,
      selected: mark == MosaicMark.check || selected,
      label: '${widget.label}'
          '${mark == MosaicMark.crown ? ', avec Premium' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _tap,
        child: Transform.rotate(
          angle: card.tilt * math.pi / 180.0,
          child: AnimatedBuilder(
            animation: _press,
            builder: (context, child) => Transform.scale(
              scale:
                  _press.isAnimating ? _cardScale.transform(_press.value) : 1.0,
              child: child,
            ),
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final h = box.maxHeight;
              final band = card.twoLines ? 36.0 : 28.0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Ombre basse de 5.
                  Positioned(
                    left: 0.0,
                    top: 5.0,
                    width: w,
                    height: h,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: selected ? _yellowShadow : _whiteShadow,
                        borderRadius: BorderRadius.circular(24.0),
                      ),
                    ),
                  ),
                  // Contour de 4.
                  Positioned.fill(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: selected ? _yellow : Colors.white,
                        borderRadius: BorderRadius.circular(24.0),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: ClipRRect(
                      clipper: _InsetClipper(open: false),
                      child: Image.asset(card.layer('fond'),
                          fit: BoxFit.fill, gaplessPlayback: true),
                    ),
                  ),
                  // Phil' : libre en haut jusqu'à −16.
                  Positioned(
                    left: -16.0,
                    top: -16.0,
                    width: w + 32.0,
                    height: h + 32.0,
                    child: ClipRRect(
                      clipper: _InsetClipper(open: true),
                      child: ValueListenableBuilder<double>(
                        valueListenable: widget.drive,
                        builder: (context, d, child) => d == 0.0
                            ? child!
                            : Transform(
                                transform: _motion(
                                    card.motion, d, Size(w + 32.0, h + 32.0)),
                                child: child,
                              ),
                        child: Image.asset(card.layer('phil'),
                            fit: BoxFit.fill, gaplessPlayback: true),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: ClipRRect(
                      clipper: _InsetClipper(open: false),
                      child: Image.asset(card.layer('devant'),
                          fit: BoxFit.fill, gaplessPlayback: true),
                    ),
                  ),
                  Positioned(
                    left: 8.0,
                    right: 8.0,
                    bottom: 6.0,
                    height: band,
                    child: Center(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        maxLines: card.twoLines ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: homeV2Text(card.twoLines ? 13.5 : 15.0,
                            FontWeight.w600, Colors.white,
                            lineHeight: card.twoLines ? 15.5 : null),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 9.0,
                    top: 9.0,
                    child: switch (mark) {
                      MosaicMark.none => const SizedBox.shrink(),
                      MosaicMark.check => AnimatedBuilder(
                          animation: _press,
                          builder: (context, child) => Transform.scale(
                            scale: _checkPop && _press.isAnimating
                                ? _checkScale.transform(_press.value)
                                : 1.0,
                            child: child,
                          ),
                          child: const ShopCheck(size: 26.0),
                        ),
                      MosaicMark.crown => _Chip(
                          child: const CustomPaint(
                              size: Size(17.0, 13.0), painter: CrownPainter()),
                        ),
                      MosaicMark.chevron => _Chip(
                          child: const CustomPaint(
                              size: Size(9.0, 14.0),
                              painter: _Chevron(stroke: 2.6)),
                        ),
                    },
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28.0,
      height: 26.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: child,
    );
  }
}

/// Découpe à 4 du bord, coins 20. Pour `_phil` (rectangle agrandi de 16) :
/// mêmes côtés et bas que la carte, mais ouvert en haut.
class _InsetClipper extends CustomClipper<RRect> {
  const _InsetClipper({required this.open});

  final bool open;

  @override
  RRect getClip(Size size) {
    if (!open) {
      return RRect.fromRectAndRadius(
          Rect.fromLTRB(4.0, 4.0, size.width - 4.0, size.height - 4.0),
          const Radius.circular(20.0));
    }
    return RRect.fromRectAndCorners(
      Rect.fromLTRB(20.0, 0.0, size.width - 20.0, size.height - 20.0),
      bottomLeft: const Radius.circular(20.0),
      bottomRight: const Radius.circular(20.0),
    );
  }

  @override
  bool shouldReclip(_InsetClipper old) => old.open != open;
}

/// Transformation du calque `_phil` (fiche, point 4), autour du pivot
/// 50 % / 90 % (20 % pour `ham`).
Matrix4 _motion(String motion, double d, Size size) {
  final pivot =
      Offset(size.width * 0.5, size.height * (motion == 'ham' ? 0.2 : 0.9));
  double dx = 0.0, dy = 0.0, rot = 0.0, sy = 1.0;
  switch (motion) {
    case 'lev':
      dy = -9 * d;
    case 'vol':
      dx = 9 * d;
      dy = -6 * d;
      rot = -3 * d;
    case 'ham':
      rot = 5 * d;
    case 'glis':
      dx = 9 * d;
      dy = 9 * d;
    case 'cour':
      dx = 8 * d;
      dy = -4 * d;
      rot = 5 * d;
    case 'vent':
      rot = 8 * d;
    case 'calin':
      rot = -6 * d;
    case 'penc':
      dx = -7 * d;
      rot = -3 * d;
    case 'pouss':
      sy = 1 + 0.07 * d;
    case 'sang':
      dy = -5 * d;
      rot = 2 * d;
  }
  return Matrix4.identity()
    ..translateByDouble(dx + pivot.dx, dy + pivot.dy, 0.0, 1.0)
    ..rotateZ(rot * math.pi / 180.0)
    ..scaleByDouble(1.0, sy, 1.0, 1.0)
    ..translateByDouble(-pivot.dx, -pivot.dy, 0.0, 1.0);
}
