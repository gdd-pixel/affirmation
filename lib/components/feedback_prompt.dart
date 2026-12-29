import 'dart:async';
import 'dart:math' as math;

import '/backend/backend.dart';
import '/backend/user_stats.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/phil.dart';
import '/components/phil_style.dart';
import '/components/sad_phil.dart';
import '/components/waving_mascot.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pop-up « Est-ce que tu aimes Phil'O ? ».
///
/// - Oui : un simple merci. Apple et Google interdisent de poser une
///   question avant de demander une note (ce serait trier les avis) : la
///   note du store est demandée à part, sans question, après la première
///   mission accomplie ([maybeRequestStoreReview]).
/// - Non : on demande ce qui ne plaît pas.
///
/// Réponses dans Firestore, `users/{uid}.stats.feedback` (voir
/// user_stats.dart), affichées dans le tableau de bord.
///
/// Apparition (voir [maybeAskFeedback]) : jamais pendant l'onboarding,
/// seulement juste après une mission accomplie, à partir du 3e jour où
/// l'utilisateur accomplit une mission, et :
/// - plus jamais après « Oui » ;
/// - pas avant 90 jours après « Non » ;
/// - pas avant 14 jours si la pop-up a été fermée sans répondre ;
/// - 3 fois au plus en tout.
abstract final class FeedbackPrompt {
  static const _daysKey = 'feedback_mission_days';
  static const _askedKey = 'feedback_asked_count';
  static const _nextKey = 'feedback_next_ask';
  static const _doneKey = 'feedback_done';
  static const _storeReviewKey = 'store_review_requested';

  static const _minMissionDays = 3;
  static const _maxAsks = 3;
  static const _afterLater = Duration(days: 14);
  static const _afterNo = Duration(days: 90);

  /// Première mission accomplie : fenêtre de note officielle de l'App Store
  /// ou du Play Store, une seule fois, sans question avant. Pas pendant
  /// l'onboarding : la personne a d'abord utilisé l'app. `true` si elle a
  /// été demandée maintenant.
  static Future<bool> maybeRequestStoreReview() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_storeReviewKey) ?? false) {
        return false;
      }
      await prefs.setBool(_storeReviewKey, true);
    } catch (_) {
      return false;
    }
    UserStats.increment('feedback.storeReviewRequests');
    await actions.showInAppReview();
    return true;
  }

  /// Une mission vient d'être accomplie : ouvre la pop-up si c'est le bon
  /// moment.
  static Future<void> maybeAsk(BuildContext context) async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    final days = prefs.getStringList(_daysKey) ?? [];
    if (!days.contains(today)) {
      days.add(today);
      await prefs.setStringList(_daysKey,
          days.skip(math.max(0, days.length - _minMissionDays)).toList());
    }
    final next = DateTime.tryParse(prefs.getString(_nextKey) ?? '');
    if (days.length < _minMissionDays ||
        (prefs.getBool(_doneKey) ?? false) ||
        (prefs.getInt(_askedKey) ?? 0) >= _maxAsks ||
        (next != null && now.isBefore(next))) {
      return;
    }
    await prefs.setInt(_askedKey, (prefs.getInt(_askedKey) ?? 0) + 1);
    // En attendant la réponse : pop-up fermée = « plus tard ».
    await prefs.setString(_nextKey, now.add(_afterLater).toIso8601String());
    if (context.mounted) {
      await show(context, source: 'auto');
    }
  }

  /// Ouvre la pop-up ([source] : `auto` après une mission, `profile`
  /// depuis « Donner mon avis »).
  static Future<void> show(BuildContext context,
      {required String source}) async {
    UserStats.increment('feedback.asks');
    unawaited(UserStats.set({
      'feedback.lastAskedAt': FieldValue.serverTimestamp(),
      'feedback.lastSource': source,
    }));
    // Pop-up du capybara (`avis()` du prototype) ; l'ancienne feuille est
    // gardée plus bas, plus affichée.
    final answer = _capy
        ? await showCapyBoite<String>(context,
            builder: (_) => const _AvisCapy())
        : await showModalBottomSheet<String>(
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (_) => const _FeedbackSheet(),
          );
    if (answer == null) {
      UserStats.increment('feedback.later');
    }
  }

  static const _capy = true;

  static Future<void> _answered(String answer) async {
    UserStats.increment('feedback.$answer');
    unawaited(UserStats.set({
      'feedback.answer': answer,
      'feedback.answeredAt': FieldValue.serverTimestamp(),
    }));
    try {
      final prefs = await SharedPreferences.getInstance();
      if (answer == 'yes') {
        await prefs.setBool(_doneKey, true);
      } else {
        await prefs.setString(
            _nextKey, DateTime.now().add(_afterNo).toIso8601String());
      }
    } catch (_) {}
  }

  static Future<void> _sendComment(String text) => UserStats.set({
        'feedback.comments': FieldValue.arrayUnion([
          {'text': text, 'at': Timestamp.now()},
        ]),
      });
}

