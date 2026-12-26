import 'dart:async';

import '/backend/daily_missions.dart';
import '/backend/user_stats.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_model.dart';
import 'carnet_page.dart';
import 'carnet_store.dart';
import 'carnet_theme.dart';
import 'carnet_view.dart';

/// Ce que montre le carnet ouvert.
enum BookMode { sommaire, edit, read }

/// Le carnet ouvert : sommaire, page en cours d'écriture, lecture.
/// Le cadre du livre (toile, marge, page, signet) reste en place ; seul le
/// contenu de la page change.
class CarnetBook extends StatefulWidget {
  const CarnetBook({
    super.key,
    required this.look,
    required this.onClose,
    required this.onNavHidden,
    required this.onCustomize,
    this.initialKind,
    this.openLessons = false,
  });

  final CarnetLook look;
  final VoidCallback onClose;
  final ValueChanged<bool> onNavHidden;
  final VoidCallback onCustomize;
  final CarnetKind? initialKind;
  final bool openLessons;

  @override
  State<CarnetBook> createState() => CarnetBookState();
}

class CarnetBookState extends State<CarnetBook> {
  BookMode _mode = BookMode.sommaire;
  StreamSubscription<List<CarnetPage>>? _sub;
  List<CarnetPage> _pages = CarnetPages.latest ?? const [];

  /// Page en cours d'écriture.
  CarnetPage? _page;
  final _text = TextEditingController();
  final _feeling = TextEditingController();
  final _step = TextEditingController();
  final _textFocus = FocusNode();
  final _feelingFocus = FocusNode();
  final _stepFocus = FocusNode();
  Timer? _draftTimer;
  bool _saving = false;

  /// Page lue (identifiant).
  String? _readId;

