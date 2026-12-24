import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/backend/user_stats.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/phil_haptics.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/schema/enums/enums.dart';
import '/components/category_meta.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import '/index.dart';
import 'package:flutter/material.dart';
import '/categories/categories_mosaic.dart';
import 'dart:async';
import 'category_model.dart';
export 'category_model.dart';

/// Feuille « Catégories » : toucher une catégorie la coche ou la décoche.
/// Les catégories cochées alimentent le fil « Pour toi » de la page
/// principale (champ `selectedCategories` du compte).
class CategoryWidget extends StatefulWidget {
  const CategoryWidget({super.key, this.embedded = false, this.onBack});

  /// Flèche en haut à gauche (retour au fil depuis la page principale).
  final VoidCallback? onBack;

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

  /// Développement : position de départ de la mosaïque (captures).
  static double debugInitialScroll = 0.0;

  @override
  Widget build(BuildContext context) {
    // Mosaïque de Studio (docs/phil/categories/FICHE.md). La feuille modale
    // retire la marge du haut : on reprend celle de l'écran.
    final topInset = widget.embedded
        ? 0.0
        : MediaQueryData.fromView(View.of(context)).padding.top;
    final premium = _isPremium;
    return Padding(
      padding: EdgeInsets.only(top: topInset),
      child: CategoriesMosaic(
        initialScroll: debugInitialScroll,
        selectedCount: _selected.length,
        showPremium: !premium,
        onBack: widget.onBack ??
            (widget.embedded ? null : () => Navigator.pop(context)),
        onPremium: () => _openPaywall(closeFirst: !widget.embedded),
        label: (card) => card.category == null
            ? kFavoritesLabel
            : categoryMetaFor(card.category)?.label ?? card.id,
        selected: (card) =>
            card.category != null && _selected.contains(card.category),
        mark: (card) {
          if (card.category == null) return MosaicMark.chevron;
          final meta = categoryMetaFor(card.category);
          if (meta != null && meta.premium && !premium) {
            return MosaicMark.crown;
          }
          return _selected.contains(card.category)
              ? MosaicMark.check
              : MosaicMark.none;
        },
        onTapCard: (card) {
          if (card.category == null) {
            context.pushNamed(SwipePageFavWidget.routeName);
            return;
          }
          final meta = categoryMetaFor(card.category);
          if (meta != null) unawaited(_toggle(meta));
        },
      ),
    );
  }
}
