// Développement uniquement : l'accueil v2 seul, sans compte ni Firebase,
// pour le comparer aux captures de `docs/phil/accueil/reference/`.
//
// flutter run -t lib/dev/accueil_v2_preview.dart \
//   --dart-define=DECOR=cabane --dart-define=DONE=0 --dart-define=COINS=120
//
// Toucher une mission l'accomplit (jauge, pièces, saut, nouvelle humeur).
import '/respiration/respiration_catalog.dart';
import '/respiration/respiration_choice.dart';
import '/respiration/respiration_phil.dart';
import '/respiration/respiration_feedback.dart';
import '/respiration/respiration_session.dart';
import '/respiration/respiration_end.dart';
import 'dart:async';
import 'dart:io';

import '/backend/daily_missions.dart';
import '/backend/phil_coins.dart';
import '/backend/phil_shop.dart';
import '/boutique/boutique_page.dart';
import '/components/accueil_v2/daily_goals_home_v2.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/phil_rig.dart';
import '/backend/schema/enums/enums.dart';
import '/carnet/carnet_model.dart';
import '/carnet/carnet_store.dart';
import '/carnet/carnet_theme.dart';
import '/carnet/carnet_view.dart';
import '/categories/categories_mosaic.dart';
import '/components/category_meta.dart';
import '/lecture/lecture_feed.dart';
import '/lecture/paysages.dart';
import '/lecture/themes_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Aussi lisibles dans Documents/preview.txt (lignes CLE=valeur), déposé
// dans le dossier de l'app sur le simulateur.
Map<String, String> _file = {};

Future<void> _readFile() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    _file = {
      for (final line in File('${dir.path}/preview.txt').readAsLinesSync())
        if (line.contains('='))
          line.substring(0, line.indexOf('=')).trim():
              line.substring(line.indexOf('=') + 1).trim(),
    };
  } catch (_) {}
}

String _env(String name, String fallback) => _file[name] ?? fallback;
String get _decor => _env(
    'DECOR', const String.fromEnvironment('DECOR', defaultValue: 'cabane'));
int get _done => int.parse(
    _env('DONE', const String.fromEnvironment('DONE', defaultValue: '0')));
int get _coins => int.parse(
    _env('COINS', const String.fromEnvironment('COINS', defaultValue: '120')));
