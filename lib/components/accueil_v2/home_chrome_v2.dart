import 'dart:async';

import '/components/capy/capy_effets.dart';
import '/components/capy/capy_ui.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/accueil_v2/phil_rig.dart';
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/tester_mode.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// En-tête de l'accueil (prototype, `haut` dans `core.js`) : réglages à
/// gauche (54, à 14 ; 14), série de jours et pièces à droite (à 16 ; 20,
/// écart 18). Hauteur 84 points du prototype, posé sous la barre d'état.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.streak,
    required this.onSettings,
    this.onStreak,
    this.onCoins,
  });

  /// Jours de suite (`users.currentstreak`).
  final int streak;
  final VoidCallback onSettings;

  /// Toucher la série ou les pièces.
  final VoidCallback? onStreak, onCoins;

  static const height = 84.0;

  @override
  Widget build(BuildContext context) {
    return CapyEchelle(
      hauteur: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 14.0,
            top: 14.0,
            child: Semantics(
              button: true,
              label: 'Réglages',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  PhilSons.tap();
                  onSettings();
                },
                // Version de test : appui long = lieu suivant.
                onLongPress: kTesterTools
                    ? () {
                        PhilHaptics.mediumImpact();
                        nextHomeDecor();
                      }
                    : null,
                child: Image.asset(capyIcone('haut_reglages'),
                    width: 54.0,
                    height: 54.0,
                    filterQuality: FilterQuality.medium),
              ),
            ),
          ),
          Positioned(
            right: 16.0,
            top: 20.0,
            child: Row(
              children: [
                CapyPastille.serie(valeur: streak, onTap: onStreak),
                const SizedBox(width: 18.0),
                CapyPastille.pieces(onTap: onCoins),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille des pièces (accueil, boutique), suit le solde.
class HomeCoinPill extends StatelessWidget {
  const HomeCoinPill({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: CapyPastille.pieces(onTap: onTap),
      );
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

/// Barre de navigation (prototype, `.nav` dans `style.css`) : bande de 78
/// (plus la zone sûre) à la couleur du lieu, cinq colonnes égales, icônes
/// de 43 et libellés blancs.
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

  /// Couleur imposée (écran de lecture : `barre` du paysage ; la nuit sur
  /// l'accueil), sinon celle du lieu.
  final Color? color;

  static const height = 78.0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    const items = [
      (HomeNavTab.home, 'nav_maison', 'Maison'),
      (HomeNavTab.affirmations, 'nav_affirmations', 'Affirmations'),
      (HomeNavTab.manifest, 'nav_manifester', 'Manifester'),
      (HomeNavTab.breathe, 'nav_respirer', 'Respirer'),
      (HomeNavTab.shop, 'nav_boutique', 'Boutique'),
    ];
    return AnimatedContainer(
      duration: Duration(milliseconds: color != null ? 1100 : 400),
      color: color ?? decor.nav,
      padding: EdgeInsets.only(bottom: bottom),
      child: CapyEchelle(
        hauteur: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5.0, 5.0, 5.0, 7.0),
          child: ValueListenableBuilder<bool>(
            valueListenable: homeShopUnseen,
            builder: (context, unseen, _) => Row(
              children: [
                for (final (tab, icone, label) in items)
                  Expanded(
                    child: HomeNavItem(
                      icone: icone,
                      label: label,
                      selected: tab == selected,
                      dot: tab == HomeNavTab.shop && unseen,
                      onTap: () {
                        PhilSons.joue('onglet', 0.4);
                        PhilSons.vib(const [8]);
                        onTap(tab);
                      },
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

/// Un onglet de la barre : icône de 43, libellé, fond clair quand il est choisi.
class HomeNavItem extends StatefulWidget {
  const HomeNavItem({
    super.key,
    required this.icone,
    required this.label,
    required this.selected,
    this.dot = false,
    required this.onTap,
  });

  final String icone;
  final String label;
  final bool selected;
  final bool dot;
  final VoidCallback onTap;

  @override
  State<HomeNavItem> createState() => HomeNavItemState();
}

class HomeNavItemState extends State<HomeNavItem> {
  bool _bas = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _bas = true),
        onTapUp: (_) => setState(() => _bas = false),
        onTapCancel: () => setState(() => _bas = false),
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.22)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18.0),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: _bas ? 0.86 : (selected ? 1.08 : 1.0),
                      duration: const Duration(milliseconds: 250),
                      curve: kCapyRebond,
                      child: Transform.translate(
                        offset: Offset(0.0, selected ? -1.0 : 0.0),
                        child: Image.asset(capyIcone(widget.icone),
                            width: 43.0,
                            height: 43.0,
                            filterQuality: FilterQuality.medium),
                      ),
                    ),
                    const SizedBox(height: 1.0),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        textScaler: TextScaler.noScaling,
                        style: capyTexte(
                            11.4,
                            selected ? FontWeight.w600 : FontWeight.w500,
                            Colors.white,
                            1.2),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.dot)
                Positioned(
                  right: 12.0,
                  top: 4.0,
                  child: Container(
                    width: 12.0,
                    height: 12.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2505F),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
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
