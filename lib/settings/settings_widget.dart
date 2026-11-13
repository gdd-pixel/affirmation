import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/custom_code/widget_status.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'settings_model.dart';
export 'settings_model.dart';

/// Create a Profile/Settings page for a daily affirmation app called I am,
/// calm minimalist design (cream #FAF7F2, lavender #7C6CF2, rounded 24).
///
/// Top: AppBar with title “I am” and close icon.
/// Premium banner card (dark navy) → “Try I am Premium – all categories,
/// affirmations, themes ad-free!”, with crystal illustration, tappable to
/// /premium.
/// Below: “Your streak” card showing 7-day progress (circle with number, days
/// Ven–Jeu, small dots, share icon).
/// Section title “PARAMÈTRES”.
/// List of items with icons and chevrons: Preferences → /preferences,
/// Followed topics → /topics, App icon → /app_icon, Reminders → /reminders,
/// Widgets → /widgets, Streak → /streak_details.
/// Scrollable layout, soft shadows, fade-in animation.
/// Touch actions navigate to routes.
/// Widget names: PremiumBanner, StreakCard, SettingsList, SettingsItem,
/// CloseButton.
class SettingsWidget extends StatefulWidget {
  const SettingsWidget({super.key});

  static String routeName = 'settings';
  static String routePath = '/settings';

  @override
  State<SettingsWidget> createState() => _SettingsWidgetState();
}

class _SettingsWidgetState extends State<SettingsWidget> {
  late SettingsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SettingsModel());

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'settings'});
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: theme.primary,
        body: SafeArea(
          top: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 32.0),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PhilPageHeader(
                  title: 'I am',
                  trailing: PhilBackButton(
                    close: true,
                    onTap: () {
                      print('IconButton pressed ...');
                    },
                  ),
                ),
                // Bandeau premium.
                PhilCard(
                  color: theme.action,
                  padding: const EdgeInsets.fromLTRB(20.0, 18.0, 16.0, 18.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.max,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Try I am Premium'.toUpperCase(),
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 16.0,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              'All categories, affirmations, themes ad-free!',
                              style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 13.0,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Image.network(
                        'https://images.unsplash.com/photo-1656670502516-c1c778d06f49?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w0NTYyMDF8MHwxfHJhbmRvbXx8fHx8fHx8fDE3NjEzNDU2MTN8&ixlib=rb-4.1.0&q=80&w=1080',
                        width: 60.0,
                        height: 60.0,
                        fit: BoxFit.contain,
                      ),
                    ].divide(const SizedBox(width: 16.0)),
                  ),
                ),
                // Série.
                PhilCard(
                  padding: const EdgeInsets.all(18.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Your streak'.toUpperCase(),
                            style: _sectionTitleStyle(context),
                          ),
                          Icon(
                            Icons.share_rounded,
                            color: theme.action,
                            size: 20.0,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 60.0,
                                height: 60.0,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: theme.action,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '7',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 24.0,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                'days',
                                textAlign: TextAlign.center,
                                style: philSubtitleStyle(fontSize: 12.0),
                              ),
                            ],
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (final day in const [
                                      'Ven',
                                      'Sam',
                                      'Dim',
                                      'Lun',
                                      'Mar',
                                      'Mer',
                                      'Jeu',
                                    ])
                                      Text(
                                        day,
                                        style: GoogleFonts.poppins(
                                          color: kPhilSubtitle,
                                          fontSize: 10.0,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (var i = 0; i < 7; i++)
                                      Container(
                                        width: 8.0,
                                        height: 8.0,
                                        decoration: BoxDecoration(
                                          color: theme.action,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ].divide(const SizedBox(height: 8.0)),
                            ),
                          ),
                        ].divide(const SizedBox(width: 8.0)),
                      ),
                    ].divide(const SizedBox(height: 16.0)),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.max,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('PARAMÈTRES', style: _sectionTitleStyle(context)),
                    PhilCard(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          const _SettingsItem(
                            icon: Icons.settings_rounded,
                            label: 'Preferences',
                          ),
                          const _SettingsDivider(),
                          const _SettingsItem(
                            icon: Icons.favorite_rounded,
                            label: 'Followed topics',
                          ),
                          const _SettingsDivider(),
                          const _SettingsItem(
                            icon: Icons.apps_rounded,
                            label: 'App icon',
                          ),
                          const _SettingsDivider(),
                          _SettingsItem(
                            icon: Icons.notifications_rounded,
                            label: 'Notifs',
                            onTap: () async {
                              context.pushNamed(NotifpageWidget.routeName);
                            },
                          ),
                          if (hasHomeWidget) ...[
                            const _SettingsDivider(),
                            const _SettingsItem(
                              icon: Icons.widgets_rounded,
                              label: 'Widgets',
                            ),
                          ],
                          const _SettingsDivider(),
                          const _SettingsItem(
                            icon: Icons.local_fire_department_rounded,
                            label: 'Streak',
                          ),
                        ],
                      ),
                    ),
                  ].divide(const SizedBox(height: 14.0)),
                ),
              ].divide(const SizedBox(height: 24.0)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Petit titre de section : « PARAMÈTRES ».
TextStyle _sectionTitleStyle(BuildContext context) => GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary,
      fontSize: 15.0,
      fontWeight: FontWeight.w800,
    );

class _SettingsItem extends StatelessWidget {
  const _SettingsItem({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return InkWell(
      splashColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Row(
          children: [
            Icon(icon, color: theme.action, size: 20.0),
            const SizedBox(width: 16.0),
            Expanded(
              child: Text(
                label,
                style: philBodyStyle(context,
                    fontSize: 15.0, fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: kPhilInactive,
              size: 22.0,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1.0,
      thickness: 1.0,
      indent: 56.0,
      endIndent: 20.0,
      color: kPhilSoftPink,
    );
  }
}