  @override
  void initState() {
    super.initState();
    _sub = CarnetPages.stream.listen((pages) {
      if (mounted) setState(() => _pages = pages);
    });
    for (final c in [_text, _feeling, _step]) {
      c.addListener(_onEdit);
    }
    for (final f in [_textFocus, _feelingFocus, _stepFocus]) {
      f.addListener(() => setState(() {}));
    }
    final debug = CarnetView.debugStart;
    if (debug.startsWith('edit:')) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => _startPage(CarnetKind.of(debug.substring(5))));
    } else if (debug.startsWith('read:')) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        final i = int.tryParse(debug.substring(5)) ?? 0;
        if (i < _pages.length) {
          _readId = _pages[i].id;
          _setMode(BookMode.read);
        }
      });
    } else if (debug == 'sommaire') {
      // Rien : le sommaire.
    } else if (widget.initialKind != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _startPage(widget.initialKind!));
    } else {
      unawaited(CarnetStore.instance.loadDraft().then((draft) {
        if (draft != null && mounted && _mode == BookMode.sommaire) {
          _edit(draft);
        }
      }));
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _draftTimer?.cancel();
    if (_mode == BookMode.edit) _flushDraft();
    for (final c in [_text, _feeling, _step]) {
      c.dispose();
    }
    for (final f in [_textFocus, _feelingFocus, _stepFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  // -------------------------------------------------------------------
  // Écriture

  void _setMode(BookMode mode) {
    setState(() => _mode = mode);
    widget.onNavHidden(mode != BookMode.sommaire);
  }

  void _startPage(CarnetKind kind) {
    PhilHaptics.selectionClick();
    _edit(CarnetPage(
      kind: kind,
      createdAt: DateTime.now(),
      paper: widget.look.catalog.defaultPaper,
    ));
  }

  void _edit(CarnetPage page) {
    _page = page;
    _text.text = page.text;
    _feeling.text = page.feeling;
    _step.text = page.step;
    // Le clavier s'ouvre en touchant la page (capture 03 : pas encore).
    _setMode(BookMode.edit);
  }

  CarnetPage get _current => _page!.copyWith(
        text: _text.text,
        feeling: _feeling.text,
        step: _step.text,
      );

  void _onEdit() {
    if (_mode != BookMode.edit || _page == null) return;
    setState(() {});
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 400), _flushDraft);
  }

  /// Brouillon gardé tout seul : rien ne se perd si l'app se ferme.
  void _flushDraft() {
    if (_page == null) return;
    final page = _current;
    unawaited(CarnetStore.instance.saveDraft(page.isEmpty ? null : page));
  }

  void updatePage(CarnetPage page) {
    setState(() => _page = page);
    _onEdit();
  }

  Future<void> _save() async {
    if (_saving || _page == null) return;
    final page = _current;
    FocusManager.instance.primaryFocus?.unfocus();
    if (page.isEmpty) {
      await CarnetStore.instance.saveDraft(null);
      _page = null;
      _setMode(BookMode.sommaire);
      return;
    }
    _saving = true;
    PhilHaptics.heavyImpact();
    final created = page.id == null || page.id!.isEmpty;
    var saved = await CarnetStore.instance.save(page);
    await CarnetStore.instance.saveDraft(null);
    _draftTimer?.cancel();
    if (CarnetPage.showInWidget(saved.toData())) {
      unawaited(actions.syncWidgetContent());
    }
    if (!mounted) return;
    _page = null;
    _readId = saved.id;
    _setMode(BookMode.read);
    _saving = false;
    // Missions : chaque page compte une seule fois, à sa création.
    if (created) {
      if (saved.kind != CarnetKind.ressenti) {
        // Les ressentis sont intimes : aucune statistique.
        UserStats.increment('content.journal.${saved.kind.value}');
        UserStats.increment('content.journalTotal');
      }
      await recordMission(context, DailyMission.manifestations);
      final kindMission = switch (saved.kind) {
        CarnetKind.gratitude => DailyMission.gratitude,
        CarnetKind.affirmation => DailyMission.selfAffirmation,
        _ => null,
      };
      if (kindMission != null && mounted) {
        await recordMission(context, kindMission);
      }
    }
    if (saved.practiceComplete && !saved.practiceCounted && mounted) {
      saved = saved.copyWith(practiceCounted: true);
      unawaited(CarnetStore.instance.save(saved));
      UserStats.increment('content.intentions');
      await recordMission(context, DailyMission.practice);
    }
    // « Ma couverture » proposée une seule fois, après la première page.
    final prefs = CarnetPrefs.instance;
    if (created && !prefs.choice.coverOffered && mounted) {
      await prefs.choose(prefs.choice.copyWith(coverOffered: true));
      if (mounted) widget.onCustomize();
    }
  }

  Future<void> _back() async {
    if (_mode == BookMode.edit) {
      final page = _current;
      if (!page.isEmpty && _changed(page)) {
        final keep = await _confirm(
          title: 'Garder cette page ?',
          message: 'Sinon, ce que tu viens d’écrire sera effacé.',
          yes: 'Garder',
          no: 'Effacer',
        );
        if (keep == null) return;
        if (keep) {
          await _save();
          return;
        }
      }
      await CarnetStore.instance.saveDraft(null);
      _draftTimer?.cancel();
      final wasSaved = page.id != null && page.id!.isNotEmpty;
      _page = null;
      if (wasSaved) {
        _readId = page.id;
        _setMode(BookMode.read);
      } else {
        _setMode(BookMode.sommaire);
      }
      return;
    }
    if (_mode == BookMode.read) {
      _setMode(BookMode.sommaire);
      return;
    }
    widget.onClose();
  }

  bool _changed(CarnetPage page) {
    final before = _pages.where((p) => p.id == page.id).firstOrNull;
    if (before == null) return true;
    return before.text != page.text ||
        before.feeling != page.feeling ||
        before.step != page.step ||
        before.paper != page.paper ||
        before.elements.length != page.elements.length ||
        before.toData().toString() != page.toData().toString();
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String yes,
    required String no,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false), child: Text(no)),
          TextButton(
              onPressed: () => Navigator.pop(context, true), child: Text(yes)),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------
  // Lecture

  CarnetPage? get _read => _pages.where((p) => p.id == _readId).firstOrNull;

  /// Numéro de la page dans le carnet (1 = la plus ancienne).
  int _number(CarnetPage? page) {
    if (page == null || page.id == null) return _pages.length + 1;
    final i = _pages.indexWhere((p) => p.id == page.id);
    return i < 0 ? _pages.length + 1 : _pages.length - i;
  }

  Future<void> _toggleBookmark() async {
    final page = _read;
    if (page == null) return;
    PhilHaptics.lightImpact();
    await CarnetStore.instance.save(page.copyWith(favorite: !page.favorite));
  }

  Future<void> _delete() async {
    final page = _read;
    if (page == null) return;
    final ok = await _confirm(
      title: 'Supprimer cette page ?',
      message: 'Elle sera définitivement retirée de ton carnet.',
      yes: 'Supprimer',
      no: 'Annuler',
    );
    if (ok != true) return;
    PhilHaptics.mediumImpact();
    await CarnetStore.instance.delete(page);
    unawaited(actions.syncWidgetContent());
    if (mounted) _setMode(BookMode.sommaire);
  }

  // -------------------------------------------------------------------
  // Interface

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final catalog = look.catalog;
    final f = CarnetFrame.of(context, chrome: 88.0);
    final keyboard = carnetKeyboard(context);
    final editing = _mode == BookMode.edit;
    // Clavier ouvert : la page remonte pour que la ligne écrite reste
    // visible.
    final shift = editing ? _keyboardShift(f, keyboard) : 0.0;
    final page = switch (_mode) {
      BookMode.edit => _page == null ? null : _current,
      BookMode.read => _read,
      BookMode.sommaire => null,
    };
    return Stack(
      children: [
        Positioned.fill(child: CarnetBackdrop(look: look)),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          left: 0.0,
          top: f.top - shift,
          width: 390.0,
          height: 844.0,
          child: Transform.scale(
            scale: f.k,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390.0,
              height: 844.0,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _BookFrame(look: look, ribbon: _mode != BookMode.sommaire),
                  Positioned(
                    left: 22.0,
                    top: 84.0,
                    width: kPageWidth,
                    height: kPageHeight,
                    child: switch (_mode) {
                      BookMode.sommaire => _Sommaire(
                          look: look,
                          onPick: _startPage,
                          onLessons: () {},
                        ),
                      BookMode.edit => page == null
                          ? const SizedBox.shrink()
                          : PageEditor(
                              page: page,
                              look: look,
                              number: _number(page),
                              text: _text,
                              feeling: _feeling,
                              step: _step,
                              textFocus: _textFocus,
                              feelingFocus: _feelingFocus,
                              stepFocus: _stepFocus,
                            ),
                      BookMode.read => page == null
                          ? const SizedBox.shrink()
                          : CarnetPageCanvas(
                              page: page,
                              look: look,
                              number: _number(page),
                            ),
                    },
                  ),
                  // Ruban du signet, au-dessus de la page.
                  if (_mode != BookMode.sommaire)
                    Positioned(
                      left: 341.0,
                      top: 77.0,
                      width: 8.0,
                      height: 676.5,
                      child: IgnorePointer(
                        child: ColoredBox(color: look.carnet.signetEtCire),
                      ),
                    ),
                  Positioned(
                    left: 14.0,
                    top: 20.0,
                    child: CarnetRoundButton(
                      icon: CarnetIcon.back,
                      label: _mode == BookMode.sommaire
                          ? 'Refermer le carnet'
                          : 'Retour',
                      paper: catalog.page,
                      onTap: _back,
                    ),
                  ),
                  Positioned(
                    right: 14.0,
                    top: 20.0,
                    child: switch (_mode) {
                      BookMode.sommaire => CarnetRoundButton(
                          icon: CarnetIcon.grid,
                          label: 'Mes pages',
                          paper: catalog.page,
                          onTap: () {},
                        ),
                      BookMode.edit => CarnetRoundButton(
                          icon: CarnetIcon.check,
                          label: 'Garder la page',
                          paper: catalog.page,
                          onTap: _save,
                        ),
                      BookMode.read => const SizedBox.shrink(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_mode != BookMode.sommaire && keyboard == 0)
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            child: _mode == BookMode.edit
                ? CarnetToolBar(
                    look: look,
                    tools: [
                      CarnetTool(
                        image: 'outil_ecrire',
                        label: 'Écrire',
                        active: _textFocus.hasFocus ||
                            _feelingFocus.hasFocus ||
                            _stepFocus.hasFocus,
                        onTap: () => _textFocus.requestFocus(),
                      ),
                      CarnetTool(
                          image: 'outil_stickers',
                          label: 'Stickers',
                          onTap: () {}),
                      CarnetTool(
                          image: 'outil_photo', label: 'Photo', onTap: () {}),
                      CarnetTool(
                          image: 'outil_ruban', label: 'Ruban', onTap: () {}),
                      CarnetTool(
                          image: 'outil_papier', label: 'Papier', onTap: () {}),
                    ],
                  )
                : CarnetToolBar(
                    look: look,
                    tools: [
                      CarnetTool(
                        image: 'outil_ecrire',
                        label: 'Modifier',
                        onTap: () {
                          final p = _read;
                          if (p != null) _edit(p);
                        },
                      ),
                      CarnetTool(
                        icon: _BookmarkIcon(
                            color: look.carnet.signetEtCire,
                            filled: _read?.favorite ?? false),
                        label: 'Marque-page',
                        onTap: _toggleBookmark,
                      ),
                      CarnetTool(
                        image: 'outil_supprimer',
                        label: 'Supprimer',
                        onTap: _delete,
                      ),
                    ],
                  ),
          ),
      ],
    );
  }

  /// Décalage vers le haut pour garder la ligne en cours au-dessus du
  /// clavier.
  double _keyboardShift(CarnetFrame f, double keyboard) {
    if (keyboard == 0 || _page == null) return 0.0;
    double baseline;
    if (_feelingFocus.hasFocus) {
      baseline = CarnetMetrics.feelingBaseline + CarnetMetrics.answerGap;
    } else if (_stepFocus.hasFocus) {
      baseline = CarnetMetrics.stepBaseline + CarnetMetrics.answerGap * 2;
    } else {
      baseline = caretBaseline(_current, _text.selection.baseOffset);
    }
    final caretScreen = f.top + (84.0 + baseline + 14.0) * f.k;
    final limit = f.size.height - keyboard - 12.0;
    return (caretScreen - limit).clamp(0.0, double.infinity);
  }
}

