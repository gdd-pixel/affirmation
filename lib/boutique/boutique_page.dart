import 'dart:async';
import 'dart:math' as math;

import '/backend/phil_coins.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/accueil_v2/phil_rig.dart';
import '/components/accueil_v2/phil_room.dart';
import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Boutique : étal (vêtements, meubles) puis essayage d'un article.
/// Mesures de docs/phil/boutique/FICHE.md, en points pour 390 × 844 ; le
/// décor est multiplié par `largeur / 390`, comme l'accueil.

const _etalDir = 'assets/images/boutique/etal';
const _green = Color(0xFF3F8F70);
const _barGreen = Color(0xFF357D61);
const _cardShadow = Color(0xFFD9D6CF);
const _cardInk = Color(0xFF35312D);
const _soft = Color(0xFF6F6558);
const _yellow = Color(0xFFFFCF5C);
const _yellowShadow = Color(0xFFDFA437);
const _pageCurve = Cubic(0.3, 0.8, 0.3, 1.0);

enum ShopAisle { vetements, meubles }

/// Ouvre la boutique en plein écran, sans la barre de navigation.
Future<void> openBoutique(BuildContext context) {
  markShopSeen();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const BoutiquePage()),
  );
}

class BoutiquePage extends StatefulWidget {
  const BoutiquePage({super.key, this.aisle = ShopAisle.vetements});

  final ShopAisle aisle;

  /// Écran d'essai (lib/dev) : défilement de départ.
  static double debugInitialScroll = 0.0;

  @override
  State<BoutiquePage> createState() => _BoutiquePageState();
}

