import '/backend/daily_missions.dart';
import '/backend/grammatical_gender.dart';
import '/components/daily_missions_ui.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'manifest_journal.dart';
import 'manifest_learn.dart';
import 'manifest_practice.dart';

/// Parties de la page « Je manifeste ».
enum ManifestSection {
  learn('Apprendre', Icons.menu_book_rounded),
  practice('Pratiquer', Icons.edit_rounded),
  journal('Mon journal', Icons.auto_stories_rounded);

  const ManifestSection(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Page « Je manifeste » :
/// - Apprendre : comprendre les affirmations et la manifestation (leçons) ;
/// - Pratiquer : transformer ses pensées en intention (atelier) ;
/// - Mon journal : enregistrer ses écrits, les relire, suivre ses progrès.
class SwipePageOwnWidget extends StatefulWidget {
  const SwipePageOwnWidget({
    super.key,
    this.embedded = false,
    this.initialSection = ManifestSection.learn,
  });

  /// Partie affichée à l'ouverture (mission du jour touchée sur l'accueil).
  final ManifestSection initialSection;

  /// Affichée comme onglet de la page principale (barre de navigation en
  /// dessous) : pas de bouton retour, marges réduites.
  final bool embedded;

  static String routeName = 'swipePageOwn';
  static String routePath = '/swipePageOwn';

  @override
  State<SwipePageOwnWidget> createState() => _SwipePageOwnWidgetState();
}

class _SwipePageOwnWidgetState extends State<SwipePageOwnWidget> {
  late ManifestSection _section = widget.initialSection;

  @override
  void initState() {
    super.initState();
    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'swipePageOwn'});
  }

  void _show(ManifestSection section) {
    if (_section == section) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _section = section);
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final content = Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
              24.0, widget.embedded ? 12.0 : 8.0, 24.0, 0.0),
          child: PhilPageHeader(
            title: 'Je manifeste',
            onBack: widget.embedded ? null : () => context.safePop(),
          ),
        ),
        const SizedBox(height: 14.0),
        Padding(
          padding: const EdgeInsets.fromLTRB(24.0, 0.0, 30.0, 0.0),
          child: _SectionSwitch(selected: _section, onSelect: _show),
        ),
        // Mission du jour liée à « Je manifeste » (écrire, pratiquer, lire).
        const TodayMissionBanner(
          missions: [
            DailyMission.manifestations,
            DailyMission.practice,
            DailyMission.lesson,
            DailyMission.gratitude,
            DailyMission.selfAffirmation,
          ],
          padding: EdgeInsets.only(top: 14.0),
        ),
        const SizedBox(height: 12.0),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(_section),
              child: switch (_section) {
                ManifestSection.learn =>
                  const ManifestLearnView(accord: accord),
                ManifestSection.practice => ManifestPracticeView(
                    accord: accord,
                    onSaved: () => _show(ManifestSection.journal),
                  ),
                ManifestSection.journal =>
                  const ManifestJournalView(accord: accord),
              },
            ),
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

/// Sélecteur des trois parties, en pilule blanche à ombre rose.
class _SectionSwitch extends StatelessWidget {
  const _SectionSwitch({required this.selected, required this.onSelect});

  final ManifestSection selected;
  final ValueChanged<ManifestSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(4.0),
      decoration: philCardDecoration(radius: 100.0, shadowOffset: 5.0),
      child: Row(
        children: [
          for (final section in ManifestSection.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(section),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 9.0),
                  decoration: BoxDecoration(
                    color:
                        section == selected ? theme.action : Colors.transparent,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        section.icon,
                        size: 16.0,
                        color:
                            section == selected ? Colors.white : kPhilInactive,
                      ),
                      const SizedBox(width: 5.0),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            section.label,
                            style: GoogleFonts.poppins(
                              color: section == selected
                                  ? Colors.white
                                  : theme.secondary,
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
