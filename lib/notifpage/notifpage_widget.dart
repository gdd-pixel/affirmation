import 'dart:async';

import '/custom_code/phil_haptics.dart';
import '/backend/notification_settings.dart';
import '/components/affirmation_source.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/permissions_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'notifpage_model.dart';
export 'notifpage_model.dart';

/// Réglages des notifications d'affirmations : activation, nombre par jour,
/// plage horaire et source des affirmations. Chaque modification est
/// enregistrée automatiquement.
class NotifpageWidget extends StatefulWidget {
  const NotifpageWidget({super.key});

  static String routeName = 'notifpage';
  static String routePath = '/notifpage';

  @override
  State<NotifpageWidget> createState() => _NotifpageWidgetState();
}

class _NotifpageWidgetState extends State<NotifpageWidget>
    with WidgetsBindingObserver {
  late NotifpageModel _model;

  NotificationSettings? _settings;

  /// Notifications autorisées par iOS pour l'app.
  bool? _systemAllowed;

  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NotifpageModel());
    WidgetsBinding.instance.addObserver(this);
    logFirebaseEvent('screen_view', parameters: {'screen_name': 'notifpage'});
    _load();
  }

  @override
  void dispose() {
    // Enregistre une modification encore en attente.
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      if (_settings != null) {
        saveNotificationSettings(_settings!);
      }
    }
    WidgetsBinding.instance.removeObserver(this);
    _model.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Retour depuis les réglages d'iOS : l'autorisation a pu changer.
    if (state == AppLifecycleState.resumed) {
      _refreshSystemPermission();
    }
  }

  Future<void> _load() async {
    final settings = await loadNotificationSettings();
    final allowed = await getPermissionStatus(notificationsPermission);
    if (mounted) {
      setState(() {
        _settings = settings;
        _systemAllowed = allowed;
      });
    }
  }

  Future<void> _refreshSystemPermission() async {
    final allowed = await getPermissionStatus(notificationsPermission);
    if (mounted) {
      setState(() => _systemAllowed = allowed);
    }
  }

  Future<void> _allowInSystem() async {
    if (await notificationsPermission.isPermanentlyDenied) {
      await openAppSettings();
    } else {
      await requestPermission(notificationsPermission);
    }
    await _refreshSystemPermission();
  }

  /// Applique une modification et l'enregistre peu après (plusieurs appuis
  /// rapides sur « + » ne déclenchent qu'un enregistrement).
  void _update(NotificationSettings settings) {
    PhilHaptics.selectionClick();
    setState(() => _settings = settings);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), () {
      saveNotificationSettings(settings);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final settings = _settings;

    return Scaffold(
      backgroundColor: theme.primary,
      body: SafeArea(
        child: settings == null
            ? Center(
                child: CircularProgressIndicator.adaptive(
                  valueColor: AlwaysStoppedAnimation<Color>(theme.action),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 32.0),
                children: [
                  PhilPageHeader(
                    title: 'Notifications',
                    onBack: () => context.safePop(),
                  ),
                  const SizedBox(height: 22.0),
                  if (_systemAllowed == false && settings.enabled) ...[
                    _SystemPermissionBanner(onAllow: _allowInSystem),
                    const SizedBox(height: 14.0),
                  ],
                  _SettingsCard(
                    children: [
                      _SwitchRow(
                        label: 'Recevoir des affirmations',
                        value: settings.enabled,
                        onChanged: (value) =>
                            _update(settings.copyWith(enabled: value)),
                      ),
                    ],
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: settings.enabled ? 1.0 : 0.4,
                    child: IgnorePointer(
                      ignoring: !settings.enabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 18.0),
                          _SettingsCard(
                            children: [
                              _StepperRow(
                                label: 'Combien par jour',
                                value: '${settings.dailyCount}x',
                                onMinus: settings.dailyCount >
                                        NotificationSettings.minCount
                                    ? () => _update(settings.copyWith(
                                        dailyCount: settings.dailyCount - 1))
                                    : null,
                                onPlus: settings.dailyCount <
                                        NotificationSettings.maxCount
                                    ? () => _update(settings.copyWith(
                                        dailyCount: settings.dailyCount + 1))
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18.0),
                          _SettingsCard(
                            children: [
                              // Pas d'une heure ; l'heure de début reste avant
                              // l'heure de fin.
                              _StepperRow(
                                label: 'Heure de début',
                                value: formatMinutesOfDay(settings.start),
                                onMinus: settings.start >= 60
                                    ? () => _update(settings.copyWith(
                                        start: settings.start - 60))
                                    : null,
                                onPlus: settings.start + 60 < settings.end
                                    ? () => _update(settings.copyWith(
                                        start: settings.start + 60))
                                    : null,
                              ),
                              const Divider(height: 1.0, color: kPhilSoftPink),
                              _StepperRow(
                                label: 'Heure de fin',
                                value: formatMinutesOfDay(settings.end),
                                onMinus: settings.end - 60 > settings.start
                                    ? () => _update(settings.copyWith(
                                        end: settings.end - 60))
                                    : null,
                                onPlus: settings.end + 60 < 24 * 60
                                    ? () => _update(settings.copyWith(
                                        end: settings.end + 60))
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 28.0),
                          Text(
                            'Choisis le contenu de tes notifications'
                                .toUpperCase(),
                            style: GoogleFonts.poppins(
                              color: theme.secondary,
                              fontSize: 15.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4.0),
                          Text(
                            'Sélectionne la source des affirmations à afficher',
                            style: philSubtitleStyle(fontSize: 12.0),
                          ),
                          const SizedBox(height: 14.0),
                          for (final source in kAffirmationSources)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: AffirmationSourceCard(
                                source: source,
                                selected: source.mode == settings.source,
                                onTap: () => _update(
                                    settings.copyWith(source: source.mode)),
                              ),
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

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return PhilCard(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 4.0),
      shadowOffset: 5.0,
      child: Column(children: children),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: theme.action,
          ),
        ],
      ),
    );
  }
}

/// Ligne « libellé  [−] valeur [+] ». Un bouton à `null` est désactivé.
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    Widget button(IconData icon, VoidCallback? onTap) => GestureDetector(
          onTap: onTap,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: onTap == null ? 0.3 : 1.0,
            child: Container(
              width: 30.0,
              height: 30.0,
              decoration: BoxDecoration(
                color: theme.action,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(color: kPhilActionShadow, offset: Offset(0.0, 2.0)),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 20.0),
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          button(Icons.remove_rounded, onMinus),
          SizedBox(
            width: 64.0,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 15.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          button(Icons.add_rounded, onPlus),
        ],
      ),
    );
  }
}

/// Notifications refusées dans les réglages d'iOS : rien ne peut s'afficher.
class _SystemPermissionBanner extends StatelessWidget {
  const _SystemPermissionBanner({required this.onAllow});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: kPhilSoftPink,
        borderRadius: BorderRadius.circular(22.0),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_off_rounded, color: theme.action),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(
              'Les notifications sont désactivées pour Phil\'O dans les '
              'réglages de ton téléphone.',
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          TextButton(
            onPressed: onAllow,
            style: TextButton.styleFrom(
              backgroundColor: theme.action,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Activer',
              style: GoogleFonts.poppins(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