class _BoutiquePageState extends State<BoutiquePage>
    with SingleTickerProviderStateMixin {
  late ShopAisle _aisle = widget.aisle;
  final _scroll =
      ScrollController(initialScrollOffset: BoutiquePage.debugInitialScroll);

  /// Le marchand monte de derrière le comptoir au changement de rayon.
  late final _merchant = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 550), value: 1.0);

  @override
  void initState() {
    super.initState();
    unawaited(PhilShop.instance.load());
    unawaited(PhilCoins.instance.load());
    markShopSeen();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _merchant.dispose();
    super.dispose();
  }

  bool get _isPremium =>
      revenue_cat.activeEntitlementIds.contains('accespremium');

  void _setAisle(ShopAisle aisle) {
    if (aisle == _aisle) return;
    PhilHaptics.selectionClick();
    setState(() => _aisle = aisle);
    if (_scroll.hasClients) _scroll.jumpTo(0.0);
    if (MediaQuery.disableAnimationsOf(context)) return;
    _merchant.forward(from: 0.0);
  }

  Future<void> _open(ShopItem item) async {
    PhilHaptics.selectionClick();
    await Navigator.of(context).push(_slideRoute(EssayagePage(item: item)));
    if (mounted) setState(() {});
  }

  Future<void> _premium() async {
    await showPremiumPaywall(context, from: 'shop');
    if (mounted) setState(() {});
  }

  /// Décalage du marchand : de +150 à 0, dépassement de −8 à 65 %.
  static double _merchantOffset(double t) {
    if (t >= 1.0) return 0.0;
    if (t < 0.65) {
      final u = Curves.easeOut.transform(t / 0.65);
      return 150.0 + (-8.0 - 150.0) * u;
    }
    final u = Curves.easeInOut.transform((t - 0.65) / 0.35);
    return -8.0 * (1.0 - u);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final k = width / kHomeV2Width;
    final safeTop = media.padding.top;
    final bottom = media.padding.bottom;
    final clothes = _aisle == ShopAisle.vetements;
    final aisleName = clothes ? 'vetements' : 'meubles';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _green,
        body: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Stack(
            children: [
              ListenableBuilder(
                listenable: PhilShop.instance,
                builder: (context, _) {
                  final shop = PhilShop.instance;
                  final catalog = shop.catalog;
                  return CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      // Décor de l'étal : fond, marchand, comptoir.
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: safeTop + 270.0 * k,
                          child: ClipRect(
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 0.0,
                                  top: safeTop,
                                  width: width,
                                  height: 270.0 * k,
                                  child: Image.asset(
                                      '$_etalDir/${aisleName}_fond.webp',
                                      fit: BoxFit.fill,
                                      gaplessPlayback: true),
                                ),
                                AnimatedBuilder(
                                  animation: _merchant,
                                  builder: (context, child) {
                                    final r = clothes
                                        ? const Rect.fromLTWH(
                                            51.0, 76.0, 143.7, 190.0)
                                        : const Rect.fromLTWH(
                                            38.7, 94.3, 146.3, 171.7);
                                    return Positioned(
                                      left: r.left * k,
                                      top: safeTop +
                                          (r.top +
                                                  _merchantOffset(
                                                      _merchant.value)) *
                                              k,
                                      width: r.width * k,
                                      height: r.height * k,
                                      child: child!,
                                    );
                                  },
                                  child: Image.asset(
                                      '$_etalDir/${aisleName}_marchand.webp',
                                      key: ValueKey(aisleName),
                                      fit: BoxFit.fill,
                                      gaplessPlayback: true),
                                ),
                                Positioned(
                                  left: 0.0,
                                  top: safeTop +
                                      (clothes ? 147.0 : 182.0) * k,
                                  width: width,
                                  height: (clothes ? 123.0 : 88.0) * k,
                                  child: Image.asset(
                                      '$_etalDir/${aisleName}_comptoir.webp',
                                      fit: BoxFit.fill,
                                      gaplessPlayback: true),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!_isPremium)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0.0),
                            child: _PremiumBanner(onTap: _premium),
                          ),
                        ),
                      if (catalog != null)
                        ...clothes
                            ? [
                                ..._section('Tenues complètes', catalog.tenues,
                                    tall: true),
                                ..._section('Vêtements', catalog.vetements),
                              ]
                            : _section('Pour la cabane', catalog.meubles),
                      SliverToBoxAdapter(
                        child: SizedBox(height: 24.0 + 78.0 + bottom),
                      ),
                    ],
                  );
                },
              ),
              // Auvent, flèche et pièces : fixes au-dessus.
              Positioned(
                left: 0.0,
                top: safeTop - 70.0 * k,
                width: width,
                height: 166.0 * k,
                child: IgnorePointer(
                  child: Image.asset('$_etalDir/${aisleName}_auvent.webp',
                      fit: BoxFit.fill, gaplessPlayback: true),
                ),
              ),
              Positioned(
                left: 16.0,
                top: safeTop + 22.0,
                child: ShopBackButton(onTap: () => Navigator.of(context).pop()),
              ),
              Positioned(
                right: 16.0,
                top: safeTop + 22.0,
                child: const HomeCoinPill(),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: _AisleBar(aisle: _aisle, onTap: _setAisle),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _section(String title, List<ShopItem> items,
      {bool tall = false}) {
    final shop = PhilShop.instance;
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 22.0, 20.0, 11.0),
          child: Text(title,
              style: homeV2Text(18.0, FontWeight.w700, Colors.white,
                  lineHeight: 24.0)),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10.0,
            mainAxisSpacing: 10.0,
            mainAxisExtent: tall ? 172.0 : 138.0,
          ),
          delegate: SliverChildBuilderDelegate(
            childCount: items.length,
            (context, i) {
              final item = items[i];
              return _ItemCard(
                item: item,
                owned: shop.ownsAny(item),
                tall: tall,
                onTap: () => _open(item),
              );
            },
          ),
        ),
      ),
    ];
  }
}

/// La page d'essayage glisse depuis la droite en 380 ms.
Route<void> _slideRoute(Widget page) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (context, animation, _, child) => SlideTransition(
        position: Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
            .animate(CurvedAnimation(
                parent: animation,
                curve: _pageCurve,
                reverseCurve: _pageCurve.flipped)),
        child: child,
      ),
    );

/// Bouton blanc en relief : fond [color], dessous [shadow] de [depth].
class _Raised extends StatelessWidget {
  const _Raised({
    required this.width,
    required this.height,
    required this.radius,
    required this.depth,
    required this.color,
    required this.shadow,
    required this.child,
  });

