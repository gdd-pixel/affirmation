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
import '/components/capy/capy_ui.dart';
import '/components/capy/reglages.dart';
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
      // Capybara : le bouton « Installer le widget » ouvre le tutoriel, il
      // ne s'ouvre plus tout seul.
      if (!_capy || widget.embedded) await _openTutorial();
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
    // Par-dessus cet écran, qu'il vienne des réglages ou d'une mission.
    await Navigator.of(context, rootNavigator: true)
        .push<void>(capyRoute((_) => const WidgetTutorialWidget()));
    await _refreshInstalled();
  }

  /// Écran du capybara (`ECRANS.widgets` du prototype). L'ancien dessin est
  /// gardé plus bas, plus affiché.
  static const _capy = true;

  /// Les trois sources que le widget sait afficher, avec leur icône.
  static const _sourcesCapy = [
    ('general', 'Affirmations générales', 'cat_general'),
    ('favorites', 'Mes favoris', 'cat_favoris'),
    ('myAffirmations', 'Mes phrases du carnet', 'mission_manifestations'),
  ];

  int _tour = 0;

  Future<void> _changeCapy() async {
    PhilSons.joue('page_tourne', 0.35);
    PhilSons.vib(const [8]);
    await _changeAffirmation();
    if (mounted) setState(() => _tour++);
  }

  Widget _buildCapy(BuildContext context) {
    final texte = _noManifestation
        ? 'Écris ta première phrase dans le carnet pour la voir ici.'
        : _preview ?? '…';
    return CapyPage(
      titre: 'Widgets',
      fond: kReglagesBleuVert,
      enfants: [
        Padding(
          padding: const EdgeInsets.only(top: 4.0, bottom: 14.0),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                key: ValueKey(_tour),
                tween: Tween(begin: _tour == 0 ? 1.0 : 0.0, end: 1.0),
                duration: const Duration(milliseconds: 280),
                builder: (context, t, child) => Opacity(
                  opacity: 0.4 + 0.6 * t,
                  child: Transform.scale(
                      scale: t < 0.6
                          ? 0.95 + 0.07 * (t / 0.6)
                          : 1.02 - 0.02 * ((t - 0.6) / 0.4),
                      child: child),
                ),
                child: CapyWidgetApercu(texte),
              ),
              const SizedBox(height: 12.0),
              if (!_noManifestation)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _changeCapy,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18.0, vertical: 10.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(18.0),
                      ),
                      child: Text('Changer d’affirmation',
                          style:
                              capyTexte(15.0, FontWeight.w600, Colors.white)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_installed == true)
          CapyCarte(
            padding:
                const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
            child: Row(
              children: [
                const CapyPicto(CapyTrait.coche,
                    taille: 26.0, couleur: kCapyVert),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Text('Ton widget est installé',
                      style: capyTexte(15.8, FontWeight.w600)),
                ),
              ],
            ),
          )
        else if (_installed == false)
          CapyBouton('Installer le widget', onTap: _openTutorial),
        const CapyTitreBloc('Ce que le widget affiche'),
        for (final (i, src) in _sourcesCapy.indexed) ...[
          if (i > 0) const SizedBox(height: 10.0),
          CapyLigne(
            onTap: () => _selectSource(src.$1),
            active: _mode == src.$1,
            avant: capyTuileIcone(src.$3),
            titre: src.$2,
            apres: [
              if (_mode == src.$1)
                const CapyPicto(CapyTrait.coche,
                    taille: 26.0, couleur: kCapyVert),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_capy && !widget.embedded) return _buildCapy(context);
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

/// Aperçu du widget (`widgetH` du prototype) : 300 × 142, ciel, deux
/// collines, soleil, la phrase à gauche et Phil' calme à droite.
class CapyWidgetApercu extends StatelessWidget {
  const CapyWidgetApercu(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300.0,
      height: 142.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28.0),
        boxShadow: const [
          BoxShadow(color: Color(0x40143C37), offset: Offset(0.0, 6.0)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28.0),
        child: Stack(
          children: [
            const Positioned.fill(
                child: CustomPaint(painter: _CollinesPainter())),
            Positioned(
              right: 14.0,
              bottom: 6.0,
              height: 100.0,
              child: Image.asset(capyImg('p_calme'), fit: BoxFit.contain),
            ),
            Positioned(
              left: 18.0,
              top: 14.0,
              width: 172.0,
              height: 100.0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  texte,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: capyTexte(texte.length > 70 ? 14.0 : 17.0,
                      FontWeight.w600, const Color(0xFF17452F), 1.26),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollinesPainter extends CustomPainter {
  const _CollinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300.0, size.height / 142.0);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 142),
        Paint()..color = const Color(0xFFBFE6F5));
    // M0 96Q80 78 160 92T300 84V142H0Z
    canvas.drawPath(
        Path()
          ..moveTo(0, 96)
          ..quadraticBezierTo(80, 78, 160, 92)
          ..quadraticBezierTo(240, 106, 300, 84)
          ..lineTo(300, 142)
          ..lineTo(0, 142)
          ..close(),
        Paint()..color = const Color(0xFF7FD08A));
    // M0 118Q90 104 180 114T300 108V142H0Z
    canvas.drawPath(
        Path()
          ..moveTo(0, 118)
          ..quadraticBezierTo(90, 104, 180, 114)
          ..quadraticBezierTo(270, 124, 300, 108)
          ..lineTo(300, 142)
          ..lineTo(0, 142)
          ..close(),
        Paint()..color = const Color(0xFF43A566));
    canvas.drawCircle(
        const Offset(262, 28), 14, Paint()..color = const Color(0xFFFFD84F));
  }

  @override
  bool shouldRepaint(_CollinesPainter old) => false;
}
