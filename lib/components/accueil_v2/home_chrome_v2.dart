import 'dart:async';

import '/backend/phil_coins.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/accueil_v2/phil_rig.dart';
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/tester_mode.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// En-tête de l'accueil v2 : réglages à gauche, série de jours et pièces à
/// droite (fiche, section 5). Hauteur 84, posé sous la barre d'état.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.streak,
    required this.onSettings,
  });

  /// Jours de suite (`users.currentstreak`).
  final int streak;
  final VoidCallback onSettings;

  static const height = 84.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Réglages : taille 46, centre (38, 42), zone touchable 48 × 48.
            Positioned(
              left: 14.0,
              top: 18.0,
              child: Semantics(
                button: true,
                label: 'Réglages',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSettings,
                  // Version de test : appui long = décor suivant.
                  onLongPress: kTesterTools
                      ? () {
                          PhilHaptics.mediumImpact();
                          nextHomeDecor();
                        }
                      : null,
                  child: SizedBox.square(
                    dimension: 48.0,
                    child: Center(
                      child:
                          HomeSticker(homeSticker('haut_reglages'), size: 46.0),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 16.0,
              top: 23.0,
              child: ListenableBuilder(
                listenable: PhilCoins.instance,
                builder: (context, _) => Row(
                  children: [
                    _Pill(
                      sticker: 'haut_flamme',
                      stickerSize: 49.0,
                      textStart: 40.0,
                      value: streak,
                      label: 'Série de $streak jours',
                    ),
                    const SizedBox(width: 14.0),
                    _Pill(
                      sticker: 'haut_piece',
                      stickerSize: 48.0,
                      textStart: 42.0,
                      value: PhilCoins.instance.balance,
                      label: '${PhilCoins.instance.balance} pièces',
                    ),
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

/// Pastille des pièces (accueil, boutique), suit le solde.
class HomeCoinPill extends StatelessWidget {
  const HomeCoinPill({super.key});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: ListenableBuilder(
        listenable: PhilCoins.instance,
        builder: (context, _) => _Pill(
          sticker: 'haut_piece',
          stickerSize: 48.0,
          textStart: 42.0,
          value: PhilCoins.instance.balance,
          label: '${PhilCoins.instance.balance} pièces',
        ),
      ),
    );
  }
}

/// Pastille blanche de 38 : le sticker déborde de 9 à gauche et 6 en haut.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.sticker,
    required this.stickerSize,
    required this.textStart,
    required this.value,
    required this.label,
  });

  final String sticker;
  final double stickerSize;
  final double textStart;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 38.0,
            padding: EdgeInsets.only(left: textStart, right: 14.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19.0),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value.toDouble()),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                '${v.round()}',
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: homeV2Text(17.0, FontWeight.w600, kHomeV2Ink),
              ),
            ),
          ),
          Positioned(
            left: -9.0,
            top: -6.0,
            child: HomeSticker(homeSticker(sticker), size: stickerSize),
          ),
        ],
      ),
    );
  }
}

/// Onglets de la barre de navigation v2.
enum HomeNavTab { home, affirmations, manifest, breathe, shop }

/// Boutique pas encore visitée : point rouge sur son onglet.
final homeShopUnseen = ValueNotifier(false);
const _shopSeenKey = 'home_v2_shop_seen';

Future<void> loadShopSeen() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    homeShopUnseen.value = !(prefs.getBool(_shopSeenKey) ?? false);
  } catch (_) {}
}

void markShopSeen() {
  if (!homeShopUnseen.value) return;
  homeShopUnseen.value = false;
  unawaited(SharedPreferences.getInstance()
      .then((prefs) => prefs.setBool(_shopSeenKey, true))
      .catchError((_) => true));
}