  final double width;
  final double height;
  final double radius;
  final double depth;
  final Color color;
  final Color shadow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height + depth,
      child: Stack(
        children: [
          Positioned(
            left: 0.0,
            right: 0.0,
            top: depth,
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: shadow,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            top: 0.0,
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Flèche de retour : bouton blanc 46 × 46, coins 16, relief de 4.
class ShopBackButton extends StatelessWidget {
  const ShopBackButton({super.key, required this.onTap, this.close = false});

  final VoidCallback onTap;

  /// Croix (fermer) au lieu du chevron.
  final bool close;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: close ? 'Fermer' : 'Retour',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilHaptics.selectionClick();
          onTap();
        },
        child: _Raised(
          width: 46.0,
          height: 46.0,
          radius: 16.0,
          depth: 4.0,
          color: Colors.white,
          shadow: _cardShadow,
          child: CustomPaint(
              painter: close
                  ? const _CrossPainter()
                  : const _ChevronPainter(left: true)),
        ),
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final h = size.height * 0.15;
    final paint = Paint()
      ..color = kHomeV2Ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + Offset(-h, -h), c + Offset(h, h), paint);
    canvas.drawLine(c + Offset(h, -h), c + Offset(-h, h), paint);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => false;
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter({required this.left, this.stroke = 3.6});

  final bool left;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final h = size.height * 0.19;
    final w = h * 1.0;
    final dx = left ? w : -w;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx + dx * 0.5, c.dy - h)
        ..lineTo(c.dx - dx * 0.5, c.dy)
        ..lineTo(c.dx + dx * 0.5, c.dy + h),
      Paint()
        ..color = kHomeV2Ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => false;
}

/// Bandeau Premium, seulement sans abonnement : 358 × 78 avec son relief.
class _PremiumBanner extends StatelessWidget {
  const _PremiumBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Passe au Premium, toutes les affirmations',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, c) => _Raised(
            width: c.maxWidth,
            height: 72.0,
            radius: 24.0,
            depth: 6.0,
            color: _yellow,
            shadow: _yellowShadow,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 16.0,
                  top: 0.0,
                  bottom: 0.0,
                  right: 150.0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Passe au Premium',
                            maxLines: 1,
                            style: homeV2Text(18.0, FontWeight.w700, kHomeV2Ink,
                                lineHeight: 22.0)),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Toutes les affirmations',
                            maxLines: 1,
                            style: homeV2Text(14.0, FontWeight.w500,
                                const Color(0xFF5D4527),
                                lineHeight: 20.0)),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 63.0,
                  top: 7.0,
                  width: 77.0,
                  height: 69.5,
                  child: Image.asset('$_etalDir/premium_phil.webp',
                      fit: BoxFit.fill),
                ),
                Positioned(
                  right: 14.0,
                  top: 21.0,
                  width: 30.0,
                  height: 30.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: const CustomPaint(
                        painter: _ChevronPainter(left: false, stroke: 3.0)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pièce de la boutique, à côté d'un prix.
class _Coin extends StatelessWidget {
  const _Coin({this.size = 22.0});

  final double size;

  @override
  Widget build(BuildContext context) =>
      HomeSticker(homeSticker('haut_piece'), size: size);
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.owned,
    required this.tall,
    required this.onTap,
  });

  final ShopItem item;
  final bool owned;
  final bool tall;
  final VoidCallback onTap;

  /// Vignette affichée : carré centré dans la zone de l'image (mesuré sur
  /// les captures, les vignettes livrées ont une marge transparente).
  double get _imageSize => switch (item.kind) {
        ShopKind.tenue => 107.0,
        ShopKind.vetement => 95.0,
        ShopKind.meuble => 72.0,
      };

  @override
  Widget build(BuildContext context) {
    final box = tall ? 100.0 : 66.0;
    return Semantics(
      button: true,
      label: '${item.nom}, ${owned ? 'à toi' : '${item.prix} pièces'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, c) => _Raised(
            width: c.maxWidth,
            height: c.maxHeight - 5.0,
            radius: 26.0,
            depth: 5.0,
            color: Colors.white,
            shadow: _cardShadow,
            child: Column(
              children: [
                const SizedBox(height: 12.0),
                SizedBox(
                  height: box,
                  width: double.infinity,
                  child: OverflowBox(
                    minWidth: _imageSize,
                    maxWidth: _imageSize,
                    minHeight: _imageSize,
                    maxHeight: _imageSize,
                    child: Image.asset(item.couleurs.first.vignette,
                        width: _imageSize,
                        height: _imageSize,
                        filterQuality: FilterQuality.medium),
                  ),
                ),
                const SizedBox(height: 5.0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(item.nom,
                        maxLines: 1,
                        style: homeV2Text(13.0, FontWeight.w600, _cardInk,
                            lineHeight: 16.0)),
                  ),
                ),
                const SizedBox(height: 3.0),
                SizedBox(
                  height: 22.0,
                  child: owned
                      ? Center(
                          child: Text('À toi',
                              style: homeV2Text(13.0, FontWeight.w500,
                                  const Color(0xFF716C65))),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('${item.prix}',
                                style: homeV2Text(
                                    15.0, FontWeight.w700, _cardInk)),
                            const SizedBox(width: 6.0),
                            const _Coin(size: 24.0),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Barre des rayons : bande de 78 plus la zone sûre, deux boutons.
class _AisleBar extends StatelessWidget {
  const _AisleBar({required this.aisle, required this.onTap});

  final ShopAisle aisle;
  final ValueChanged<ShopAisle> onTap;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      color: _barGreen,
      padding: EdgeInsets.only(top: 5.0, bottom: 5.0 + bottom),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (i, (a, sticker, label)) in const [
              (ShopAisle.vetements, 'onglet_vetements', 'Vêtements'),
              (ShopAisle.meubles, 'onglet_meubles', 'Meubles'),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 10.0),
              Semantics(
                button: true,
                selected: a == aisle,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(a),
                  child: Container(
                    width: 130.0,
                    height: 68.0,
                    decoration: BoxDecoration(
                      color: a == aisle
                          ? Colors.white.withValues(alpha: 0.24)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 3.0),
                        HomeSticker(homeSticker(sticker), size: 42.0),
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(label,
                                  maxLines: 1,
                                  style: homeV2Text(
                                      12.5, FontWeight.w600, Colors.white,
                                      lineHeight: 16.0)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2.0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Essayage
// ---------------------------------------------------------------------------

class EssayagePage extends StatefulWidget {
  const EssayagePage({super.key, required this.item, this.initialColor});

  final ShopItem item;

  /// Couleur montrée à l'ouverture (écran d'essai) ; sinon la première
  /// possédée, ou la première.
  final String? initialColor;

  @override
  State<EssayagePage> createState() => _EssayagePageState();
}

class _EssayagePageState extends State<EssayagePage>
    with TickerProviderStateMixin {
  final _phil = PhilController();
  late ShopColor _color;

  /// Petit saut à chaque couleur (500 ms).
  late final _hop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));

  /// Bouton gris touché : il tremble (300 ms).
  late final _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300));

  /// Cœurs et étoiles de l'achat (1,1 s).
  late final _burst = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));

  /// Arrivée du meuble à l'ouverture : 280 ms d'attente, puis 800 ms.
  late final _arrive = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1080));

  bool _buying = false;

  ShopItem get _item => widget.item;

  @override
  void initState() {
    super.initState();
    final shop = PhilShop.instance;
    _color = _item.color(widget.initialColor ?? '') ??
        _item.couleurs.firstWhere((c) => shop.owns(_item, c),
            orElse: () => _item.couleurs.first);
    shop.addListener(_changed);
    PhilCoins.instance.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_item.isFurniture && !MediaQuery.disableAnimationsOf(context)) {
        _arrive.forward();
      } else {
        _arrive.value = 1.0;
      }
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    PhilShop.instance.removeListener(_changed);
    PhilCoins.instance.removeListener(_changed);
    _phil.dispose();
    _hop.dispose();
    _shake.dispose();
    _burst.dispose();
    _arrive.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _pick(ShopColor color) {
    if (color == _color) return;
    PhilHaptics.selectionClick();
    setState(() => _color = color);
    if (!_still) _hop.forward(from: 0.0);
  }

  Future<void> _action() async {
    final shop = PhilShop.instance;
    if (shop.owns(_item, _color)) {
      if (shop.isUsed(_item, _color)) {
        if (_cannotRemove) return;
        PhilHaptics.selectionClick();
        await shop.remove(_item, _color);
      } else {
        PhilHaptics.lightImpact();
        await shop.use(_item, _color);
      }
      return;
    }
    if (_item.prix > PhilCoins.instance.balance) {
      PhilHaptics.selectionClick();
      if (!_still) _shake.forward(from: 0.0);
      return;
    }
    if (_buying) return;
    _buying = true;
    final ok = await shop.buy(_item, _color);
    _buying = false;
    if (!mounted || !ok) return;
    PhilHaptics.lightImpact();
    if (!_still) {
      _phil.play('joy_jump');
      _burst.forward(from: 0.0);
    }
  }

  /// Meuble de base revenu : rien à retirer (fiche, point 3). Aujourd'hui
  /// un meuble acheté installé peut toujours être enlevé : jamais vrai.
  bool get _cannotRemove => false;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final k = width / kHomeV2Width;
    final safeTop = media.padding.top;
    final bottom = media.padding.bottom;
    final shop = PhilShop.instance;
    final furniture = _item.isFurniture;
    final owned = shop.owns(_item, _color);
    final used = shop.isUsed(_item, _color);
    final top = 392.0 * k;
    final panel = 388.0 * k;

    final phrase = !owned
        ? 'Choisis ta couleur préférée'
        : used
            ? (furniture ? 'Installé dans ta cabane' : 'Phil’ le porte')
            : 'Il est à toi';

    // Phil' : toile 1199 × 1312 à l'échelle de la scène.
    final philRect = furniture
        ? Rect.fromLTWH(98.0 * k, 138.0 * k, 1199.0 * 0.1618 * k,
            1312.0 * 0.1618 * k)
        : Rect.fromLTWH(67.4 * k, 75.8 * k, 1199.0 * 0.2136 * k,
            1312.0 * 0.2136 * k);
    final unit = philRect.width / 1199.0;

    final outfit = shop.layersFor(
        furniture ? shop.state.worn : shop.wornWith(_item, _color));

    final scene = SizedBox(
      height: top,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (furniture)
            Positioned(
              left: 0.0,
              top: (PhilRoom.top - 80.0) * k,
              child: PhilRoom(
                pieces: shop.roomWith(_item, _color),
                k: k,
                wrap: (piece, child) => piece.slot == _item.emplacement
                    ? _Arrival(
                        animation: _arrive,
                        slot: piece.slot,
                        k: k,
                        child: child)
                    : child,
              ),
            )
          else
            Positioned(
              left: 0.0,
              top: -70.0 * k,
              width: width,
              height: 470.0 * k,
              child: Image.asset('$_etalDir/essayage_fond.webp',
                  fit: BoxFit.fill, gaplessPlayback: true),
            ),
          Positioned.fromRect(
            rect: philRect,
            child: AnimatedBuilder(
              animation: _hop,
              builder: (context, child) {
                final t = _hop.value;
                final lift = math.sin(math.pi * t) * 70.0 * unit;
                final r = math.sin(2 * math.pi * t) * 3.0 * math.pi / 180.0;
                return Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.identity()
                    ..translateByDouble(0.0, -lift, 0.0, 1.0)
                    ..rotateZ(r),
                  child: child,
                );
              },
              child: PhilRig(
                face: furniture ? PhilFace.joie : PhilFace.rire,
                controller: _phil,
                still: _still,
                outfit: outfit,
              ),
            ),
          ),
          Positioned.fromRect(
            rect: philRect,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _burst,
                builder: (context, _) => CustomPaint(
                    painter: _BurstPainter(_burst.value, unit)),
              ),
            ),
          ),
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFFDF4E3),
        body: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Stack(
            children: [
              SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(top: safeTop),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: top,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: ClipRect(
                                clipper: const _OpenTopClipper(),
                                child: scene,
                              ),
                            ),
                            Positioned(
                              left: 0.0,
                              right: 0.0,
                              top: panel,
                              height: 30.0,
                              child: const CustomPaint(
                                  painter: _ScallopPainter()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      Text(_item.nom,
                          textAlign: TextAlign.center,
                          style: homeV2Text(20.0, FontWeight.w700, kHomeV2Ink,
                              lineHeight: 26.0)),
                      const SizedBox(height: 1.0),
                      Text(phrase,
                          textAlign: TextAlign.center,
                          style: homeV2Text(14.5, FontWeight.w500, _soft,
                              lineHeight: 20.0)),
                      const SizedBox(height: 13.0),
                      Center(
                        child: AnimatedBuilder(
                          animation: _shake,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(
                                math.sin(_shake.value * math.pi * 4) *
                                    7.0 *
                                    (1.0 - _shake.value),
                                0.0),
                            child: child,
                          ),
                          child: _ActionButton(
                            item: _item,
                            owned: owned,
                            used: used,
                            balance: PhilCoins.instance.balance,
                            onTap: _action,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20.0),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          crossAxisSpacing: 12.0,
                          mainAxisSpacing: 12.0,
                          childAspectRatio: ((width - 32.0 - 24.0) / 3) / 118.0,
                          children: [
                            for (final c in _item.couleurs)
                              _ColorCell(
                                color: c,
                                selected: c == _color,
                                owned: shop.owns(_item, c),
                                onTap: () => _pick(c),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: 24.0 + bottom),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16.0,
                top: safeTop + 22.0,
                child: ShopBackButton(onTap: () => Navigator.of(context).pop()),
              ),
              Positioned(
                right: 16.0,
                top: safeTop + 22.0,
                child: const HomeCoinPill(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bord festonné du bas : cercles de rayon 16,5 tous les 30, centres à
/// y = 4 sous le haut du panneau (392 − 388).
class _ScallopPainter extends CustomPainter {
  const _ScallopPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFDF4E3);
    canvas.drawRect(Rect.fromLTWH(0, 4.0, size.width, size.height), paint);
    for (var x = 15.0; x - 16.5 < size.width; x += 30.0) {
      canvas.drawCircle(Offset(x, 4.0), 16.5, paint);
    }
  }

  @override
  bool shouldRepaint(_ScallopPainter old) => false;
}

/// Meuble qui arrive : décalé puis posé (fiche, point 3).
class _Arrival extends StatelessWidget {
  const _Arrival({
    required this.animation,
    required this.slot,
    required this.k,
    required this.child,
  });

  final Animation<double> animation;
  final String slot;
  final double k;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dx = switch (slot) {
      'lit' || 'mur' => -110.0,
      'coin' => 110.0,
      _ => 0.0,
    };
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        // 280 ms d'attente sur 1 080.
        final t = _pageCurve.transform(
            ((animation.value * 1080.0 - 280.0) / 800.0).clamp(0.0, 1.0));
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(dx * (1.0 - t) * k, -30.0 * (1.0 - t) * k),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Bouton d'action : 260 × 60 relief compris, coins 20, relief de 6.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.item,
    required this.owned,
    required this.used,
    required this.balance,
    required this.onTap,
  });

  final ShopItem item;
  final bool owned;
  final bool used;
  final int balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Color shadow;
    final Color ink;
    final Widget label;
    final String semantics;
    TextStyle style(Color c) =>
        homeV2Text(18.0, FontWeight.w700, c, lineHeight: 22.0);
    if (!owned && item.prix <= balance) {
      (color, shadow, ink) = (_yellow, _yellowShadow, kHomeV2Ink);
      semantics = 'Acheter pour ${item.prix} pièces';
      label = Row(mainAxisSize: MainAxisSize.min, children: [
        Text('${item.prix}', style: style(ink)),
        const SizedBox(width: 10.0),
        const _Coin(size: 26.0),
      ]);
    } else if (!owned) {
      (color, shadow, ink) =
          (const Color(0xFFE6DFD0), const Color(0xFFC9C0AD), _soft);
      final missing = item.prix - balance;
      semantics = 'Il te manque $missing pièces';
      label = Row(mainAxisSize: MainAxisSize.min, children: [
        Text('Il te manque $missing', style: style(ink)),
        const SizedBox(width: 10.0),
        const _Coin(size: 26.0),
      ]);
    } else {
      (color, shadow, ink) =
          (const Color(0xFF5CB873), const Color(0xFF459A5B), Colors.white);
      final text = used
          ? 'Enlever'
          : item.isFurniture
              ? 'Installer'
              : 'Mettre';
      semantics = text;
      label = Text(text, style: style(ink));
    }
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: _Raised(
          width: 260.0,
          // 60 avec le relief (mesuré sur les captures).
          height: 54.0,
          radius: 20.0,
          depth: 6.0,
          color: color,
          shadow: shadow,
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: label),
          ),
        ),
      ),
    );
  }
}