/// Toile, marge gauche, tranche et page du carnet ouvert (captures 02 à
/// 06) : toile de 77 à 732, page de (22, 84) à (362, 724).
class _BookFrame extends StatelessWidget {
  const _BookFrame({required this.look, required this.ribbon});

  final CarnetLook look;
  final bool ribbon;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Toile (couverture ouverte, dos à gauche hors de l'écran).
        Positioned(
          left: -20.0,
          top: 77.0,
          width: 390.0,
          height: 655.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: look.carnet.toile,
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(9.0)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x2A000000),
                    blurRadius: 12.0,
                    offset: Offset(0, 5)),
              ],
            ),
          ),
        ),
        // Tranche des pages, à droite et en bas.
        Positioned(
          left: 0.0,
          top: 84.0,
          width: 366.0,
          height: 642.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.tranche2,
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(5.0)),
            ),
          ),
        ),
        Positioned(
          left: 0.0,
          top: 84.0,
          width: 364.0,
          height: 641.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.tranche1,
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(5.0)),
            ),
          ),
        ),
        // Marge gauche, puis la page.
        Positioned(
          left: 0.0,
          top: 84.0,
          width: 362.0,
          height: 640.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(5.0)),
              gradient: LinearGradient(
                colors: [c.margeGauche, c.margeGauche, c.page, c.page],
                stops: const [0.0, 22.0 / 362.0, 34.0 / 362.0, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sommaire (capture 02) : « Que veux-tu écrire aujourd'hui ? », cinq
/// lignes, et le mot de Phil' en bas.
class _Sommaire extends StatelessWidget {
  const _Sommaire({
    required this.look,
    required this.onPick,
    required this.onLessons,
  });

  final CarnetLook look;
  final ValueChanged<CarnetKind> onPick;
  final VoidCallback onLessons;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final toile = look.carnet.toile;
    return Stack(
      children: [
        Positioned(
          left: CarnetMetrics.left,
          right: 30.0,
          top: CarnetFont.newsreader.top(56.5, 27.0, height: 1.24),
          child: Text(
            'Que veux-tu écrire aujourd’hui ?',
            style: CarnetFonts.printed(27.0, toile, height: 1.24),
          ),
        ),
        for (final (i, kind) in CarnetKind.values.indexed) ...[
          Positioned(
            left: CarnetMetrics.left,
            right: 24.0,
            top: 116.0 + 84.0 * i,
            height: 83.0,
            child: Semantics(
              button: true,
              label: '${kind.title}. ${kind.subtitle}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onPick(kind),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0.0,
                      top: CarnetFont.newsreader.top(145.5 - 116.0, 22.5),
                      child: Text(kind.title,
                          style: CarnetFonts.printed(22.5, toile)),
                    ),
                    Positioned(
                      left: 0.0,
                      top: CarnetFont.rubik.top(175.8 - 116.0, 13.5),
                      child: Text(kind.subtitle,
                          style: homeV2Text(
                              13.5, FontWeight.w400, c.texteSecondaire)),
                    ),
                    Positioned(
                      right: 5.0,
                      top: 8.0,
                      bottom: 10.0,
                      width: 38.0,
                      child: Image.asset(c.image(kind.plant).path,
                          fit: BoxFit.contain),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: CarnetMetrics.left,
            right: 24.0,
            top: 199.0 + 84.0 * i,
            height: 1.0,
            child: ColoredBox(color: c.filet),
          ),
        ],
        // Le mot de Phil'.
        Positioned(
          left: CarnetMetrics.left,
          right: 24.0,
          top: 552.0,
          height: 84.0,
          child: Semantics(
            button: true,
            label: 'Un mot de Phil’ pour t’aider ?',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onLessons,
              child: Row(
                children: [
                  Transform.rotate(
                    angle: -0.05,
                    child: Image.asset(c.image('timbre_calme').path,
                        width: 64.0, height: 78.0),
                  ),
                  const SizedBox(width: 21.0),
                  Expanded(
                    child: Text(
                      'Un mot de Phil’\npour t’aider ?',
                      style: CarnetFonts.hand(22.0, c.encre, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Position verticale de la ligne de base du curseur (unités de page).
double caretBaseline(CarnetPage page, int offset) {
  final top = CarnetMetrics.textTop(page.kind);
  final bottom = CarnetMetrics.textBottom(page.kind);
  final size = fitHandSize(page.text, CarnetMetrics.textRight, bottom - top);
  final tp = TextPainter(
    text: TextSpan(
        text: page.text.isEmpty ? ' ' : page.text,
        style: CarnetFonts.hand(size, Colors.black,
            height: CarnetMetrics.lineHeight / CarnetMetrics.textSize)),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: CarnetMetrics.textRight);
  final o = tp.getOffsetForCaret(
      TextPosition(offset: offset.clamp(0, page.text.length)), Rect.zero);
  return (top + o.dy + tp.preferredLineHeight).clamp(top, bottom);
}

/// Page en cours d'écriture : mêmes positions que la page lue, avec des
/// champs à la place des textes.
class PageEditor extends StatelessWidget {
  const PageEditor({
    super.key,
    required this.page,
    required this.look,
    required this.number,
    required this.text,
    required this.feeling,
    required this.step,
    required this.textFocus,
    required this.feelingFocus,
    required this.stepFocus,
    this.elements,
  });

  final CarnetPage page;
  final CarnetLook look;
  final int number;
  final TextEditingController text;
  final TextEditingController feeling;
  final TextEditingController step;
  final FocusNode textFocus;
  final FocusNode feelingFocus;
  final FocusNode stepFocus;
  final Widget? elements;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final kind = page.kind;
    final top = CarnetMetrics.textTop(kind);
    final bottom = CarnetMetrics.textBottom(kind);
    final titleOffset = page.title.isNotEmpty ? 30.0 : 0.0;
    final size = fitHandSize(
        text.text, CarnetMetrics.textRight, bottom - top - titleOffset);
    final empty = page.copyWith(text: '', feeling: '', step: '');
    return Stack(
      children: [
        // Fond, date, titre et questions, sans les réponses.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (kind != CarnetKind.libre || text.text.isNotEmpty) {
                textFocus.requestFocus();
              } else {
                FocusManager.instance.primaryFocus?.unfocus();
              }
            },
            child: CarnetPageCanvas(
              page: empty,
              look: look,
              number: number,
              elements: elements,
            ),
          ),
        ),
        if (text.text.isEmpty && !textFocus.hasFocus && kind != CarnetKind.libre)
          // Curseur dessiné tant que la page n'est pas touchée.
          Positioned(
            left: CarnetMetrics.left - 1.0,
            top: top + titleOffset + 6.0,
            width: 1.6,
            height: 24.0,
            child: ColoredBox(color: look.carnet.toile),
          ),
        Positioned(
          left: CarnetMetrics.left + (text.text.isEmpty && !textFocus.hasFocus ? 7.0 : 0.0),
          width: CarnetMetrics.textRight,
          top: top + titleOffset,
          height: bottom - top - titleOffset,
          child: _HandInput(
            controller: text,
            focus: textFocus,
            size: size,
            hint: kind.hint,
            ink: c.encre,
            hintColor: c.texteSecondaire,
            label: kind.title,
            caret: look.carnet.toile,
          ),
        ),
        if (kind == CarnetKind.manifestation) ...[
          Positioned(
            left: CarnetMetrics.left,
            width: CarnetMetrics.textRight,
            top: CarnetFont.hand.top(
                CarnetMetrics.feelingBaseline + CarnetMetrics.answerGap, 24.0,
                height: CarnetMetrics.lineHeight / 24.0),
            height: CarnetMetrics.lineHeight + 4,
            child: _HandInput(
              controller: feeling,
              focus: feelingFocus,
              size: 24.0,
              hint: '',
              ink: c.encre,
              hintColor: c.texteSecondaire,
              label: 'Quand j’y pense, je me sens',
              caret: look.carnet.toile,
              maxLines: 1,
            ),
          ),
          Positioned(
            left: CarnetMetrics.left,
            width: CarnetMetrics.textRight,
            top: CarnetFont.hand.top(
                CarnetMetrics.stepBaseline + CarnetMetrics.answerGap, 24.0,
                height: CarnetMetrics.lineHeight / 24.0),
            height: CarnetMetrics.lineHeight * 2 + 4,
            child: _HandInput(
              controller: step,
              focus: stepFocus,
              size: 24.0,
              hint: '',
              ink: c.encre,
              hintColor: c.texteSecondaire,
              label: 'Mon petit pas',
              caret: look.carnet.toile,
              maxLines: 2,
            ),
          ),
        ],
      ],
    );
  }
}

/// Champ manuscrit sans cadre.
class _HandInput extends StatelessWidget {
  const _HandInput({
    required this.controller,
    required this.focus,
    required this.size,
    required this.hint,
    required this.ink,
    required this.hintColor,
    required this.label,
    required this.caret,
    this.maxLines,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final double size;
  final String hint;
  final Color ink;
  final Color hintColor;
  final String label;
  final Color caret;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final style = CarnetFonts.hand(size, ink,
        height:
            CarnetMetrics.lineHeight * size / CarnetMetrics.textSize / size);
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        focusNode: focus,
        maxLines: maxLines,
        expands: maxLines == null,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        cursorColor: caret,
        cursorWidth: 1.6,
        style: style,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint.isEmpty ? null : hint,
          hintStyle: style.copyWith(color: hintColor.withValues(alpha: 0.75)),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

/// Un outil de la barre du bas.
class CarnetTool {
  const CarnetTool({
    this.image,
    this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String? image;
  final Widget? icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
}

/// Barre d'outils couleur de la toile, posée en bas (88 de haut).
/// L'outil en cours est relevé de 14.
class CarnetToolBar extends StatelessWidget {
  const CarnetToolBar({super.key, required this.look, required this.tools});

  final CarnetLook look;
  final List<CarnetTool> tools;

  @override
  Widget build(BuildContext context) {
    final f = CarnetFrame.of(context, chrome: 88.0);
    final catalog = look.catalog;
    return Container(
      height: 88.0 * f.k + f.bottom,
      color: look.carnet.toile,
      padding: EdgeInsets.only(bottom: f.bottom),
      child: Row(
        children: [
          for (final t in tools)
            Expanded(
              child: Semantics(
                button: true,
                selected: t.active,
                label: t.label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    PhilHaptics.selectionClick();
                    t.onTap();
                  },
                  child: ExcludeSemantics(
                    child: Column(
                      children: [
                        SizedBox(
                          height: 58.0 * f.k,
                          child: AnimatedSlide(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutBack,
                            offset: Offset(0, t.active ? -14.0 / 58.0 : 0.0),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: SizedBox(
                                width: 40.0 * f.k,
                                height: 40.0 * f.k,
                                child: t.icon ??
                                    Image.asset(catalog.image(t.image!).path,
                                        fit: BoxFit.contain),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 6.0 * f.k),
                        Text(
                          t.label,
                          maxLines: 1,
                          style: homeV2Text(
                              11.0 * f.k,
                              t.active ? FontWeight.w700 : FontWeight.w500,
                              Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Marque-page : ruban à queue d'aronde (provisoire, pas d'image livrée).
class _BookmarkIcon extends StatelessWidget {
  const _BookmarkIcon({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _BookmarkPainter(color, filled));
}

class _BookmarkPainter extends CustomPainter {
  const _BookmarkPainter(this.color, this.filled);

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.42;
    final h = size.height * 0.86;
    final x = (size.width - w) / 2;
    final y = (size.height - h) / 2;
    final path = Path()
      ..moveTo(x, y)
      ..lineTo(x + w, y)
      ..lineTo(x + w, y + h)
      ..lineTo(x + w / 2, y + h - w * 0.45)
      ..lineTo(x, y + h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    if (!filled) {
      canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6);
    }
  }

  @override
  bool shouldRepaint(_BookmarkPainter old) =>
      old.color != color || old.filled != filled;
}