int get _streak => int.parse(
    _env('STREAK', const String.fromEnvironment('STREAK', defaultValue: '3')));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _readFile();
  PhilRig.debugStillFrame = double.parse(_env('FRAME', '0'));
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  await prefs.setInt('phil_coins', _coins);
  await DailyMissions.instance.load();
  await PhilCoins.instance.load();
  for (final mission in kDailyMissions.take(_done)) {
    for (var i = 0; i < mission.target; i++) {
      await DailyMissions.instance.add(mission);
    }
  }
  // Les gains du démarrage ne comptent pas.
  await Future<void>.delayed(const Duration(milliseconds: 200));
  await prefs.setInt('phil_coins', _coins);
  // ignore: invalid_use_of_visible_for_testing_member
  PhilCoins.instance.debugSetBalance(_coins);
  homeDecor.value = HomeDecor.values.firstWhere((d) => d.name == _decor);
  // Boutique : OWNED=pull:rose,fleur:jaune  WORN=corps=pull:rose;tete=...
  // ROOM=lit=litnuage:rose
  await PhilShop.instance.load();
  Map<String, String> pairs(String v) => {
        for (final e in v.split(';'))
          if (e.contains('=')) e.split('=').first: e.split('=').last,
      };
  // ignore: invalid_use_of_visible_for_testing_member
  PhilShop.instance.debugSetState(ShopState(
    owned: {
      for (final e in _env('OWNED', '').split(','))
        if (e.isNotEmpty) e,
    },
    worn: pairs(_env('WORN', '')),
    room: pairs(_env('ROOM', '')),
  ));
  BoutiquePage.debugInitialScroll = double.parse(_env('SCROLL', '0'));
  homeShopUnseen.value = true;
  // Lecture : LIEU=collines MODE=auto|jour|nuit HOUR=10
  final hour = int.parse(_env('HOUR', '10'));
  final now = DateTime.now();
  // ignore: invalid_use_of_visible_for_testing_member
  LectureTheme.clock = () => DateTime(now.year, now.month, now.day, hour);
  await LectureTheme.instance.load();
  // ignore: invalid_use_of_visible_for_testing_member
  LectureTheme.instance.debugSet(_env('LIEU', 'collines'),
      LandscapeMode.values.firstWhere((m) => m.name == _env('MODE', 'auto')));
  // Carnet : CARNET=cobalt FOND=rose DORURE=phil START=sommaire|edit:...
  await _setupCarnet();
  // AUTO=1 : la mission suivante est accomplie après 4 s (comme au retour
  // d'un exercice).
  if (_env('AUTO', '0') == '1') {
    Future.delayed(const Duration(seconds: 4), () async {
      final next = kDailyMissions
          .where((m) => !DailyMissions.instance.isDone(m))
          .firstOrNull;
      if (next == null) return;
      for (var i = 0; i < next.target; i++) {
        await DailyMissions.instance.add(next);
      }
    });
  }
  // Respiration : EX=coherence|relax|sigh|bellows|square MIN=3
  final resp = await RespirationCatalog.load();
  // Séance : STAGE=seance ELAPSED=2.5 (figée) COUNT=2 PAUSED=1
  if (_env('ELAPSED', '') != '') {
    RespirationSession.debugElapsed = double.parse(_env('ELAPSED', '0'));
  }
  if (_env('COUNT', '') != '') {
    RespirationSession.debugCount = int.parse(_env('COUNT', '3'));
  }
  RespirationSession.debugPaused = _env('PAUSED', '0') == '1';
  // Fin : STAGE=fin ANSWER=0|1|2
  if (_env('ANSWER', '') != '') {
    RespirationEnd.debugAnswer = int.parse(_env('ANSWER', '0'));
  }
  if (_env('DRAG', '') != '') {
    RespirationChoice.debugDrag = double.parse(_env('DRAG', '0'));
  }
  await loadRespirationImages(resp);
  runApp(const _Preview());
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // FREEZE=1 : Phil' figé sur sa pose de repos (comparaison aux captures).
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: _env('FREEZE', '0') == '1'),
        child: child!,
      ),
      home: switch (_env('SCREEN', 'home')) {
        'etal' => const BoutiquePage(),
        'meubles' => const BoutiquePage(aisle: ShopAisle.meubles),
        'essai' => EssayagePage(
            item: PhilShop.instance.catalog!.item(_env('ITEM', 'pull'))!,
            initialColor: _env('COLOR', '') == '' ? null : _env('COLOR', '')),
        'categories' => const _Categories(),
        'carnet' => const _Carnet(),
        'respirer' => const _Respirer(),
        'lecture' => const _Lecture(),
        'themes' => const ThemesPage(),
        'apercu' => ThemePreviewPage(
            landscape:
                LandscapeCatalog.loaded!.byId(_env('LIEU', 'montagnes'))),
        _ => const _Home(),
      },
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return ValueListenableBuilder(
      valueListenable: homeDecor,
      builder: (context, decor, _) => Scaffold(
        backgroundColor: decor.ground,
        body: Stack(
          children: [
            DailyGoalsHome(
              firstName: 'Antoine',
              bottomInset: 88.0 + padding.bottom,
              onOpenMission: (mission) async {
                for (var i = 0; i < mission.target; i++) {
                  unawaited(DailyMissions.instance.add(mission));
                }
              },
            ),
            Positioned(
              top: padding.top,
              left: 0.0,
              right: 0.0,
              child: HomeTopBar(
                streak: _streak,
                onSettings: () {},
              ),
            ),
            Positioned(
              left: 0.0,
              right: 0.0,
              bottom: 0.0,
              child: HomeNavBar(
                decor: decor,
                selected: HomeNavTab.home,
                onTap: (_) {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Lecture extends StatefulWidget {
  const _Lecture();

  @override
  State<_Lecture> createState() => _LectureState();
}

class _LectureState extends State<_Lecture> {
  final _nudge = LandscapeNudge();
  bool _fav = false;
  final _liked = <int>{};
  static const _texts = [
    ('Je suis en paix avec moi-même.', 'Trouver le calme'),
    ('Je mérite d’être aimé·e tel·le que je suis.', 'Amour de soi'),
    (
      'Chaque jour, je deviens une meilleure version de moi-même, avec douceur et patience.',
      'Confiance'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LectureTheme.instance,
      builder: (context, _) {
        final scene = LectureTheme.instance.scene!;
        return Scaffold(
          backgroundColor: scene.skyColors.first,
          body: Stack(
            children: [
              Positioned.fill(
                  child: LandscapeBackground(scene: scene, nudge: _nudge)),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    LectureHeader(
                      scene: scene,
                      favorites: _fav,
                      onFeed: (f) => setState(() => _fav = f),
                      onCategories: () {},
                      onSettings: () => openThemes(context),
                    ),
                    Expanded(
                      child: LectureFeed(
                        scene: scene,
                        nudge: _nudge,
                        count: _texts.length,
                        item: (i) => LectureItem(
                            text: _texts[i].$1,
                            label: _fav ? 'Mes favoris' : _texts[i].$2,
                            liked: _fav || _liked.contains(i)),
                        onLike: (i) => setState(() => _liked.contains(i)
                            ? _liked.remove(i)
                            : _liked.add(i)),
                        onChanged: (_) {},
                      ),
                    ),
                    HomeNavBar(
                      decor: homeDecor.value,
                      color: scene.bar,
                      selected: HomeNavTab.affirmations,
                      onTap: (_) {},
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Catégories : CATS=general,confiance PREMIUM=1 SCROLL=0
class _Categories extends StatefulWidget {
  const _Categories();

  @override
  State<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<_Categories> {
  late final Set<Category> _selected = {
    for (final c in _env('CATS', 'general').split(','))
      if (deserializeEnum<Category>(c) != null) deserializeEnum<Category>(c)!,
  };
  final bool _premium = _env('PREMIUM', '0') == '1';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3F8F70),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: CategoriesMosaic(
                initialScroll: double.parse(_env('SCROLL', '0')),
                selectedCount: _selected.length,
                showPremium: !_premium,
                onBack: () {},
                onPremium: () {},
                label: (card) => card.category == null
                    ? kFavoritesLabel
                    : categoryMetaFor(card.category)?.label ?? card.id,
                selected: (card) => _selected.contains(card.category),
                mark: (card) {
                  if (card.category == null) return MosaicMark.chevron;
                  final meta = categoryMetaFor(card.category)!;
                  if (meta.premium && !_premium) return MosaicMark.crown;
                  return _selected.contains(card.category)
                      ? MosaicMark.check
                      : MosaicMark.none;
                },
                onTapCard: (card) {
                  final c = card.category;
                  if (c == null) return;
                  setState(() {
                    if (!_selected.remove(c)) _selected.add(c);
                    if (_selected.isEmpty) _selected.add(c);
                  });
                },
              ),
            ),
            HomeNavBar(
              decor: homeDecor.value,
              selected: HomeNavTab.affirmations,
              onTap: (_) {},
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _setupCarnet() async {
  final catalog = await CarnetCatalog.load();
  // ignore: invalid_use_of_visible_for_testing_member
  CarnetPrefs.instance.debugSet(
    catalog,
    CarnetChoice(
      carnet: _env('CARNET', 'cobalt'),
      fond: _env('FOND', 'rose'),
      dorure: _env('DORURE', 'phil'),
      prenom: _env('PRENOM', 'Camille'),
      coverOffered: true,
    ),
  );
  // ignore: invalid_use_of_visible_for_testing_member
  CarnetView.debugStart = _env('START', 'cover');
  CarnetView.debugFlight = double.tryParse(_env('FLIGHT', ''));
  final now = DateTime.now();
  final count = int.parse(_env('PAGES', '12'));
  const samples = [
    (
      CarnetKind.manifestation,
      'un appartement lumineux, avec un balcon plein de plantes.',
      'libre et fière.',
      'visiter deux annonces samedi matin.'
    ),
    (CarnetKind.gratitude, 'le café avec Lina, le soleil du matin.', '', ''),
    (CarnetKind.affirmation, 'plus forte que mes peurs.', '', ''),
    (
      CarnetKind.ressenti,
      'J’ai eu peur de l’entretien, et j’y suis allée quand même.',
      '',
      ''
    ),
  ];
  final pages = [
    for (var i = 0; i < count; i++)
      CarnetPage(
        id: 'p$i',
        kind: samples[i % samples.length].$1,
        text: samples[i % samples.length].$2,
        feeling: samples[i % samples.length].$3,
        step: samples[i % samples.length].$4,
        createdAt: now.subtract(Duration(days: 2 + i * 3)),
        paper: i == 3 ? 'points' : 'uni',
        arrivedAt: i == 4 ? now : null,
        elements: i == 0
            ? const [
                CarnetElement(
                    id: 'e1',
                    type: CarnetElementType.sticker,
                    ref: 'herbier_eucalyptus',
                    x: _sx,
                    y: _sy,
                    rotation: _sr,
                    scale: _ss),
                CarnetElement(
                    id: 'e2',
                    type: CarnetElementType.photo,
                    ref: 'exemple_900x1000.jpg',
                    x: 216.0,
                    y: 311.0,
                    rotation: 0.04,
                    scale: 1.11,
                    order: 1,
                    ribbon: 0xFFFFD34D),
              ]
            : i == 3
                ? const [
                    CarnetElement(
                        id: 'f1',
                        type: CarnetElementType.papier,
                        ref: 'papier_dechire_1',
                        x: 115.5,
                        y: 237.0,
                        rotation: -0.01,
                        color: 0xFFD9CCFF,
                        text: 'fière de moi'),
                    CarnetElement(
                        id: 'f2',
                        type: CarnetElementType.sticker,
                        ref: 'herbier_lavande',
                        x: 271.5,
                        y: 260.5,
                        scale: 1.06,
                        order: 1),
                    CarnetElement(
                        id: 'f3',
                        type: CarnetElementType.photo,
                        ref: 'exemple_900x1000.jpg',
                        x: 273.0,
                        y: 423.5,
                        rotation: 0.05,
                        scale: 0.71,
                        order: 2,
                        ribbon: 0xFFB39CFF),
                    CarnetElement(
                        id: 'f4',
                        type: CarnetElementType.timbre,
                        ref: 'timbre_confiance',
                        x: 63.0,
                        y: 546.0,
                        rotation: -0.06,
                        scale: 1.05,
                        order: 3),
                  ]
                : const [],
      ),
  ];
  final store = MemoryCarnetStore(pages)
    ..debugPagesKept = count
    ..debugArrived = 1;
  CarnetStore.instance = store;
  CarnetPages.reset();
}

/// Respiration v2, écran de choix (sans Firebase).
class _Respirer extends StatefulWidget {
  const _Respirer();

  @override
  State<_Respirer> createState() => _RespirerState();
}

class _RespirerState extends State<_Respirer> {
  String _ex = _env('EX', 'coherence');
  int _min = int.parse(_env('MIN', '3'));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: _env('STAGE', '') == 'fin'
            ? RespirationEnd(
                catalog: RespirationCatalog.loaded!,
                exercise: RespirationCatalog.loaded!.exercises[_ex]!,
                onWrite: () {},
                onAgain: () {},
                onFinish: () {},
              )
            : _env('STAGE', '') == 'seance'
            ? RespirationSession(
                catalog: RespirationCatalog.loaded!,
                exercise: RespirationCatalog.loaded!.exercises[_ex]!,
                cycles: int.parse(_env('CYCLES', '2')),
                feedback: RespFeedback(),
                onFinished: () {},
                onStop: () {},
              )
            : RespirationChoice(
                catalog: RespirationCatalog.loaded!,
                exercise: _ex,
                minutes: _min,
                onExercise: (id) => setState(() => _ex = id),
                onMinutes: () =>
                    setState(() => _min = _min == 5 ? 1 : _min + 2),
                onStart: () {},
                navBar: HomeNavBar(
                  decor: homeDecor.value,
                  color: const Color(0x47140A28),
                  selected: HomeNavTab.breathe,
                  onTap: (_) {},
                ),
              ),
      );
}

const _sx = 86.0, _sy = 303.0, _sr = -0.13, _ss = 0.95;

/// Carnet de rêves, comme dans l'onglet « Je manifeste ».
class _Carnet extends StatelessWidget {
  const _Carnet();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([CarnetPrefs.instance, carnetHidesNav]),
      builder: (context, _) {
        final look = CarnetPrefs.instance.look!;
        return Scaffold(
          backgroundColor: look.fond.fond,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              const Positioned.fill(child: CarnetView()),
              if (!carnetHidesNav.value)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  child: HomeNavBar(
                    decor: homeDecor.value,
                    color: look.carnet.trancheEtBarre,
                    selected: HomeNavTab.manifest,
                    onTap: (_) {},
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