class _ColorCell extends StatelessWidget {
  const _ColorCell({
    required this.color,
    required this.selected,
    required this.owned,
    required this.onTap,
  });

  final ShopColor color;
  final bool selected;
  final bool owned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${color.nom}${owned ? ', à toi' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26.0),
            border: Border.all(
                color: selected ? _yellow : Colors.white, width: 4.0),
          ),
          child: Stack(
            children: [
              Center(
                child: OverflowBox(
                  maxWidth: 96.0,
                  maxHeight: 96.0,
                  child: Image.asset(color.vignette,
                      width: 96.0,
                      height: 96.0,
                      filterQuality: FilterQuality.medium),
                ),
              ),
              if (owned)
                const Positioned(right: 3.0, top: 3.0, child: ShopCheck()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coche verte de 26 (celle des missions de l'accueil).
class ShopCheck extends StatelessWidget {
  const ShopCheck({super.key, this.size = 26.0});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF5CB873),
        borderRadius: BorderRadius.circular(size * 0.31),
      ),
      child: CustomPaint(painter: _CheckPainter()),
    );
  }
}

class _CheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 28.0);
    canvas.drawPath(
      Path()
        ..moveTo(7.5, 14.5)
        ..lineTo(12.0, 19.0)
        ..lineTo(20.5, 9.0),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => false;
}

