import '/custom_code/phil_haptics.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/components/phil_style.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widget_status.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/widget_tutorial/widget_tutorial_widget.dart';
import '/components/affirmation_source.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Page « Widgets » : aperçu de l'affirmation affichée par le widget, état
/// d'installation et choix de la source des affirmations.
///
/// Si le widget n'est pas installé, une pop-up invite à l'installer.
class WidgetsPageWidget extends StatefulWidget {
  const WidgetsPageWidget({super.key, this.embedded = false});

  /// Affichée comme onglet de la page principale (barre de navigation en
  /// dessous) : pas de bouton retour.
  final bool embedded;

  static String routeName = 'widgets';
  static String routePath = '/widgets';

  @override
  State<WidgetsPageWidget> createState() => _WidgetsPageWidgetState();
}

class _WidgetsPageWidgetState extends State<WidgetsPageWidget>
    with WidgetsBindingObserver {
  String? _preview;
  bool? _installed;
  String _mode = 'general';
  bool _changing = false;

  /// Source « Mes manifestations » choisie mais aucune manifestation écrite :
  /// le widget affiche alors des affirmations générales, et l'aperçu invite à
  /// en écrire une.
  bool _noManifestation = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    logFirebaseEvent('screen_view', parameters: {'screen_name': 'widgets'});
    final storedMode = valueOrDefault(currentUserDocument?.widgetMode, '');
    if (kAffirmationSources.any((s) => s.mode == storedMode)) {
      _mode = storedMode;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // L'utilisateur revient souvent de l'écran verrouillé après avoir
    // installé le widget : on met l'état à jour.
    if (state == AppLifecycleState.resumed) {
      _refreshInstalled();
    }
  }

  Future<void> _load() async {
    await _syncPreview();
    final installed = await isAffirmationWidgetInstalled();
    if (!mounted) {
      return;
    }
    setState(() => _installed = installed);
    if (installed == false) {
      await _openTutorial();
    } else if (installed == true) {
      await DailyMissions.instance.add(DailyMission.widget);
    }
  }

  Future<void> _refreshInstalled() async {
    final installed = await isAffirmationWidgetInstalled();
    if (mounted) {
      setState(() => _installed = installed);
      // Widget installé pendant que l'app était en arrière-plan : bravo !
      if (installed == true) {
        await recordMission(context, DailyMission.widget);
      }
    }
  }

  Future<void> _changeAffirmation() async {
    if (_changing || _noManifestation) {
      return;
    }
    setState(() => _changing = true);
    final text = await actions.changeWidgetAffirmation();
    if (!mounted) {
      return;
    }
    setState(() {
      _changing = false;
      if (!text.startsWith('error:')) {
        _preview = text;
      }
    });
  }

  Future<void> _selectSource(String mode) async {
    if (mode == _mode) {
      return;
    }
    PhilHaptics.selectionClick();
    setState(() => _mode = mode);
    await currentUserReference!.update(createUsersRecordData(widgetMode: mode));
    await _syncPreview();
  }

  /// Met à jour le contenu du widget, puis son aperçu.
  Future<void> _syncPreview() async {
    // Renvoie « mode effectif:nombre:index » ; sans manifestation, le mode
    // effectif retombe sur « general ».
    final result = await actions.syncWidgetContent();
    final preview = await currentWidgetAffirmation();
    if (mounted) {
      setState(() {
        _noManifestation =
            _mode == 'myAffirmations' && !result.startsWith('myAffirmations:');
        _preview = preview;
      });
    }
  }

  /// Écran d'installation animé ; il se ferme tout seul une fois le widget
  /// installé.
  Future<void> _openTutorial() async {
    await context.pushNamed(WidgetTutorialWidget.routeName);
    await _refreshInstalled();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    // Page compacte : tout tient sur l'écran, au-dessus de la barre de
    // navigation.
    final content = ListView(
      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 12.0),
      children: [
        PhilPageHeader(
          title: 'Widgets',
          onBack: widget.embedded ? null : () => context.safePop(),
        ),
        const SizedBox(height: 22.0),
        _SectionTitle(
          title: 'En ce moment sur ton widget',
          subtitle:
              'Voici l\'affirmation qui s\'affichera sur ton $widgetScreenName',
        ),
        const SizedBox(height: 14.0),
        Center(
          child: Container(
            width: MediaQuery.sizeOf(context).width * 0.75,
            constraints: const BoxConstraints(minHeight: 80.0),
            padding:
                const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
            decoration: philCardDecoration(shadowOffset: 0.0),
            alignment: Alignment.center,
            child: Text(
              _noManifestation
                  ? 'Écris ta première affirmation pour la voir '
                      'apparaître ici'
                  : _preview ?? '…',
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        if (!_noManifestation) ...[
          const SizedBox(height: 16.0),
          Center(
            child: GestureDetector(
              onTap: _changeAffirmation,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14.0, vertical: 7.0),
                decoration: BoxDecoration(
                  color: kPhilSoftPink,
                  borderRadius: BorderRadius.circular(100.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sync_rounded, size: 15.0, color: theme.action),
                    const SizedBox(width: 6.0),
                    Text(
                      'Changer d\'affirmation',
                      style: GoogleFonts.poppins(
                        color: theme.action,
                        fontSize: 12.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        // Encadré affiché seulement tant que le widget n'est pas installé.
        if (_installed == false) ...[
          const SizedBox(height: 24.0),
          _InstallStatusCard(onTap: _openTutorial),
        ],
        const SizedBox(height: 28.0),
        const _SectionTitle(
          title: 'Choisis le contenu de ton widget',
          subtitle: 'Sélectionne la source des affirmations à afficher',
        ),
        const SizedBox(height: 14.0),
        for (final source in kAffirmationSources)
          Padding(
            padding: const EdgeInsets.only(bottom: 14.0, right: 5.0),
            child: AffirmationSourceCard(
              source: source,
              selected: source.mode == _mode,
              compact: true,
              onTap: () => _selectSource(source.mode),
            ),
          ),
      ],
    );
    if (widget.embedded) {
      return content;
    }
    return Scaffold(
      backgroundColor: theme.primary,
      body: SafeArea(child: content),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: GoogleFonts.poppins(
            color: theme.secondary,
            fontSize: 15.0,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4.0),
        // Plus clair que le titre.
        Text(
          subtitle,
          style: philSubtitleStyle(fontSize: 12.5).copyWith(
            color: kPhilInactive,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Carte « Widget pas encore installé » (avec les points de la mission du
/// jour) : ouvre le tutoriel.
class _InstallStatusCard extends StatelessWidget {
  const _InstallStatusCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 5.0),
      child: PhilCard(
        onTap: onTap,
        radius: 20.0,
        shadowOffset: 5.0,
        padding: const EdgeInsets.fromLTRB(12.0, 10.0, 16.0, 10.0),
        child: Row(
          children: [
            Image.asset(
              'assets/images/mascotte_widget.png',
              width: 60.0,
              height: 60.0,
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WIDGET PAS ENCORE INSTALLÉ',
                    style: philCardLabelStyle(context, fontSize: 12.5),
                  ),
                  Text(
                    'Voir comment l\'installer',
                    style: GoogleFonts.poppins(
                      color: theme.action,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            // Mission du jour « Installer ton widget ».
            ListenableBuilder(
              listenable: DailyMissions.instance,
              builder: (context, _) =>
                  DailyMissions.instance.isDone(DailyMission.widget)
                      ? const SizedBox.shrink()
                      : Text(
                          '+ ${DailyMission.widget.points} pt',
                          style: GoogleFonts.poppins(
                            color: theme.action,
                            fontSize: 14.0,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
