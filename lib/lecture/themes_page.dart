import 'dart:async';

import '/backend/daily_missions.dart';
import '/backend/user_stats.dart';
import '/boutique/boutique_page.dart' show ShopBackButton, ShopCheck;
import '/components/accueil_v2/home_v2_style.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/themes.dart';
import '/components/daily_missions_ui.dart';
import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import '/lecture/lecture_feed.dart';
import '/lecture/paysages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Écran Thèmes (docs/phil/lecture/FICHE.md, point 5) : Auto, Jour, Nuit
/// et les 8 lieux. Remplace la grille de `themepop_widget.dart` (gardée,
/// plus affichée).

const _green = Color(0xFF3F8F70);
const _selectorGreen = Color(0xFF377D61);
const _yellow = Color(0xFFFFCF5C);
const _yellowShadow = Color(0xFFDFA437);

/// Ouvre les thèmes du capybara (`lib/components/capy/themes.dart`) ;
/// l'ancien écran [ThemesPage] reste dans le projet. La mission « Changer
/// de thème » compte à la fermeture, si le paysage ou le mode a changé.
Future<void> openThemes(BuildContext context) async {
  final theme = LectureTheme.instance;
  final avant = '${theme.id} ${theme.mode}';
  await Navigator.of(context, rootNavigator: true).push<void>(capyRoute(
    (_) => CapyThemes(
      premium: () => _isPremium,
      onPremium: () async {
        await showPremiumPaywall(context, from: 'themes');
      },
      onChoix: () => UserStats.increment('content.themeChanges'),
    ),
    venue: CapyVenue.bas,
  ));
  if ('${theme.id} ${theme.mode}' != avant && context.mounted) {
    // Le temps que l'écran redescende.
    unawaited(recordMission(context, DailyMission.theme,
        delay: const Duration(milliseconds: 520)));
  }
}

bool get _isPremium =>
    revenue_cat.activeEntitlementIds.contains('accespremium');

class ThemesPage extends StatefulWidget {
  const ThemesPage({super.key});

  @override
  State<ThemesPage> createState() => _ThemesPageState();
}

