import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/backend/user_stats.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/phil_haptics.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/components/category_meta.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'category_model.dart';
export 'category_model.dart';

/// Feuille « Catégories » : toucher une catégorie la coche ou la décoche.
/// Les catégories cochées alimentent le fil « Pour toi » de la page
/// principale (champ `selectedCategories` du compte).
class CategoryWidget extends StatefulWidget {
  const CategoryWidget({super.key, this.embedded = false});

  /// Affichée comme onglet de la page principale (sans croix ni marge pour
  /// l'heure), au lieu d'une feuille plein écran.
  final bool embedded;

  @override
  State<CategoryWidget> createState() => _CategoryWidgetState();
}

class _CategoryWidgetState extends State<CategoryWidget> {
  late CategoryModel _model;

  /// Sélection affichée, mise à jour tout de suite au toucher.
  late Set<Category> _selected;

  bool get _isPremium =>
      revenue_cat.activeEntitlementIds.contains('accespremium');

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => CategoryModel());
    final stored = (currentUserDocument?.selectedCategories ?? const [])
        .map(deserializeEnum<Category>)
        .whereType<Category>()
        .toSet();
    _selected = stored.isEmpty ? kDefaultCategories.toSet() : stored;
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  /// Écran d'achat (depuis la feuille des catégories).
  Future<void> _openPaywall({bool closeFirst = false}) async {
    if (closeFirst) {
      Navigator.pop(context);
    }
    await showPremiumPaywall(context, from: 'categories');
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _toggle(CategoryMeta meta) async {
    if (meta.premium && !_isPremium) {
      await _openPaywall();
      return;
    }
    final selected = {..._selected};
    if (!selected.remove(meta.category)) {
      selected.add(meta.category);
    }
    // Au moins une catégorie reste cochée, sinon le fil serait vide.
    if (selected.isEmpty) {
      PhilHaptics.heavyImpact();
      return;
    }
    PhilHaptics.selectionClick();
    setState(() => _selected = selected);
    await currentUserReference!.update({
      'selectedCategories': selected.map((c) => c.serialize()).toList(),
    });
    UserStats.increment('content.categoryChanges');
    if (mounted) {
      await recordMission(context, DailyMission.categories);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final columns = MediaQuery.sizeOf(context).width > 600 ? 3 : 2;
    // La feuille modale retire la marge du haut de MediaQuery : on reprend
    // celle de l'écran pour passer sous l'heure et la Dynamic Island.
    final topInset = widget.embedded
        ? 0.0
        : MediaQueryData.fromView(View.of(context)).padding.top;

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: theme.primary,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24.0, topInset + 12.0, 24.0, 32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PhilPageHeader(
              title: 'Catégories',
              onBack: widget.embedded ? null : () => Navigator.pop(context),
              closeIcon: true,
            ),
            const SizedBox(height: 18.0),
            Text(
              'Coche les catégories que tu souhaites voir dans ton fil '
              '« Pour toi »',
              textAlign: TextAlign.center,
              style: philSubtitleStyle(fontSize: 15.0),
            ),
            const SizedBox(height: 24.0),
            if (!_isPremium) ...[
              _PremiumBanner(
                onTap: () =>
                    _openPaywall(closeFirst: !widget.embedded),
              ),
              const SizedBox(height: 24.0),
            ],
            GridView.count(
              crossAxisCount: columns,
              crossAxisSpacing: 22.0,
              mainAxisSpacing: 22.0,
              childAspectRatio: 0.98,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(right: 7.0, bottom: 7.0),
              children: [
                _CategoryCard(
                  label: kCategories.first.label,
                  image: kCategories.first.image,
                  selected: _selected.contains(kCategories.first.category),
                  onTap: () => _toggle(kCategories.first),
                ),
                _CategoryCard(
                  label: kFavoritesLabel,
                  image: kFavoritesImage,
                  onTap: () => context.pushNamed(SwipePageFavWidget.routeName),
                ),
                for (final meta in kCategories.skip(1))
                  _CategoryCard(
                    label: meta.label,
                    image: meta.image,
                    selected: _selected.contains(meta.category),
                    locked: meta.premium && !_isPremium,
                    onTap: () => _toggle(meta),
                  ),
              ],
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
    final theme = FlutterFlowTheme.of(context);
    return PhilCard(
      onTap: onTap,
      color: theme.action,
      padding: const EdgeInsets.fromLTRB(20.0, 18.0, 16.0, 18.0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DÉBLOQUE TOUTES LES CATÉGORIES',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'Accède aux affirmations premium',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40.0,
            height: 40.0,
            decoration: const BoxDecoration(
              color: Color(0x40FFFFFF),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const FaIcon(FontAwesomeIcons.crown,
                color: Colors.white, size: 17.0),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.label,
    required this.image,
    required this.onTap,
    this.selected,
    this.locked = false,
  });

  final String label;
  final String image;
  final VoidCallback onTap;

  /// `null` : carte sans sélection (ex. « Mes favoris »).
  final bool? selected;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final isSelected = selected == true;

    return PhilCard(
      onTap: onTap,
      selected: isSelected,
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8.0, 10.0, 8.0, 12.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22.0, 12.0, 22.0, 2.0),
                      child: Image.asset(image, fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    label.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: philCardLabelStyle(context),
                  ),
                ],
              ),
            ),
          ),
          if (selected != null)
            Positioned(
              top: 12.0,
              left: 12.0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22.0,
                height: 22.0,
                decoration: BoxDecoration(
                  color: isSelected ? theme.action : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? theme.action : kPhilCardShadow,
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 15.0)
                    : null,
              ),
            ),
          if (locked)
            const Positioned(
              top: 14.0,
              right: 14.0,
              child: FaIcon(FontAwesomeIcons.crown,
                  color: Color(0xFFE2AB85), size: 15.0),
            ),
        ],
      ),
    );
  }
}
