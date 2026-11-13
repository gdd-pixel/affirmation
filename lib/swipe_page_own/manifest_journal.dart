import 'dart:async';

import '/backend/user_stats.dart';
import '/custom_code/phil_haptics.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/daily_missions.dart';
import '/components/daily_missions_ui.dart';
import '/components/phil_style.dart';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'manifest_learn.dart';

/// Type d'un écrit du journal (champ `kind` de `users/{uid}/myaffirmation`).
enum JournalKind {
  manifestation('manifestation', 'Manifestation', 'Manifestations',
      'assets/images/deco_arc_en_ciel.png', 'Je manifeste…'),
  affirmation('affirmation', 'Affirmation', 'Affirmations',
      'assets/images/deco_etoile.png', 'Je suis…'),
  gratitude(
      'gratitude',
      'Gratitude',
      'Gratitude',
      'assets/images/deco_coeur.png',
      'Aujourd\'hui, je suis reconnaissant·e pour…');

  const JournalKind(this.value, this.label, this.plural, this.icon, this.hint);

  final String value;
  final String label;
  final String plural;
  final String icon;
  final String hint;

  /// Les anciennes manifestations n'ont pas de type.
  static JournalKind of(MyaffirmationRecord record) => values.firstWhere(
        (k) => k.value == record.kind,
        orElse: () => manifestation,
      );
}

/// Enregistre un écrit dans le journal, met le widget à jour et compte les
/// missions du jour « Écrire 3 manifestations » (tout écrit), « Écrire une
/// gratitude » et « Écrire ton affirmation ».
Future<void> saveJournalEntry(
  BuildContext context, {
  required JournalKind kind,
  required String text,
  String? title,
}) async {
  await MyaffirmationRecord.createDoc(currentUserReference!)
      .set(createMyaffirmationRecordData(
    createdAt: getCurrentTimestamp,
    text: text.trim(),
    kind: kind.value,
    title: (title?.trim().isEmpty ?? true) ? null : title!.trim(),
    favorite: false,
  ));
  unawaited(actions.syncWidgetContent());
  UserStats.increment('content.journal.${kind.value}');
  UserStats.increment('content.journalTotal');
  if (context.mounted) {
    await recordMission(context, DailyMission.manifestations);
  }
  final kindMission = switch (kind) {
    JournalKind.gratitude => DailyMission.gratitude,
    JournalKind.affirmation => DailyMission.selfAffirmation,
    JournalKind.manifestation => null,
  };
  if (kindMission != null && context.mounted) {
    await recordMission(context, kindMission);
  }
}

enum _JournalTab { entries, favorites, review }

/// Partie « Mon journal » : écrits, favoris et bilan.
class ManifestJournalView extends StatefulWidget {
  const ManifestJournalView({super.key, required this.accord});

  final String Function(String) accord;

  @override
  State<ManifestJournalView> createState() => _ManifestJournalViewState();
}

class _ManifestJournalViewState extends State<ManifestJournalView> {
  late final Stream<List<MyaffirmationRecord>> _entries =
      queryMyaffirmationRecord(
    parent: currentUserReference,
    queryBuilder: (q) => q.orderBy('createdAt', descending: true),
    limit: 300,
  );

  _JournalTab _tab = _JournalTab.entries;

  /// Filtre par type (null : tout).
  JournalKind? _filter;

  Future<void> _write() async {
    await showJournalComposer(context, accord: widget.accord);
  }

  Future<void> _delete(MyaffirmationRecord entry) async {
    final confirm = await showPhilConfirmDialog(context,
        title: 'Supprimer cet écrit ?',
        message: 'Il sera définitivement retiré de ton journal.',
        confirmLabel: 'Supprimer',
        destructive: true);
    if (confirm == true) {
      PhilHaptics.mediumImpact();
      await entry.reference.delete();
      unawaited(actions.syncWidgetContent());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return StreamBuilder<List<MyaffirmationRecord>>(
      stream: _entries,
      builder: (context, snapshot) {
        final entries = snapshot.data;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24.0, 4.0, 24.0, 24.0),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final (tab, label) in const [
                        (_JournalTab.entries, 'Mes écrits'),
                        (_JournalTab.favorites, 'Favoris'),
                        (_JournalTab.review, 'Bilan'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: _TextTab(
                            label: label,
                            selected: _tab == tab,
                            onTap: () {
                              setState(() => _tab = tab);
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14.0),
                  if (entries == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 40.0),
                      child: Center(
                        child: CircularProgressIndicator.adaptive(
                          valueColor: AlwaysStoppedAnimation(theme.action),
                        ),
                      ),
                    )
                  else if (_tab == _JournalTab.review)
                    _JournalReview(entries: entries)
                  else
                    ..._buildEntries(entries),
                ],
              ),
            ),
            // Bouton d'écriture toujours visible en bas.
            Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 26.0),
              child: PhilButton(
                label: 'Écrire dans mon journal',
                icon: Icons.add_rounded,
                onTap: _write,
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildEntries(List<MyaffirmationRecord> all) {
    final favorites = _tab == _JournalTab.favorites;
    final shown = all
        .where((e) => !favorites || e.favorite)
        .where((e) => _filter == null || JournalKind.of(e) == _filter)
        .toList();
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            _FilterChip(
              label: 'Tout',
              selected: _filter == null,
              onTap: () => setState(() => _filter = null),
            ),
            for (final kind in JournalKind.values)
              _FilterChip(
                label: kind.plural,
                selected: _filter == kind,
                onTap: () => setState(() => _filter = kind),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16.0),
      if (shown.isEmpty)
        _EmptyJournal(favorites: favorites, onWrite: _write)
      else
        for (final entry in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 16.0, right: 6.0),
            child: _EntryCard(
              entry: entry,
              onFavorite: () {
                PhilHaptics.lightImpact();
                entry.reference.update({'favorite': !entry.favorite});
              },
              onDelete: () => _delete(entry),
            ),
          ),
    ];
  }
}

