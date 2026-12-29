import 'dart:async';
import 'dart:math' as math;

import '/backend/daily_missions.dart';
import '/backend/user_stats.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/capy/capy_effets.dart';
import '/components/capy/capy_ui.dart';
import '/components/daily_missions_ui.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/phil_haptics.dart';
import '/swipe_page_own/manifest_learn.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'carnet_chrome.dart';
import 'carnet_elements.dart';
import 'carnet_lessons.dart';
import 'carnet_mes_pages.dart';
import 'carnet_model.dart';
import 'carnet_page.dart';
import 'carnet_motion.dart';
import 'carnet_pochette.dart';
import 'carnet_seal.dart';
import 'carnet_sounds.dart';
import 'carnet_store.dart';
import 'carnet_theme.dart';
import 'carnet_view.dart';

/// Ce que montre le carnet ouvert.
enum BookMode { sommaire, edit, read, pages, lessons }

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

  /// Page lue (identifiant), morceau affiché d'un texte long, et d'où on
  /// vient (« Mes pages » ou le sommaire).
  String? _readId;
  int _part = 0;
  bool _readFromPages = false;

  /// « Le mot de Phil' » : pages des leçons et page affichée.
  List<LessonPage> _lessons = const [];
  int _lesson = 0;

  /// Sens du dernier tour de page (pour l'animation).
  int _turnDir = 1;

  /// Feuille « C'est arrivé » ouverte, et timbre gagné.
  bool _arrivedSheet = false;

  /// Les feuilles qui tombent quand un rêve arrive.
  final _effets = GlobalKey<CapyEffetsState>();
  String? _arrivedStamp;

  /// Page dont le sceau est en train de tomber, et secousse de la page.
  String? _sealDropId;
  int? _shake;

  /// Élément qui vient d'être posé (il arrive en animation).
  String? _freshId;

  /// Décoration : élément choisi, feuille ouverte, dernier outil.
  String? _selected;
  CarnetSheet? _sheet;
  PochetteTab _tab = PochetteTab.tout;
  String? _tool;
  bool _picking = false;
  final _random = math.Random();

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
      f.addListener(() {
        // Écrire désélectionne l'élément choisi.
        if (f.hasFocus) {
          _selected = null;
          _sheet = null;
          _tool = null;
        }
        setState(() {});
      });
    }
    // Dossier des photos prêt : les tirages s'affichent sans attendre.
    unawaited(CarnetPhotos.dir().then((_) {
      if (mounted) setState(() {});
    }));
    final debug = CarnetView.debugStart;
    if (debug.startsWith('edit:')) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => _startPage(CarnetKind.of(debug.substring(5))));
    } else if (debug.startsWith('arrive:')) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        final i = int.tryParse(debug.substring(7)) ?? 0;
        if (i < _pages.length) {
          _open(_pages[i]);
          _arrive();
        }
      });
    } else if (debug.startsWith('read:')) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        final i = int.tryParse(debug.substring(5)) ?? 0;
        if (i < _pages.length) {
          _readId = _pages[i].id;
          _setMode(BookMode.read);
        }
      });
    } else if (debug.startsWith('page:')) {
      // Aperçu : page:0, page:0:pochette, page:0:select (écriture).
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        final parts = debug.split(':');
        final i = int.tryParse(parts[1]) ?? 0;
        if (i >= _pages.length) return;
        _edit(_pages[i]);
        final extra = parts.length > 2 ? parts[2] : '';
        setState(() {
          if (extra == 'pochette' || extra == 'timbres') {
            _sheet = CarnetSheet.pochette;
            _tool = 'stickers';
            _tab = extra == 'timbres' ? PochetteTab.timbres : PochetteTab.tout;
          } else if (extra == 'papier' || extra == 'rubans') {
            _sheet =
                extra == 'papier' ? CarnetSheet.papier : CarnetSheet.rubans;
            _tool = extra == 'papier' ? 'papier' : 'ruban';
          } else if (extra == 'select') {
            _tool = 'photo';
            _selected = _elements
                .where((e) => e.type == CarnetElementType.photo)
                .firstOrNull
                ?.id;
          }
        });
      });
    } else if (debug == 'sommaire') {
      // Rien : le sommaire.
    } else if (debug == 'lessons' || widget.openLessons) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openLessons());
    } else if (debug == 'pages') {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _setMode(BookMode.pages));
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
    const pages = {BookMode.edit, BookMode.read, BookMode.lessons};
    setState(() {
      // Du sommaire vers une page : la page tourne en avant ; retour au
      // sommaire : en arrière ; entre écriture et lecture : fondu.
      _turnDir = _mode == BookMode.sommaire && pages.contains(mode)
          ? 1
          : mode == BookMode.sommaire && pages.contains(_mode)
              ? -1
              : 0;
      _mode = mode;
      _arrivedSheet = false;
      _sealDropId = null;
    });
    widget.onNavHidden(mode != BookMode.sommaire && mode != BookMode.pages);
  }

  /// Ouvre une page en lecture.
  void _open(CarnetPage page, {bool fromPages = false}) {
    _readId = page.id;
    _part = 0;
    _readFromPages = fromPages;
    _setMode(BookMode.read);
  }

  /// Glisser à gauche : page suivante (plus récente), à droite : page
  /// précédente. Un texte long se lit sur plusieurs pages.
  void _turn(int dir) {
    final page = _read;
    if (page == null) return;
    final parts = pageParts(page);
    final i = _pages.indexWhere((p) => p.id == page.id);
    if (dir > 0) {
      if (_part + 1 < parts) {
        setState(() {
          _turnDir = dir;
          _part++;
        });
      } else if (i > 0) {
        setState(() {
          _turnDir = dir;
          _readId = _pages[i - 1].id;
          _part = 0;
        });
      } else {
        return;
      }
    } else {
      if (_part > 0) {
        setState(() {
          _turnDir = dir;
          _part--;
        });
      } else if (i >= 0 && i + 1 < _pages.length) {
        final prev = _pages[i + 1];
        setState(() {
          _turnDir = dir;
          _readId = prev.id;
          _part = pageParts(prev) - 1;
        });
      } else {
        return;
      }
    }
  }

  // -------------------------------------------------------------------
  // Le mot de Phil'

  void _openLessons() {
    unawaited(ManifestLessonProgress.instance.load());
    final pages = lessonPages();
    // Reprend à la première leçon pas encore lue.
    final done = ManifestLessonProgress.instance.done;
    final first =
        pages.indexWhere((p) => p.first && !done.contains(p.lesson.id));
    setState(() {
      _lessons = pages;
      _lesson = first < 0 ? 0 : first;
    });
    _setMode(BookMode.lessons);
  }

  void _turnLesson(int dir) {
    final next = _lesson + dir;
    if (next < 0 || next >= _lessons.length) return;
    setState(() {
      _turnDir = dir;
      _lesson = next;
    });
  }

  /// Leçon lue : progression gardée, mission « Lire une leçon ».
  Future<void> _finishLesson({CarnetKind? write}) async {
    if (_lessons.isEmpty) return;
    final lesson = _lessons[_lesson].lesson;
    await ManifestLessonProgress.instance.complete(lesson.id);
    UserStats.increment('content.lessonsRead');
    if (!mounted) return;
    if (write != null) {
      _startPage(write);
    } else {
      _setMode(BookMode.sommaire);
    }
    await recordMission(context, DailyMission.lesson);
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
    _selected = null;
    _sheet = null;
    _tool = null;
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

  // -------------------------------------------------------------------
  // Décoration

  List<CarnetElement> get _elements => _page?.elements ?? const [];

  void _setElements(List<CarnetElement> list) {
    if (_page == null) return;
    updatePage(_page!.copyWith(elements: list));
  }

  void _openSheet(CarnetSheet sheet, String tool, {PochetteTab? tab}) {
    FocusManager.instance.primaryFocus?.unfocus();
    PhilHaptics.selectionClick();
    setState(() {
      _sheet = sheet;
      _tool = tool;
      if (tab != null) _tab = tab;
    });
  }

  void _closeSheet() => setState(() => _sheet = null);

  /// Pose un élément choisi dans une feuille : vers le milieu de la page,
  /// un peu de travers, devant les autres.
  void _addElement(CarnetElement e) {
    final top = _elements.fold<int>(0, (m, x) => math.max(m, x.order));
    double jitter(double v) => (_random.nextDouble() * 2 - 1) * v;
    final placed = CarnetElement(
      id: e.id,
      type: e.type,
      ref: e.ref,
      x: kPageWidth / 2 + jitter(30.0),
      y: 330.0 + jitter(50.0),
      rotation: jitter(e.type == CarnetElementType.photo ? 0.05 : 0.09),
      order: top + 1,
      text: e.text,
      color: e.color,
      ribbon: e.ribbon,
    );
    setState(() {
      _sheet = null;
      _selected = placed.id;
      _freshId = placed.id;
    });
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      if (mounted && _freshId == placed.id) setState(() => _freshId = null);
    });
    _setElements([..._elements, placed]);
    if (placed.type == CarnetElementType.ruban) {
      CarnetSounds.play(CarnetSound.ruban);
      PhilHaptics.selectionClick();
    }
    if (placed.type == CarnetElementType.papier) _writeOnPaper(placed);
  }

  void _changeElement(CarnetElement e) =>
      _setElements([for (final x in _elements) x.id == e.id ? e : x]);

  void _removeElement(String id) {
    setState(() => _selected = null);
    _setElements([
      for (final x in _elements)
        if (x.id != id) x
    ]);
  }

  /// Poignée « devant ou derrière » : passe devant tout, ou derrière tout
  /// s'il est déjà devant.
  void _reorderElement(String id) {
    final list = _elements;
    final e = list.firstWhere((x) => x.id == id);
    final top = list.fold<int>(e.order, (m, x) => math.max(m, x.order));
    final bottom = list.fold<int>(e.order, (m, x) => math.min(m, x.order));
    final front =
        e.order == top && list.where((x) => x.order == top).length == 1;
    _changeElement(e.copyWith(order: front ? bottom - 1 : top + 1));
  }

  Future<void> _addPhoto() async {
    if (_picking) return;
    _picking = true;
    try {
      // Sélecteur du système : il ne demande pas l'accès à toute la galerie.
      final picked = await ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 2400);
      if (picked == null || !mounted) return;
      final name = await CarnetPhotos.import(picked.path);
      if (name == null || !mounted) return;
      final ribbons = widget.look.catalog.ribbonColors;
      final count =
          _elements.where((e) => e.type == CarnetElementType.photo).length;
      _addElement(CarnetElement(
        id: newCarnetId(),
        type: CarnetElementType.photo,
        ref: name,
        x: 0,
        y: 0,
        ribbon: ribbons[count % ribbons.length].toARGB32(),
      ));
    } catch (_) {
      if (mounted) {
        capyToast(context, 'Cette image ne s’ouvre pas');
      }
    } finally {
      _picking = false;
    }
  }

  /// Ruban choisi : sur la photo choisie, sinon collé seul.
  void _pickRibbon(CarnetElement e) {
    final sel = _elements.where((x) => x.id == _selected).firstOrNull;
    if (sel != null && sel.type == CarnetElementType.photo) {
      setState(() => _sheet = null);
      _changeElement(sel.copyWith(ribbon: e.color));
      CarnetSounds.play(CarnetSound.ruban);
      PhilHaptics.selectionClick();
      return;
    }
    _addElement(e);
  }

  Future<void> _writeOnPaper(CarnetElement e) async {
    final c = widget.look.catalog;
    final controller = TextEditingController(text: e.text ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: c.page,
        title: Text('Écrire sur le papier',
            style: CarnetFonts.printed(20.0, widget.look.carnet.toile)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          maxLines: 3,
          minLines: 1,
          cursorColor: widget.look.carnet.toile,
          style: CarnetFonts.hand(24.0, c.encre),
          decoration: const InputDecoration(border: InputBorder.none),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('OK')),
        ],
      ),
    );
    controller.dispose();
    if (text == null || !mounted) return;
    final current = _elements.where((x) => x.id == e.id).firstOrNull;
    if (current != null) _changeElement(current.copyWith(text: text));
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
    _open(saved);
    _saving = false;
    final missions = DailyMissions.instance;
    final faitesAvant = missions.today.where(missions.isDone).length;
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
    // Un mot en haut de l'écran (prototype), sauf si une mission vient
    // d'être annoncée : où en est la mission d'écriture, sinon « Page
    // gardée ».
    if (mounted &&
        missions.today.where(missions.isDone).length == faitesAvant) {
      const ecrire = DailyMission.manifestations;
      if (created && missions.isToday(ecrire) && !missions.isDone(ecrire)) {
        capyToast(
          context,
          '${missions.progress(ecrire)} sur ${ecrire.target}, continue !',
          icone: Image.asset(capyIcone('mission_manifestations'),
              width: 26.0, height: 26.0),
        );
      } else {
        capyToast(context, 'Page gardée');
      }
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
        _open(page);
      } else {
        _setMode(BookMode.sommaire);
      }
      return;
    }
    if (_mode == BookMode.read) {
      _setMode(_readFromPages ? BookMode.pages : BookMode.sommaire);
      return;
    }
    if (_mode == BookMode.lessons || _mode == BookMode.pages) {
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
    // La pop-up du capybara (null : fermée sans répondre).
    return capyQuestion(context,
        titre: title, texte: message, oui: yes, non: no);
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

  /// « C'est arrivé » : le sceau se pose, la feuille monte. Le rêve arrivé
  /// compte une seule fois, même si le sceau est retiré puis reposé.
  Future<void> _arrive() async {
    final page = _read;
    if (page == null || !page.kind.canArrive || page.arrivedAt != null) return;
    final store = CarnetStore.instance;
    final catalog = widget.look.catalog;
    final before = store.stamps(catalog);
    // Le sceau tombe (le son et la vibration partent à l'impact).
    setState(() => _sealDropId = page.id);
    final start = DateTime.now();
    final saved = await store.save(page.copyWith(arrivedAt: DateTime.now()));
    await carnetCountArrival(saved);
    final after = store.stamps(catalog);
    if (!mounted) return;
    setState(() {
      _arrivedStamp =
          after.length > before.length ? 'timbre_${after.last}' : null;
    });
    // La feuille monte à 950 ms ; le timbre s'y pose à 1350 ms.
    final wait = 950 - DateTime.now().difference(start).inMilliseconds;
    if (wait > 0) await Future<void>.delayed(Duration(milliseconds: wait));
    if (!mounted || _mode != BookMode.read) return;
    setState(() => _arrivedSheet = true);
    _effets.currentState?.feuilles(18);
    if (_arrivedStamp != null) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (mounted) PhilHaptics.celebrate();
    }
  }

  /// La chute est finie : le sceau dessiné avec la page prend le relais,
  /// immobile.
  void _sealLanded() {
    if (_sealDropId != null) setState(() => _sealDropId = null);
  }

  void _sealImpact() {
    CarnetSounds.play(CarnetSound.sceau);
    PhilHaptics.heavyImpact();
    setState(() => _shake = (_shake ?? 0) + 1);
  }

  /// Toucher longtemps le sceau le retire (le timbre gagné reste).
  Future<void> _removeSeal() async {
    final page = _read;
    if (page == null || page.arrivedAt == null) return;
    // Pas pendant que le sceau tombe ou que la feuille est levée.
    if (_sealDropId != null || _arrivedSheet) return;
    PhilHaptics.mediumImpact();
    final ok = await _confirm(
      title: 'Retirer le sceau ?',
      message: 'La page redeviendra un rêve en cours.',
      yes: 'Retirer',
      no: 'Laisser',
    );
    if (ok != true) return;
    await CarnetStore.instance.save(page.copyWith(clearArrived: true));
  }

  void _closeArrived({bool closeBook = false}) {
    setState(() => _arrivedSheet = false);
    if (closeBook) widget.onClose();
  }

  Future<void> _toggleBookmark() async {
    final page = _read;
    if (page == null) return;
    PhilHaptics.lightImpact();
    capyToast(
        context, page.favorite ? 'Marque-page retiré' : 'Marque-page posé');
    await CarnetStore.instance.save(page.copyWith(favorite: !page.favorite));
  }

  Future<void> _delete() async {
    final page = _read;
    if (page == null) return;
    final ok = await _confirm(
      title: 'Supprimer cette page ?',
      message: 'Elle disparaîtra pour toujours de ton carnet.',
      yes: 'Supprimer',
      no: 'Garder la page',
    );
    if (ok != true) return;
    PhilHaptics.mediumImpact();
    await CarnetStore.instance.delete(page);
    unawaited(actions.syncWidgetContent());
    if (mounted) _setMode(_readFromPages ? BookMode.pages : BookMode.sommaire);
  }

  // -------------------------------------------------------------------
  // Interface

  /// Ce qui est sur la page : quand il change, la page tourne.
  Object get _pageKey => switch (_mode) {
        BookMode.sommaire => 'sommaire',
        BookMode.edit => 'edit:${_page?.id ?? 'nouvelle'}',
        BookMode.read => 'read:$_readId|$_part',
        BookMode.lessons => 'lesson:$_lesson',
        BookMode.pages => 'pages',
      };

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
      _ => null,
    };
    if (_mode == BookMode.pages) {
      return MesPagesScreen(
        look: look,
        pages: _pages,
        numberOf: _number,
        onOpen: (p) => _open(p, fromPages: true),
        onBack: () => _setMode(BookMode.sommaire),
      );
    }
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
                    child: PageShake(
                      shakeKey: _shake,
                      child: PageTurner(
                        turnKey: _pageKey,
                        dir: _turnDir,
                        onTurn: () {
                          CarnetSounds.play(CarnetSound.page);
                          PhilHaptics.selectionClick();
                        },
                        child: switch (_mode) {
                          BookMode.sommaire => _Sommaire(
                              look: look,
                              onPick: _startPage,
                              onLessons: _openLessons,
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
                                  onBackground: _selected == null
                                      ? null
                                      : () => setState(() => _selected = null),
                                  elements: CarnetElementsLayer(
                                    elements: page.elements,
                                    look: look,
                                    selected: _selected,
                                    screenScale: f.k,
                                    onSelect: (id) =>
                                        setState(() => _selected = id),
                                    onChange: _changeElement,
                                    onRemove: _removeElement,
                                    onReorder: _reorderElement,
                                    onEditText: _writeOnPaper,
                                    fresh: _freshId,
                                  ),
                                ),
                          BookMode.read => page == null
                              ? const SizedBox.shrink()
                              : _Swipe(
                                  onTurn: _turn,
                                  child: CarnetPageCanvas(
                                    key: ValueKey('${page.id}|$_part'),
                                    page: page,
                                    look: look,
                                    number: _number(page),
                                    part: _part,
                                    drawSeal: _sealDropId != page.id,
                                    overlay: (page.arrivedAt == null &&
                                                _sealDropId != page.id) ||
                                            _part > 0
                                        ? null
                                        : Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              if (_sealDropId == page.id)
                                                Positioned(
                                                  left: CarnetSeal.pageLeft,
                                                  top: CarnetSeal.pageTop,
                                                  width: CarnetSeal.pageSize,
                                                  height: CarnetSeal.pageSize,
                                                  child: SealDrop(
                                                    color: look.carnet.dorure,
                                                    onImpact: _sealImpact,
                                                    onDone: _sealLanded,
                                                    child: Transform.rotate(
                                                      angle:
                                                          CarnetSeal.pageAngle,
                                                      child: CarnetSeal(
                                                          look: look,
                                                          size: CarnetSeal
                                                              .pageSize),
                                                    ),
                                                  ),
                                                ),
                                              Positioned(
                                                left: CarnetSeal.pageLeft,
                                                top: CarnetSeal.pageTop,
                                                width: CarnetSeal.pageSize,
                                                height: CarnetSeal.pageSize,
                                                child: Semantics(
                                                  label:
                                                      'Sceau : c’est arrivé. Toucher longtemps pour le retirer.',
                                                  child: GestureDetector(
                                                    onLongPress: _removeSeal,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                          BookMode.lessons => _lessons.isEmpty
                              ? const SizedBox.shrink()
                              : _Swipe(
                                  onTurn: _turnLesson,
                                  child: LessonPageCanvas(
                                    key: ValueKey('lesson$_lesson'),
                                    page: _lessons[_lesson],
                                    look: look,
                                  ),
                                ),
                          BookMode.pages => const SizedBox.shrink(),
                        },
                      ),
                    ),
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
                    child: SlideIn(
                      playKey: _mode,
                      from: -30.0,
                      ms: 350,
                      child: CarnetRoundButton(
                        icon: CarnetIcon.back,
                        label: _mode == BookMode.sommaire
                            ? 'Refermer le carnet'
                            : 'Retour',
                        paper: catalog.page,
                        onTap: _back,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14.0,
                    top: 20.0,
                    child: SlideIn(
                      playKey: _mode,
                      from: -30.0,
                      ms: 350,
                      child: switch (_mode) {
                        // « Mes pages », dès qu'il y en a une.
                        BookMode.sommaire => _pages.isEmpty
                            ? const SizedBox.shrink()
                            : CapyRelief(
                                onTap: () => _setMode(BookMode.pages),
                                label: 'Mes pages',
                                height: 44.0,
                                rayon: 22.0,
                                creux: 4.0,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18.0),
                                alignment: Alignment.center,
                                child: Text('Mes pages',
                                    style: capyTexte(
                                        14.5, FontWeight.w600, kCapyInk)),
                              ),
                        BookMode.lessons => CarnetRoundButton(
                            icon: CarnetIcon.check,
                            label: 'J’ai lu',
                            paper: catalog.page,
                            onTap: () => _finishLesson(),
                          ),
                        BookMode.edit => CarnetRoundButton(
                            icon: CarnetIcon.check,
                            label: 'Garder la page',
                            paper: catalog.page,
                            onTap: _save,
                          ),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                  ),
                  if (_mode == BookMode.lessons && _lessons.isNotEmpty)
                    Positioned(
                      left: 24.0,
                      right: 24.0,
                      top: 766.0,
                      height: 52.0,
                      child: CarnetFilledButton(
                        label:
                            kLessonEnds[_lessons[_lesson].lesson.id]?.button ??
                                'J’ai lu',
                        color: look.carnet.toile,
                        ombre: look.carnet.trancheEtBarre,
                        onTap: () => _finishLesson(
                            write:
                                kLessonEnds[_lessons[_lesson].lesson.id]?.kind),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if ((_mode == BookMode.edit || _mode == BookMode.read) &&
            keyboard == 0 &&
            _sheet == null &&
            !_arrivedSheet)
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            child: SlideIn(
              playKey: _mode == BookMode.edit ? 'edit' : 'read',
              from: 110.0 * f.k,
              ms: 400,
              child: _mode == BookMode.edit
                  ? CarnetToolBar(
                      look: look,
                      tools: [
                        CarnetTool(
                          image: 'outil_ecrire',
                          label: 'Écrire',
                          // Outil par défaut (captures 03 et 05).
                          active: _tool == null,
                          onTap: () {
                            setState(() {
                              _tool = null;
                              _selected = null;
                            });
                            _textFocus.requestFocus();
                          },
                        ),
                        CarnetTool(
                          image: 'outil_stickers',
                          label: 'Stickers',
                          active: _tool == 'stickers',
                          onTap: () => _openSheet(
                              CarnetSheet.pochette, 'stickers',
                              tab: PochetteTab.tout),
                        ),
                        CarnetTool(
                          image: 'outil_photo',
                          label: 'Photo',
                          active: _tool == 'photo',
                          onTap: () => _openSheet(CarnetSheet.pochette, 'photo',
                              tab: PochetteTab.photos),
                        ),
                        CarnetTool(
                          image: 'outil_ruban',
                          label: 'Ruban',
                          active: _tool == 'ruban',
                          onTap: () => _openSheet(CarnetSheet.rubans, 'ruban'),
                        ),
                        CarnetTool(
                          image: 'outil_papier',
                          label: 'Papier',
                          active: _tool == 'papier',
                          onTap: () => _openSheet(CarnetSheet.papier, 'papier'),
                        ),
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
                        // Une fois le rêve arrivé, le même outil propose
                        // de retirer le sceau (prototype).
                        if (_read != null && _read!.kind.canArrive)
                          CarnetTool(
                            icon: FittedBox(
                                child: CarnetSeal(look: look, size: 52.0)),
                            label: _read!.arrivedAt == null
                                ? 'C’est arrivé'
                                : 'Arrivé !',
                            onTap: _read!.arrivedAt == null
                                ? _arrive
                                : _removeSeal,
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
          ),
        if (_mode == BookMode.read && _arrivedSheet && page != null) ...[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeArrived,
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            child: SlideIn(
              playKey: 'arrive:${page.id}',
              from: 300.0,
              ms: 500,
              child: ArrivedSheet(
                look: look,
                page: page,
                stamp: _arrivedStamp,
                onClose: _closeArrived,
              ),
            ),
          ),
        ],
        if (editing && _sheet != null) ...[
          // Toucher la page referme la feuille.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeSheet,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 200) _closeSheet();
              },
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            child: GestureDetector(
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 200) _closeSheet();
              },
              child: SlideIn(
                playKey: _sheet!,
                from: 320.0,
                ms: 320,
                child: CarnetSheetView(
                  key: ValueKey(_sheet),
                  sheet: _sheet!,
                  look: look,
                  initialTab: _tab,
                  paper: _page?.paper ?? catalog.defaultPaper,
                  photoSelected: _elements.any((e) =>
                      e.id == _selected && e.type == CarnetElementType.photo),
                  onElement:
                      _sheet == CarnetSheet.rubans ? _pickRibbon : _addElement,
                  onAddPhoto: () {
                    _closeSheet();
                    _addPhoto();
                  },
                  onPaper: (id) {
                    if (_page != null) updatePage(_page!.copyWith(paper: id));
                  },
                ),
              ),
            ),
          ),
        ],
        Positioned.fill(child: CapyEffets(key: _effets)),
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

/// Glisser à gauche ou à droite tourne la page.
class _Swipe extends StatelessWidget {
  const _Swipe({required this.onTurn, required this.child});

  final ValueChanged<int> onTurn;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -150) onTurn(1);
          if (v > 150) onTurn(-1);
        },
        child: child,
      );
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
    this.onBackground,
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

  /// Toucher la page hors d'un élément (désélectionne).
  final VoidCallback? onBackground;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final kind = page.kind;
    final top = CarnetMetrics.textTop(kind);
    final bottom = CarnetMetrics.textBottom(kind);
    final titleOffset = page.title.isNotEmpty ? 30.0 : 0.0;
    final size = fitHandSize(
        text.text, CarnetMetrics.textRight, bottom - top - titleOffset);
    final empty =
        page.copyWith(text: '', feeling: '', step: '', elements: const []);
    return Stack(
      children: [
        // Fond, date, titre et questions, sans les réponses.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (onBackground != null) {
                onBackground!();
                return;
              }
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
              elements: const SizedBox.shrink(),
            ),
          ),
        ),
        if (text.text.isEmpty &&
            !textFocus.hasFocus &&
            kind != CarnetKind.libre)
          // Curseur dessiné tant que la page n'est pas touchée.
          Positioned(
            left: CarnetMetrics.left - 1.0,
            top: top + titleOffset + 6.0,
            width: 1.6,
            height: 24.0,
            child: ColoredBox(color: look.carnet.toile),
          ),
        Positioned(
          left: CarnetMetrics.left +
              (text.text.isEmpty && !textFocus.hasFocus ? 7.0 : 0.0),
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
        if (elements != null) Positioned.fill(child: elements!),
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
    // Texte principal : l'interligne suit la taille (33 à 26). Réponses :
    // interligne de 33, comme en lecture.
    final style = CarnetFonts.hand(size, ink,
        height: maxLines == null
            ? CarnetMetrics.lineHeight / CarnetMetrics.textSize
            : CarnetMetrics.lineHeight / size);
    // Hors écriture, le texte est affiché comme en lecture (pas de mot seul
    // sur la dernière ligne) ; le champ reste dessous pour le toucher.
    final still = !focus.hasFocus && controller.text.isNotEmpty;
    final field = Semantics(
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
        style: still ? style.copyWith(color: Colors.transparent) : style,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint.isEmpty ? null : hint,
          hintStyle: style.copyWith(color: hintColor.withValues(alpha: 0.75)),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
    if (!still) return field;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(child: field),
          IgnorePointer(
            child: ExcludeSemantics(
              child: Text(
                noOrphan(controller.text, style, box.maxWidth),
                maxLines: maxLines,
                overflow: maxLines == null
                    ? TextOverflow.clip
                    : TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ),
        ],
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
