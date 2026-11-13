import '/components/onboarding_paywall.dart' show showPremiumPaywall;
import '/backend/user_stats.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/phil_haptics.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/app_themes.dart';
import '/components/phil_style.dart';
import '/components/theme_grid.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/revenue_cat_util.dart' as revenue_cat;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'themepop_model.dart';
export 'themepop_model.dart';

/// Feuille « Sélectionner un thème » : filtres par famille et grille des
/// thèmes. Le thème choisi s'applique tout de suite à la page principale.
class ThemepopWidget extends StatefulWidget {
  const ThemepopWidget({super.key});

  @override
  State<ThemepopWidget> createState() => _ThemepopWidgetState();
}

class _ThemepopWidgetState extends State<ThemepopWidget> {
  late ThemepopModel _model;

  /// Filtre actif ; `null` = « Tous ».
  ThemeFamily? _family;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ThemepopModel());
    _model.themeselec =
        philThemeById(valueOrDefault(currentUserDocument?.currentheme, '')).id;
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  bool get _isPremium =>
      revenue_cat.activeEntitlementIds.contains('accespremium');

  Future<void> _select(PhilTheme theme) async {
    if (!theme.free && !_isPremium) {
      await showPremiumPaywall(context, from: 'themes');
      if (mounted) {
        setState(() {});
      }
      return;
    }
    PhilHaptics.selectionClick();
    setState(() => _model.themeselec = theme.id);
    await currentUserReference!.update(createUsersRecordData(
      currentheme: theme.id,
      darkmode: theme.isDark,
    ));
    UserStats.increment('content.themeChanges');
    if (mounted) {
      await recordMission(context, DailyMission.theme);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = FlutterFlowTheme.of(context);
    final themes = _family == null
        ? kPhilThemes
        : kPhilThemes.where((t) => t.families.contains(_family)).toList();

    Widget chip(String label, ThemeFamily? family) {
      final selected = _family == family;
      return GestureDetector(
        onTap: () {
          setState(() => _family = family);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: selected ? app.action : Colors.white,
            borderRadius: BorderRadius.circular(100.0),
            border: Border.all(
              color: selected ? app.action : kPhilSoftPink,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              color: selected ? Colors.white : app.secondary,
              fontSize: 13.0,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      );
    }

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.92,
      decoration: BoxDecoration(
        color: app.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32.0)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10.0),
          Container(
            width: 40.0,
            height: 4.0,
            decoration: BoxDecoration(
              color: kPhilCardShadow.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(100.0),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 0.0),
            child: PhilPageHeader(
              title: 'Sélectionner un thème',
              onBack: () => Navigator.pop(context),
              closeIcon: true,
            ),
          ),
          const SizedBox(height: 18.0),
          SizedBox(
            height: 38.0,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              children: [
                chip('Tous', null),
                for (final family in ThemeFamily.values) ...[
                  const SizedBox(width: 8.0),
                  chip(kThemeFamilyLabels[family]!, family),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16.0),
          Expanded(
            child: ThemeGrid(
              themes: themes,
              selectedId: _model.themeselec ?? '',
              isPremium: _isPremium,
              onSelect: _select,
              padding: EdgeInsets.fromLTRB(
                  20.0, 4.0, 20.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
          ),
        ],
      ),
    );
  }
}