/// Barre de navigation v2 : bande de 78 (plus la zone sûre) à la couleur du
/// décor, cinq colonnes égales, stickers et libellés blancs.
class HomeNavBar extends StatelessWidget {
  const HomeNavBar({
    super.key,
    required this.decor,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final HomeDecor decor;
  final HomeNavTab? selected;
  final ValueChanged<HomeNavTab> onTap;

  /// Couleur imposée (écran de lecture : `barre` du paysage), sinon celle
  /// du décor.
  final Color? color;

  static const height = 78.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    const items = [
      (HomeNavTab.home, 'nav_maison', 'Maison', 40.0),
      (HomeNavTab.affirmations, 'nav_affirmations', 'Affirmations', 40.0),
      (HomeNavTab.manifest, 'nav_manifester', 'Manifester', 38.0),
      (HomeNavTab.breathe, 'nav_respirer', 'Respirer', 40.0),
      (HomeNavTab.shop, 'nav_boutique', 'Boutique', 40.0),
    ];
    return AnimatedContainer(
      duration: Duration(milliseconds: color != null ? 1100 : 300),
      color: color ?? decor.nav,
      padding: EdgeInsets.fromLTRB(4.0, 5.0, 4.0, 5.0 + bottom),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: ValueListenableBuilder<bool>(
          valueListenable: homeShopUnseen,
          builder: (context, unseen, _) => Row(
            children: [
              for (final (tab, sticker, label, size) in items)
                Expanded(
                  child: _NavItem(
                    sticker: sticker,
                    label: label,
                    size: size,
                    selected: tab == selected,
                    dot: tab == HomeNavTab.shop && unseen,
                    onTap: () {
                      if (tab != selected) PhilHaptics.selectionClick();
                      onTap(tab);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.sticker,
    required this.label,
    required this.size,
    required this.selected,
    required this.dot,
    required this.onTap,
  });

  final String sticker;
  final String label;
  final double size;
  final bool selected;
  final bool dot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 68.0,
          margin: const EdgeInsets.symmetric(horizontal: 1.0),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.25)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(15.0),
          ),
          child: Column(
            children: [
              const SizedBox(height: 8.5),
              SizedBox.square(
                dimension: 40.0,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    HomeSticker(homeSticker(sticker), size: size),
                    if (dot)
                      Positioned(
                        right: -1.5,
                        top: 0.0,
                        child: Container(
                          width: 10.0,
                          height: 10.0,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0525F),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                                strokeAlign: BorderSide.strokeAlignOutside),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: homeV2Text(12.0, FontWeight.w500, Colors.white,
                          lineHeight: 16.0),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Boutique, pas encore dessinée : Phil' et « La boutique arrive bientôt »
/// aux couleurs du décor.
class HomeShopPage extends StatefulWidget {
  const HomeShopPage({super.key, required this.decor});

  final HomeDecor decor;

  @override
  State<HomeShopPage> createState() => _HomeShopPageState();
}

class _HomeShopPageState extends State<HomeShopPage> {
  final _phil = PhilController();

  @override
  void initState() {
    super.initState();
    markShopSeen();
  }

  @override
  void dispose() {
    _phil.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decor = widget.decor;
    return ColoredBox(
      color: decor.ground,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32.0, 0.0, 32.0, 100.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    PhilHaptics.lightImpact();
                    _phil.play('pet_happy');
                  },
                  child: SizedBox(
                    width: 186.0,
                    height: 203.5,
                    child: PhilRig(
                      face: PhilFace.joie,
                      controller: _phil,
                      still: MediaQuery.disableAnimationsOf(context),
                    ),
                  ),
                ),
                const SizedBox(height: 28.0),
                Text(
                  'La boutique arrive bientôt',
                  textAlign: TextAlign.center,
                  style: homeV2Text(22.0, FontWeight.w700, decor.text),
                ),
                const SizedBox(height: 8.0),
                Text(
                  'Garde tes pièces : bientôt, tu pourras gâter Phil\' avec des vêtements et des meubles.',
                  textAlign: TextAlign.center,
                  style: homeV2Text(
                      15.0, FontWeight.w500, decor.text.withValues(alpha: 0.85),
                      lineHeight: 21.0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
