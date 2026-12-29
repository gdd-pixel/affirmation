import 'dart:async';

import '/custom_code/phil_haptics.dart';
import '/backend/notification_settings.dart';
import '/components/affirmation_source.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/reglages.dart';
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

  /// Écran du capybara (`ECRANS.notifs` du prototype). L'ancien dessin est
  /// gardé plus bas, plus affiché.
  static const _capy = true;

  /// Heures proposées pour le début et la fin (prototype).
  static final _heures = [
    for (var h = 6; h <= 23; h++) h * 60,
  ];

  /// Sources d'affirmations que le serveur sait envoyer, avec leur icône.
  static const _sources = [
    ('general', 'Affirmations générales', 'cat_general'),
    ('favorites', 'Mes favoris', 'cat_favoris'),
    ('myAffirmations', 'Mes phrases du carnet', 'mission_manifestations'),
  ];

  Future<void> _choisitHeure(NotificationSettings s,
      {required bool debut}) async {
    final v = await showCapyFeuille<int>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14.0),
            child: Text(debut ? 'Commence à' : 'Se termine à',
                textAlign: TextAlign.center, style: capyH2),
          ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9.0,
            crossAxisSpacing: 9.0,
            childAspectRatio: 78.0 / 48.0,
            children: [
              for (final h in _heures)
                () {
                  final interdit = debut ? h >= s.end : h <= s.start;
                  final choisi = (debut ? s.start : s.end) == h;
                  return Opacity(
                    opacity: interdit ? 0.3 : 1.0,
                    child: Semantics(
                      button: true,
                      enabled: !interdit,
                      selected: choisi,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: interdit
                            ? null
                            : () {
                                PhilSons.tap();
                                Navigator.of(context).pop(h);
                              },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: choisi ? kCapyJaune : Colors.white,
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          child: Text(formatMinutesOfDay(h),
                              style: capyTexte(16.0, FontWeight.w600)),
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          ),
        ],
      ),
    );
    if (v != null && mounted) {
      _update(debut ? s.copyWith(start: v) : s.copyWith(end: v));
    }
  }

  Widget _pasCapy(CapyTrait trait, String label, VoidCallback? onTap) =>
      CapyRelief(
        onTap: onTap ?? () => PhilSons.vib(const [10, 20, 10]),
        son: false,
        label: label,
        width: 42.0,
        height: 42.0,
        rayon: 15.0,
        creux: 4.0,
        couleur: const Color(0xFFF1EDE4),
        opacite: onTap == null ? 0.45 : 1.0,
        alignment: Alignment.center,
        child: trait == CapyTrait.plus
            ? const CapyPicto(CapyTrait.plus, taille: 24.0)
            : Container(
                width: 12.0,
                height: 3.6,
                decoration: BoxDecoration(
                    color: kCapyInk, borderRadius: BorderRadius.circular(2.0)),
              ),
      );

  Widget _heureCapy(String texte, VoidCallback onTap) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            PhilSons.tap();
            onTap();
          },
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 15.0, vertical: 9.0),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EDE4),
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Text(texte, style: capyTexte(17.0, FontWeight.w700)),
          ),
        ),
      );

  Widget _buildCapy(BuildContext context) {
    final s = _settings;
    return CapyPage(
      titre: 'Notifications',
      enfants: s == null
          ? const [
              SizedBox(height: 120.0),
              Center(child: CircularProgressIndicator(color: Colors.white)),
            ]
          : [
              if (_systemAllowed == false && s.enabled) ...[
                CapyLigne(
                  onTap: _allowInSystem,
                  couleur: kCapyJaune,
                  ombre: kCapyJauneOmbre,
                  titre: 'Les notifications sont coupées',
                  sous: 'Touche ici pour les autoriser sur ce téléphone',
                  couleurSous: const Color(0xFF6D4A14),
                  padding: const EdgeInsets.fromLTRB(18.0, 9.0, 12.0, 11.0),
                  apres: const [CapySuite()],
                ),
                const SizedBox(height: 11.0),
              ],
              CapyCarte(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18.0, vertical: 0.0),
                child: CapyRang('Recevoir des affirmations',
                    taille: 16.0,
                    apres: CapyInter(
                        valeur: s.enabled,
                        label: 'Recevoir des affirmations',
                        onChange: (v) => _update(s.copyWith(enabled: v)))),
              ),
              const SizedBox(height: 11.0),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: s.enabled ? 1.0 : 0.45,
                child: IgnorePointer(
                  ignoring: !s.enabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CapyCarte(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18.0, vertical: 16.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('Combien par jour',
                                  style: capyTexte(16.0, FontWeight.w600)),
                            ),
                            _pasCapy(
                                CapyTrait.pause,
                                'Moins',
                                s.dailyCount > NotificationSettings.minCount
                                    ? () => _update(s.copyWith(
                                        dailyCount: s.dailyCount - 1))
                                    : null),
                            SizedBox(
                              width: 52.0,
                              child: Text('${s.dailyCount}',
                                  textAlign: TextAlign.center,
                                  style: capyTexte(22.0, FontWeight.w700)),
                            ),
                            _pasCapy(
                                CapyTrait.plus,
                                'Plus',
                                s.dailyCount < NotificationSettings.maxCount
                                    ? () => _update(s.copyWith(
                                        dailyCount: s.dailyCount + 1))
                                    : null),
                          ],
                        ),
                      ),
                      const SizedBox(height: 11.0),
                      CapyCarte(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18.0, vertical: 2.0),
                        child: Column(
                          children: [
                            CapyRang('Commence à',
                                taille: 16.0,
                                apres: _heureCapy(formatMinutesOfDay(s.start),
                                    () => _choisitHeure(s, debut: true))),
                            const CapyFilet(),
                            CapyRang('Se termine à',
                                taille: 16.0,
                                apres: _heureCapy(formatMinutesOfDay(s.end),
                                    () => _choisitHeure(s, debut: false))),
                          ],
                        ),
                      ),
                      const CapyTitreBloc('Aperçu'),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14.0, vertical: 12.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(24.0),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44.0,
                              height: 44.0,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: kCapyJaune,
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Image.asset(capyImg('visage_content'),
                                  width: 36.0),
                            ),
                            const SizedBox(width: 12.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text('Phil’O',
                                            style: capyTexte(
                                                13.0, FontWeight.w700)),
                                      ),
                                      Text(formatMinutesOfDay(s.start),
                                          style: capyTexte(13.0,
                                              FontWeight.w400, kCapyGris)),
                                    ],
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text('J’avance à mon rythme.',
                                      style: capyTexte(14.5, FontWeight.w500,
                                          kCapyInk, 19.0 / 14.5)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const CapyTitreBloc('Ce que Phil’ t’envoie'),
                      for (final (i, src) in _sources.indexed) ...[
                        if (i > 0) const SizedBox(height: 10.0),
                        CapyLigne(
                          onTap: () => _update(s.copyWith(source: src.$1)),
                          active: s.source == src.$1,
                          avant: capyTuileIcone(src.$3),
                          titre: src.$2,
                          apres: [CapyCase(s.source == src.$1)],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_capy) return _buildCapy(context);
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