enum _Stage { ask, thanks, form, sent }

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet();

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  var _stage = _Stage.ask;
  String? _answer;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _yes() {
    PhilHaptics.celebrate();
    _answer = 'yes';
    unawaited(FeedbackPrompt._answered('yes'));
    setState(() => _stage = _Stage.thanks);
  }

  void _no() {
    _answer = 'no';
    unawaited(FeedbackPrompt._answered('no'));
    setState(() => _stage = _Stage.form);
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) {
      return;
    }
    unawaited(FeedbackPrompt._sendComment(text));
    FocusScope.of(context).unfocus();
    setState(() => _stage = _Stage.sent);
  }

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
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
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
                  ...switch (_stage) {
                    _Stage.ask => _ask(),
                    _Stage.thanks => _thanks(
                        'Merci, ça nous fait super plaisir !',
                        'Continue comme ça, on est fiers de toi.'),
                    _Stage.form => _form(),
                    _Stage.sent => _thanks('Merci pour ton retour !',
                        'On lit chaque message pour améliorer Phil\'O.'),
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _ask() => [
        const Center(child: WavingMascot(width: 170.0)),
        const SizedBox(height: 8.0),
        Text(
          'Est-ce que tu aimes Phil\'O ?',
          textAlign: TextAlign.center,
          style: philTitleStyle(context, fontSize: 21.0),
        ),
        const SizedBox(height: 22.0),
        PhilButton(label: 'Oui, j\'adore', onTap: _yes),
        const SizedBox(height: 10.0),
        _secondaryButton('Pas vraiment', _no),
      ];

  List<Widget> _form() => [
        const Center(child: SadPhil(width: 150.0)),
        const SizedBox(height: 12.0),
        Text(
          'Qu\'est-ce qui ne te plaît pas ?',
          textAlign: TextAlign.center,
          style: philTitleStyle(context, fontSize: 19.0),
        ),
        const SizedBox(height: 6.0),
        Text(
          'Dis-nous tout, même les petits détails : on lit chaque message.',
          textAlign: TextAlign.center,
          style: philSubtitleStyle(),
        ),
        const SizedBox(height: 14.0),
        TextField(
          controller: _text,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          cursorColor: FlutterFlowTheme.of(context).action,
          onChanged: (_) => setState(() {}),
          style: philBodyStyle(context, fontSize: 15.0),
          decoration: InputDecoration(
            hintText: 'Ce qui t\'a déçu, ce qui manque…',
            hintStyle: GoogleFonts.poppins(
              color: kPhilInactive,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
            ),
            counterText: '',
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
          ),
        ),
        const SizedBox(height: 12.0),
        PhilButton(
          label: 'Envoyer',
          enabled: _text.text.trim().isNotEmpty,
          onTap: _send,
        ),
        const SizedBox(height: 4.0),
        _secondaryButton('Plus tard', () => Navigator.pop(context, _answer)),
      ];

  List<Widget> _thanks(String title, String message) => [
        Center(
          child: Image.asset('assets/images/Untitled_design_(63).png',
              width: 170.0, height: 170.0),
        ),
        const SizedBox(height: 8.0),
        Text(title,
            textAlign: TextAlign.center,
            style: philTitleStyle(context, fontSize: 20.0)),
        const SizedBox(height: 6.0),
        Text(message, textAlign: TextAlign.center, style: philSubtitleStyle()),
        const SizedBox(height: 22.0),
        PhilButton(
            label: 'Fermer', onTap: () => Navigator.pop(context, _answer)),
      ];

  Widget _secondaryButton(String label, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: kPhilSubtitle,
            fontSize: 15.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

/// « Est-ce que tu aimes Phil'O ? » avec le capybara : mêmes réponses,
/// mêmes enregistrements que [_FeedbackSheet].
class _AvisCapy extends StatefulWidget {
  const _AvisCapy();

  @override
  State<_AvisCapy> createState() => _AvisCapyState();
}

class _AvisCapyState extends State<_AvisCapy> {
  var _stage = _Stage.ask;
  String? _answer;
  final _text = TextEditingController();
  final _phil = PhilController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _merci() {
    PhilSons.joue('mission', 0.4);
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _phil.geste('joie');
    });
  }

  void _yes() {
    _answer = 'yes';
    unawaited(FeedbackPrompt._answered('yes'));
    setState(() => _stage = _Stage.thanks);
    _merci();
  }

  void _no() {
    _answer = 'no';
    unawaited(FeedbackPrompt._answered('no'));
    setState(() => _stage = _Stage.form);
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    unawaited(FeedbackPrompt._sendComment(text));
    FocusScope.of(context).unfocus();
    setState(() => _stage = _Stage.sent);
    _merci();
  }

  Widget _philBloc(PhilHumeur humeur, double remonte) => Transform.translate(
        offset: Offset(0.0, -remonte),
        child: SizedBox(
          height: 136.0,
          child: OverflowBox(
            maxHeight: 149.0,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 122.0,
              height: 149.0,
              child: Phil(
                  key: ValueKey(humeur), controller: _phil, humeur: humeur),
            ),
          ),
        ),
      );

  List<Widget> _thanks(String titre, String texte) => [
        _philBloc(PhilHumeur.joyeux, 14.0),
        const SizedBox(height: 20.0),
        Text(titre, textAlign: TextAlign.center, style: capyH2),
        Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 20.0),
          child: Text(texte,
              textAlign: TextAlign.center,
              style: capyP.copyWith(color: kCapyGris)),
        ),
        CapyBouton('Fermer', onTap: () => Navigator.of(context).pop(_answer)),
      ];

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: switch (_stage) {
          _Stage.ask => [
              _philBloc(PhilHumeur.content, 22.0),
              const SizedBox(height: 20.0),
              Text('Est-ce que tu aimes Phil’O\u00a0?',
                  textAlign: TextAlign.center, style: capyH2),
              const SizedBox(height: 20.0),
              Row(
                children: [
                  Expanded(
                    child: CapyBouton('Pas vraiment',
                        style: CapyBoutonStyle.blanc, onTap: _no),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(child: CapyBouton('Oui, j’adore', onTap: _yes)),
                ],
              ),
              const SizedBox(height: 12.0),
              Center(
                child: CapyLien('Plus tard',
                    onTap: () => Navigator.of(context).pop()),
              ),
            ],
          // Pas de demande de note ici : Apple et Google interdisent de
          // poser une question avant (voir [FeedbackPrompt]).
          _Stage.thanks => _thanks('Merci, ça nous fait super plaisir\u00a0!',
              'Continue comme ça, on est fiers de toi.'),
          _Stage.sent => _thanks('Merci pour ton retour\u00a0!',
              'On lit chaque message pour améliorer Phil’O.'),
          _Stage.form => [
              Text('Qu’est-ce qui ne te plaît pas\u00a0?',
                  textAlign: TextAlign.center, style: capyH2),
              Padding(
                padding: const EdgeInsets.only(top: 8.0, bottom: 14.0),
                child: Text(
                    'Dis-nous tout, même les petits détails. On lit chaque '
                    'message.',
                    textAlign: TextAlign.center,
                    style: capyP.copyWith(color: kCapyGris)),
              ),
              TextField(
                controller: _text,
                autofocus: true,
                minLines: 4,
                maxLines: 6,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: kCapyInk,
                onChanged: (_) => setState(() {}),
                style: capyTexte(15.5, FontWeight.w500, kCapyInk, 21.0 / 15.5),
                decoration: InputDecoration(
                  hintText: 'Ce qui t’a déçu, ce qui manque…',
                  hintStyle: capyTexte(15.5, FontWeight.w500,
                      const Color(0xFFA79E93), 21.0 / 15.5),
                  counterText: '',
                  filled: true,
                  fillColor: const Color(0xFFF5F1E9),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15.0, vertical: 13.0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18.0),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16.0),
              // Éteint : gris clair (le bouton éteint du kit est fait pour
              // un fond de couleur).
              _text.text.trim().isEmpty
                  ? Container(
                      height: 60.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9E4DA),
                        borderRadius: BorderRadius.circular(30.0),
                      ),
                      child: Text('Envoyer',
                          style: capyTexte(17.5, FontWeight.w700,
                              kCapyInk.withValues(alpha: 0.5))),
                    )
                  : CapyBouton('Envoyer', onTap: _send),
              const SizedBox(height: 10.0),
              Center(
                child: CapyLien('Fermer',
                    onTap: () => Navigator.of(context).pop(_answer)),
              ),
            ],
        },
      ),
    );
  }
}
