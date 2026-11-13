import '/backend/user_stats.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/phil_haptics.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import 'manifest_journal.dart';

/// Ressentis proposés par l'atelier (écriture inclusive, accordée au genre).
const _feelings = [
  'Serein·e et confiant·e',
  'Heureux·se et épanoui·e',
  'Libre et indépendant·e',
  'Motivé·e et déterminé·e',
];

/// Partie « Pratiquer » : l'atelier transforme un désir, un ressenti et une
/// petite action en une intention personnalisée.
class ManifestPracticeView extends StatefulWidget {
  const ManifestPracticeView({
    super.key,
    required this.accord,
    required this.onSaved,
  });

  final String Function(String) accord;

  /// Intention enregistrée dans le journal.
  final VoidCallback onSaved;

  @override
  State<ManifestPracticeView> createState() => _ManifestPracticeViewState();
}

class _ManifestPracticeViewState extends State<ManifestPracticeView> {
  final _goal = TextEditingController();
  final _action = TextEditingController();
  int? _feeling;

  bool get _ready => _goal.text.trim().isNotEmpty && _feeling != null;

  @override
  void dispose() {
    _goal.dispose();
    _action.dispose();
    super.dispose();
  }

  /// Crée l'intention et l'affiche dans une pop-up ; l'enregistre dans le
  /// journal si l'utilisateur le demande.
  Future<void> _create() async {
    if (!_ready) {
      return;
    }
    PhilHaptics.heavyImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    final goal = _goal.text.trim().replaceAll(RegExp(r'[.!]+$'), '');
    final feeling = widget.accord(_feelings[_feeling!]).toLowerCase();
    final intention = 'Je choisis d\'avancer vers mon objectif : $goal. '
        'Chaque jour, je me sens $feeling et je m\'autorise à progresser '
        'à mon rythme.';
    final action = _action.text.trim();
    final commitment = action.isEmpty ? null : action;

    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _IntentionSheet(intention: intention, commitment: commitment),
    );
    if (save != true || !mounted) {
      return;
    }
    await saveJournalEntry(
      context,
      kind: JournalKind.manifestation,
      text: commitment == null
          ? intention
          : '$intention\nMon engagement : $commitment',
      title: _goal.text.trim(),
    );
    if (!mounted) {
      return;
    }
    UserStats.increment('content.intentions');
    await recordMission(context, DailyMission.practice);
    if (!mounted) {
      return;
    }
    setState(() {
      _goal.clear();
      _action.clear();
      _feeling = null;
    });
    widget.onSaved();
  }

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(
          color: kPhilInactive,
          fontSize: 14.0,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: Colors.white,
        counterText: '',
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18.0),
          borderSide: const BorderSide(color: kPhilSoftPink, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18.0),
          borderSide: BorderSide(
              color: FlutterFlowTheme.of(context).action, width: 1.5),
        ),
      );

  Widget _question(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10.0),
        child: Text(
          text,
          style: GoogleFonts.poppins(
            color: FlutterFlowTheme.of(context).secondary,
            fontSize: 15.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24.0, 4.0, 24.0, 24.0),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text('Mon atelier de manifestation',
                    style: philTitleStyle(context, fontSize: 19.0)),
                const SizedBox(height: 4.0),
                Text(
                  'Transforme tes pensées en une intention claire.',
                  style: philSubtitleStyle(fontSize: 13.0).copyWith(
                      color: kPhilInactive, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20.0),
                _question('Quel est ton désir ou ton objectif ?'),
                TextField(
                  controller: _goal,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: theme.action,
                  onChanged: (_) => setState(() {}),
                  style: philBodyStyle(context, fontSize: 15.0),
                  decoration:
                      _decoration('Ex. : trouver un travail qui me plaît'),
                ),
                const SizedBox(height: 20.0),
                _question('Comment souhaites-tu te sentir ?'),
                for (final (i, feeling) in _feelings.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: GestureDetector(
                      onTap: () {
                        PhilHaptics.selectionClick();
                        setState(() => _feeling = i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 11.0),
                        decoration: BoxDecoration(
                          color: _feeling == i ? theme.action : Colors.white,
                          borderRadius: BorderRadius.circular(18.0),
                          border: Border.all(
                            color: _feeling == i ? theme.action : kPhilSoftPink,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _feeling == i
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color:
                                  _feeling == i ? Colors.white : kPhilInactive,
                              size: 20.0,
                            ),
                            const SizedBox(width: 10.0),
                            Text(
                              widget.accord(feeling),
                              style: GoogleFonts.poppins(
                                color: _feeling == i
                                    ? Colors.white
                                    : theme.secondary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 10.0),
                _question('Quelle petite action peux-tu entreprendre ?'),
                TextField(
                  controller: _action,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: theme.action,
                  style: philBodyStyle(context, fontSize: 15.0),
                  decoration: _decoration(
                      'Ex. : envoyer une candidature cette semaine'),
                ),
              ],
            ),
          ),
          // Toujours visible, sans faire défiler.
          Padding(
            padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 26.0),
            child: PhilButton(
              label: 'Créer ma manifestation',
              icon: Icons.auto_awesome_rounded,
              enabled: _ready,
              onTap: _create,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pop-up du résultat : l'intention personnalisée, puis « Enregistrer dans
/// mon journal » (renvoie true) et « Copier ma manifestation ».
class _IntentionSheet extends StatefulWidget {
  const _IntentionSheet({required this.intention, this.commitment});

  final String intention;
  final String? commitment;

  @override
  State<_IntentionSheet> createState() => _IntentionSheetState();
}

class _IntentionSheetState extends State<_IntentionSheet> {
  bool _copied = false;

  String get _fullText => widget.commitment == null
      ? widget.intention
      : '${widget.intention}\nMon engagement : ${widget.commitment}';

  Future<void> _copy() async {
    PhilHaptics.lightImpact();
    await Clipboard.setData(ClipboardData(text: _fullText));
    if (mounted) {
      setState(() => _copied = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 46.0,
                  height: 5.0,
                  decoration: BoxDecoration(
                    color: kPhilSoftPink,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                ),
              ),
              const SizedBox(height: 18.0),
              Center(
                child: Image.asset('assets/images/deco_arc_en_ciel.png',
                        width: 56.0, height: 56.0)
                    .animate()
                    .scaleXY(
                        begin: 0.5,
                        end: 1.0,
                        duration: 500.ms,
                        curve: Curves.easeOutBack),
              ),
              const SizedBox(height: 8.0),
              Text(
                'MON INTENTION PERSONNALISÉE',
                textAlign: TextAlign.center,
                style: philCardLabelStyle(context, fontSize: 12.0)
                    .copyWith(color: theme.action),
              ),
              const SizedBox(height: 14.0),
              Container(
                padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 18.0),
                decoration: philCardDecoration(shadowOffset: 0.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '« ${widget.intention} »',
                      style: GoogleFonts.poppins(
                        color: theme.secondary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                    if (widget.commitment != null) ...[
                      const SizedBox(height: 10.0),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Mon engagement : ',
                              style: GoogleFonts.poppins(
                                  color: theme.action,
                                  fontWeight: FontWeight.w700),
                            ),
                            TextSpan(text: widget.commitment),
                          ],
                        ),
                        style: philBodyStyle(context, fontSize: 14.0),
                      ),
                    ],
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: 350.ms)
                  .slideY(begin: 0.08, end: 0.0),
              const SizedBox(height: 20.0),
              PhilButton(
                label: 'Enregistrer dans mon journal',
                icon: Icons.bookmark_add_rounded,
                onTap: () {
                  PhilHaptics.heavyImpact();
                  Navigator.pop(context, true);
                },
              ),
              const SizedBox(height: 8.0),
              Center(
                child: TextButton.icon(
                  onPressed: _copy,
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    color: theme.action,
                    size: 18.0,
                  ),
                  label: Text(
                    _copied
                        ? 'Manifestation copiée'
                        : 'Copier ma manifestation',
                    style: GoogleFonts.poppins(
                      color: theme.action,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