class _TextTab extends StatelessWidget {
  const _TextTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: selected ? theme.secondary : kPhilInactive,
              fontSize: 15.0,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4.0),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: selected ? 24.0 : 0.0,
            height: 3.0,
            decoration: BoxDecoration(
              color: theme.action,
              borderRadius: BorderRadius.circular(4.0),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: GestureDetector(
        onTap: () {
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 7.0),
          decoration: BoxDecoration(
            color: selected ? theme.action : Colors.white,
            borderRadius: BorderRadius.circular(100.0),
            border: Border.all(
              color: selected ? theme.action : kPhilSoftPink,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              color: selected ? Colors.white : theme.secondary,
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// « Aujourd'hui », « Hier » ou la date.
String _relativeDay(DateTime? date) {
  if (date == null) {
    return '';
  }
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(date.year, date.month, date.day))
      .inDays;
  if (days == 0) {
    return 'Aujourd\'hui';
  }
  if (days == 1) {
    return 'Hier';
  }
  return dateTimeFormat(days < 300 ? 'd MMMM' : 'd MMMM y', date, locale: 'fr');
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.onFavorite,
    required this.onDelete,
  });

  final MyaffirmationRecord entry;
  final VoidCallback onFavorite;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final kind = JournalKind.of(entry);
    return PhilCard(
      shadowOffset: 6.0,
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 8.0, 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(kind.icon, width: 22.0, height: 22.0),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  kind.label,
                  style: GoogleFonts.poppins(
                    color: kPhilSubtitle,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: onFavorite,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  entry.favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: theme.action,
                  size: 22.0,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.title.isNotEmpty) ...[
                  Text(
                    entry.title,
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 16.0,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                ],
                Text(
                  entry.text,
                  style: philBodyStyle(context, fontSize: 14.5),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  _relativeDay(entry.createdAt),
                  style: GoogleFonts.poppins(
                    color: kPhilInactive,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded,
                    color: kPhilInactive, size: 20.0),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyJournal extends StatelessWidget {
  const _EmptyJournal({required this.favorites, required this.onWrite});

  final bool favorites;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: Column(
        children: [
          Image.asset('assets/images/Untitled_design_(64).png',
              width: 110.0, height: 110.0),
          const SizedBox(height: 10.0),
          Text(
            favorites
                ? 'Touche le cœur d\'un écrit pour le retrouver ici.'
                : 'Ton journal est encore vide. Écris ta première pensée !',
            textAlign: TextAlign.center,
            style: philSubtitleStyle(fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

/// Onglet « Bilan » : chiffres tirés des écrits de l'utilisateur.
class _JournalReview extends StatelessWidget {
  const _JournalReview({required this.entries});

  final List<MyaffirmationRecord> entries;

  /// Jours d'écriture d'affilée, jusqu'à aujourd'hui (ou hier).
  int get _writingStreak {
    final days = entries
        .map((e) => e.createdAt)
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet();
    final now = DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    if (!days.contains(day)) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (days.contains(day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day - 6);
    final thisWeek = entries
        .where((e) => e.createdAt != null && !e.createdAt!.isBefore(weekStart))
        .length;
    final counts = {
      for (final kind in JournalKind.values)
        kind: entries.where((e) => JournalKind.of(e) == kind).length,
    };
    final maxCount =
        counts.values.fold<int>(0, (a, b) => a > b ? a : b).clamp(1, 1 << 30);

    Widget stat(String value, String label) => Expanded(
          child: PhilCard(
            shadowOffset: 5.0,
            padding:
                const EdgeInsets.symmetric(horizontal: 8.0, vertical: 14.0),
            child: Column(
              children: [
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    color: theme.action,
                    fontSize: 24.0,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: kPhilSubtitle,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );

    return ListenableBuilder(
      listenable: ManifestLessonProgress.instance,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 5.0),
            child: Row(
              children: [
                stat('${entries.length}', 'écrits\nau total'),
                const SizedBox(width: 12.0),
                stat('$thisWeek', 'écrits\ncette semaine'),
                const SizedBox(width: 12.0),
                stat('$_writingStreak', 'jours\nd\'affilée'),
              ],
            ),
          ),
          const SizedBox(height: 18.0),
          Padding(
            padding: const EdgeInsets.only(right: 6.0),
            child: PhilCard(
              shadowOffset: 6.0,
              padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TES ÉCRITS PAR TYPE',
                      style: philCardLabelStyle(context, fontSize: 12.5)),
                  const SizedBox(height: 12.0),
                  for (final kind in JournalKind.values) ...[
                    Row(
                      children: [
                        Image.asset(kind.icon, width: 22.0, height: 22.0),
                        const SizedBox(width: 8.0),
                        SizedBox(
                          width: 104.0,
                          child: Text(
                            kind.plural,
                            style: philBodyStyle(context,
                                fontSize: 13.0, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10.0),
                            child: Container(
                              height: 10.0,
                              color: kPhilSoftPink,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: counts[kind]! / maxCount,
                                child: Container(color: theme.action),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 32.0,
                          child: Text(
                            '${counts[kind]}',
                            textAlign: TextAlign.right,
                            style: philBodyStyle(context,
                                fontSize: 13.0, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10.0),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18.0),
          Padding(
            padding: const EdgeInsets.only(right: 6.0),
            child: PhilCard(
              shadowOffset: 6.0,
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Image.asset('assets/images/Untitled_design_(58).png',
                      width: 56.0, height: 56.0),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Text(
                      '${ManifestLessonProgress.instance.done.length} / '
                      '${kManifestLessons.length} leçons terminées',
                      style: philBodyStyle(context,
                          fontSize: 14.0, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feuille « Écrire dans mon journal », puis enregistrement de l'écrit.
Future<void> showJournalComposer(
  BuildContext context, {
  required String Function(String) accord,
  JournalKind initialKind = JournalKind.manifestation,
}) async {
  final entry = await showModalBottomSheet<(JournalKind, String, String)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _JournalComposer(accord: accord, initialKind: initialKind),
  );
  // La pop-up de mission s'ouvre sur la page, une fois la feuille fermée.
  if (entry != null && context.mounted) {
    final (kind, title, text) = entry;
    await saveJournalEntry(context, kind: kind, text: text, title: title);
  }
}

class _JournalComposer extends StatefulWidget {
  const _JournalComposer({required this.accord, required this.initialKind});

  final String Function(String) accord;
  final JournalKind initialKind;

  @override
  State<_JournalComposer> createState() => _JournalComposerState();
}

class _JournalComposerState extends State<_JournalComposer> {
  late JournalKind _kind = widget.initialKind;
  final _title = TextEditingController();
  final _text = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _save() {
    if (_text.text.trim().isEmpty) {
      return;
    }
    PhilHaptics.heavyImpact();
    Navigator.pop(context, (_kind, _title.text, _text.text));
  }

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(
          color: kPhilInactive,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: Colors.white,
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

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: MediaQuery.viewInsetsOf(context),
      child: Container(
        decoration: BoxDecoration(
          color: theme.primary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 16.0),
            child: Column(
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
                const SizedBox(height: 16.0),
                Text('Écrire dans mon journal',
                    style: philTitleStyle(context, fontSize: 19.0)),
                const SizedBox(height: 14.0),
                Row(
                  children: [
                    for (final kind in JournalKind.values)
                      _FilterChip(
                        label: kind.label,
                        selected: _kind == kind,
                        onTap: () => setState(() => _kind = kind),
                      ),
                  ],
                ),
                const SizedBox(height: 14.0),
                TextField(
                  controller: _title,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: theme.action,
                  style: philBodyStyle(context,
                      fontSize: 15.0, fontWeight: FontWeight.w700),
                  decoration: _decoration('Titre (facultatif)')
                      .copyWith(counterText: ''),
                ),
                const SizedBox(height: 12.0),
                TextField(
                  controller: _text,
                  autofocus: true,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: theme.action,
                  onChanged: (_) => setState(() {}),
                  style: philBodyStyle(context, fontSize: 15.0),
                  decoration: _decoration(widget.accord(_kind.hint)),
                ),
                const SizedBox(height: 12.0),
                PhilButton(
                  label: 'Enregistrer',
                  enabled: _text.text.trim().isNotEmpty,
                  onTap: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