/// 8 petits cœurs et étoiles qui partent en cercle autour de Phil'.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.unit);

  final double t;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.0 || t >= 1.0) return;
    final center = Offset(size.width / 2, size.height * 0.42);
    final e = Curves.easeOutCubic.transform(t);
    final opacity = t < 0.7 ? 1.0 : (1.0 - t) / 0.3;
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4 + 0.2;
      final r = (180.0 + 260.0 * e) * unit;
      final p = center + Offset(math.cos(a), math.sin(a)) * r;
      final s = (i.isEven ? 7.0 : 8.0) * (0.6 + 0.4 * e);
      if (i.isEven) {
        _heart(canvas, p, s, opacity);
      } else {
        _star(canvas, p, s, opacity);
      }
    }
  }

  void _heart(Canvas canvas, Offset c, double s, double opacity) {
    final path = Path()
      ..moveTo(c.dx, c.dy + s * 0.9)
      ..cubicTo(c.dx - s * 1.3, c.dy, c.dx - s * 0.9, c.dy - s * 1.1, c.dx,
          c.dy - s * 0.35)
      ..cubicTo(c.dx + s * 0.9, c.dy - s * 1.1, c.dx + s * 1.3, c.dy, c.dx,
          c.dy + s * 0.9)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(
        path, Paint()..color = const Color(0xFFE8737A).withValues(alpha: opacity));
  }

  void _star(Canvas canvas, Offset c, double s, double opacity) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + s * 0.18, c.dy - s * 0.18, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx + s * 0.18, c.dy + s * 0.18, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx - s * 0.18, c.dy + s * 0.18, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - s * 0.18, c.dy - s * 0.18, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(
        path, Paint()..color = const Color(0xFFF2D27A).withValues(alpha: opacity));
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// Coupe en bas seulement : le haut du décor déborde dans la barre d'état.
class _OpenTopClipper extends CustomClipper<Rect> {
  const _OpenTopClipper();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-100.0, -1000.0, size.width + 100.0, size.height);

  @override
  bool shouldReclip(_OpenTopClipper old) => false;
}