class _ThemesPageState extends State<ThemesPage> {
  final _theme = LectureTheme.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_theme.load());
    _theme.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _theme.removeListener(_changed);
    super.dispose();
  }

  Future<void> _select(Landscape landscape) async {
    if (!landscape.free && !_isPremium) {
      PhilHaptics.selectionClick();
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ThemePreviewPage(landscape: landscape)));
      if (mounted) setState(() {});
      return;
    }
    PhilHaptics.selectionClick();
    await _theme.choose(id: landscape.id);
    UserStats.increment('content.themeChanges');
    if (mounted) {
      await recordMission(context, DailyMission.theme);
    }
  }

  void _setMode(LandscapeMode mode) {
    if (mode == _theme.mode) return;
    PhilHaptics.selectionClick();
    unawaited(_theme.choose(mode: mode));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final catalog = LandscapeCatalog.loaded;
    final premium = _isPremium;
    final width = media.size.width;
    final cardWidth = (width - 32.0 - 14.0) / 2.0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _green,
        body: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Padding(
            padding: EdgeInsets.only(top: media.padding.top),
            child: Column(
              children: [
                SizedBox(
                  height: 84.0,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 16.0,
                        top: 22.0,
                        child: ShopBackButton(
                          close: true,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ),
                      Positioned(
                        left: 80.0,
                        right: 80.0,
                        top: 22.0,
                        height: 40.0,
                        child: Center(
                          child: Text('Thèmes',
                              style: homeV2Text(
                                  21.0, FontWeight.w700, Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Segmented<LandscapeMode>(
                    values: LandscapeMode.values,
                    selected: _theme.mode,
                    label: (m) => m.label,
                    background: _selectorGreen,
                    inactive: Colors.white,
                    onSelect: _setMode,
                  ),
                ),
                SizedBox(
                  height: 42.0,
                  child: Center(
                    child: Text(_theme.mode.hint,
                        style: homeV2Text(14.5, FontWeight.w500, Colors.white)),
                  ),
                ),
                Expanded(
                  child: catalog == null
                      ? const SizedBox.shrink()
                      : GridView.builder(
                          padding: EdgeInsets.fromLTRB(
                              16.0, 0.0, 16.0, media.padding.bottom + 24.0),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14.0,
                            mainAxisSpacing: 11.0,
                            mainAxisExtent: 126.0 + 10.0 + 19.0,
                            childAspectRatio: cardWidth / 155.0,
                          ),
                          itemCount: catalog.all.length,
                          itemBuilder: (context, i) {
                            final l = catalog.all[i];
                            return _ThemeCard(
                              landscape: l,
                              mode: _theme.mode,
                              selected: l.id == _theme.id,
                              badge: premium
                                  ? null
                                  : l.free
                                      ? _Badge.free
                                      : _Badge.crown,
                              onTap: () => _select(l),
                            );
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

/// Sélecteur à onglets (Auto / Jour / Nuit, Jour / Nuit) : hauteur 46,
/// coins 18, onglet actif blanc.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.background,
    required this.inactive,
    required this.onSelect,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final Color background;
  final Color inactive;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46.0,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18.0),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == selected,
                label: label(v),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == selected ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: Text(label(v),
                        maxLines: 1,
                        style: homeV2Text(16.0, FontWeight.w600,
                            v == selected ? kHomeV2Ink : inactive)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _Badge { free, crown }

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.landscape,
    required this.mode,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final Landscape landscape;
  final LandscapeMode mode;
  final bool selected;
  final _Badge? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final day = Image.asset(landscape.day.vignette,
        fit: BoxFit.cover, gaplessPlayback: true);
    final night = Image.asset(landscape.night.vignette,
        fit: BoxFit.cover, gaplessPlayback: true);
    final Widget picture = switch (mode) {
      LandscapeMode.jour => day,
      LandscapeMode.nuit => night,
      LandscapeMode.auto => Stack(
          fit: StackFit.expand,
          children: [
            day,
            ClipPath(clipper: const _AutoClipper(), child: night),
          ],
        ),
    };
    return Semantics(
      button: true,
      selected: selected,
      label: '${landscape.nom}${badge == _Badge.crown ? ', avec Premium' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 126.0,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Ombre basse de 5.
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: 5.0,
                    height: 126.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: selected
                            ? _yellowShadow
                            : const Color.fromRGBO(20, 50, 35, 0.22),
                        borderRadius: BorderRadius.circular(24.0),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected ? _yellow : Colors.white,
                        borderRadius: BorderRadius.circular(24.0),
                      ),
                      padding: const EdgeInsets.all(4.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20.0),
                        child: picture,
                      ),
                    ),
                  ),
                  if (selected)
                    const Positioned(
                        left: 12.0, top: 12.0, child: ShopCheck(size: 28.0)),
                  if (badge == _Badge.free)
                    Positioned(
                      right: 11.0,
                      top: 8.0,
                      child: Container(
                        height: 26.0,
                        padding: const EdgeInsets.symmetric(horizontal: 9.0),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13.0),
                        ),
                        child: Text('Gratuit',
                            style:
                                homeV2Text(12.5, FontWeight.w600, kHomeV2Ink)),
                      ),
                    )
                  else if (badge == _Badge.crown)
                    Positioned(
                      right: 11.0,
                      top: 8.0,
                      child: Container(
                        width: 32.0,
                        height: 26.0,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13.0),
                        ),
                        child: const CustomPaint(
                            size: Size(18.0, 14.0), painter: CrownPainter()),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10.0),
            Text(landscape.nom,
                maxLines: 1,
                style: homeV2Text(14.0, FontWeight.w600, Colors.white,
                    lineHeight: 19.0)),
          ],
        ),
      ),
    );
  }
}

/// En Auto, la nuit recouvre le jour dans le polygone (62 %, 0) (100 %, 0)
/// (100 %, 100 %) (38 %, 100 %).
class _AutoClipper extends CustomClipper<Path> {
  const _AutoClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * 0.62, 0.0)
    ..lineTo(size.width, 0.0)
    ..lineTo(size.width, size.height)
    ..lineTo(size.width * 0.38, size.height)
    ..close();

  @override
  bool shouldReclip(_AutoClipper old) => false;
}

/// Couronne jaune cernée d'encre (pas d'image livrée : dessinée).
class CrownPainter extends CustomPainter {
  const CrownPainter({this.fill = const Color(0xFFFFC53D)});

  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.08, h * 0.25)
      ..lineTo(w * 0.32, h * 0.55)
      ..lineTo(w * 0.5, h * 0.12)
      ..lineTo(w * 0.68, h * 0.55)
      ..lineTo(w * 0.92, h * 0.25)
      ..lineTo(w * 0.84, h * 0.92)
      ..lineTo(w * 0.16, h * 0.92)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = kHomeV2Ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.09
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(CrownPainter old) => old.fill != fill;
}

/// Aperçu d'un lieu premium sans abonnement : paysage plein écran, Jour /
/// Nuit et « Débloquer ce thème ».
class ThemePreviewPage extends StatefulWidget {
  const ThemePreviewPage({super.key, required this.landscape});

  final Landscape landscape;

  @override
  State<ThemePreviewPage> createState() => _ThemePreviewPageState();
}

class _ThemePreviewPageState extends State<ThemePreviewPage> {
  late bool _night = LectureTheme.instance.night;

  Future<void> _unlock() async {
    final bought = await showPremiumPaywall(context, from: 'themes');
    if (!mounted) return;
    if (bought) {
      await LectureTheme.instance.choose(id: widget.landscape.id);
      if (!mounted) return;
      UserStats.increment('content.themeChanges');
      unawaited(recordMission(context, DailyMission.theme));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scene = widget.landscape.scene(_night);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          scene.night ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: scene.skyColors.first,
        body: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Stack(
            children: [
              Positioned.fill(child: LandscapeBackground(scene: scene)),
              Positioned.fill(
                top: media.padding.top,
                child: Stack(
                  children: [
                    Positioned(
                      left: 16.0,
                      top: 22.0,
                      child: ShopBackButton(
                          onTap: () => Navigator.of(context).pop()),
                    ),
                    Positioned(
                      left: 80.0,
                      right: 80.0,
                      top: 24.0,
                      height: 40.0,
                      child: Center(
                        child: TweenAnimationBuilder<Color?>(
                          tween: ColorTween(end: scene.text),
                          duration: const Duration(milliseconds: 1100),
                          builder: (context, c, _) => Text(widget.landscape.nom,
                              style: homeV2Text(21.0, FontWeight.w700, c!)),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: LectureFeed(
                          scene: scene,
                          count: 1,
                          item: (_) => const LectureItem(
                              text: 'Je suis exactement là où je dois être.',
                              label: 'Foi',
                              liked: false),
                          onLike: (_) {},
                          onChanged: (_) {},
                          showHeart: false,
                          contentTop: 122.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                // Calé en bas comme le paysage (mesuré sur iPhone 16e).
                bottom: media.padding.bottom + 30.0,
                child: Column(
                  children: [
                    SizedBox(
                      width: 200.0,
                      child: Segmented<bool>(
                        values: const [false, true],
                        selected: _night,
                        label: (n) => n ? 'Nuit' : 'Jour',
                        background: const Color.fromRGBO(20, 30, 40, 0.28),
                        inactive: scene.text,
                        onSelect: (n) {
                          PhilHaptics.selectionClick();
                          setState(() => _night = n);
                        },
                      ),
                    ),
                    const SizedBox(height: 26.0),
                    GestureDetector(
                      onTap: _unlock,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 24.0),
                        height: 58.0,
                        decoration: BoxDecoration(
                          color: _yellowShadow,
                          borderRadius: BorderRadius.circular(22.0),
                        ),
                        alignment: Alignment.topCenter,
                        child: Container(
                          height: 52.0,
                          decoration: BoxDecoration(
                            color: _yellow,
                            borderRadius: BorderRadius.circular(22.0),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CustomPaint(
                                size: Size(22.0, 17.0),
                                painter: CrownPainter(fill: _yellow),
                              ),
                              const SizedBox(width: 14.0),
                              Text('Débloquer ce thème',
                                  style: homeV2Text(
                                      18.0, FontWeight.w700, kHomeV2Ink)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: scene.text),
                      duration: const Duration(milliseconds: 1100),
                      builder: (context, c, _) => Text(
                          'Tous les thèmes avec Phil’O Premium',
                          style: homeV2Text(14.5, FontWeight.w500, c!)),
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
