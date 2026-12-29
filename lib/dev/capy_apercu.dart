// Développement uniquement : les écrans du capybara seuls, sans compte ni
// Firebase, pour les comparer aux captures de `docs/phil/app/captures/`.
//
// flutter run -t lib/dev/capy_apercu.dart
//
// Réglages dans Documents/capy.txt (lignes CLE=valeur), déposé dans le
// dossier de l'app sur le simulateur :
//   ECRAN=maison|mission|coffre|serie|serie_fete|serie_palier  DECOR=cabane
//   DONE=2  COINS=420  STREAK=6  RECORD=12  REPOS=1  FAIT=1 (aujourd'hui
//   compté)  JOURS=-1f;-2g (jours passés : fait ou repos)  PALIERS=3;7
//   NUIT=1  AUTO=1 (accomplit la mission suivante après 4 s)
//   WORN=tete=bonnet:rouge;cou=echar:bleu  ROOM=lit=litnuage:rose
//   ECRAN=affirmations  THEME=mer  MODE=nuit  FAV=1  AIMEES=0;2  MISSION=likes
//   ECRAN=respirer|seance|bravoresp  RYTHME=coherence  MIN=3  T=4.2 (séance
//   figée à cet instant)  PAUSE=1  GLISSEX=300,400,100@3000
//   ECRAN=carnet  START=cover|couverture|sommaire|edit:manifestation|read:0|
//   arrive:0|lessons|pages  CARNET=cobalt  FOND=rose  DORURE=phil  PAGES=12
//   ECRAN=reglages|profil|pratiquejour|notifs|widgets|tutow|avis|paywall|
//   paywall_retour|finessai|merciprem  BLOQUE=1 (fin d'essai sans sortie)
import 'dart:async';
import 'dart:io';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/main.dart' as app;
import '/auth/firebase_auth/firebase_user_provider.dart';
import '/flutter_flow/nav/nav.dart' show AppStateNotifier;
import '/inscription/inscription_widget.dart';
import '/inscription/onboarding_steps.dart';
import '/swipe_page/swipe_page_widget.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/daily_missions.dart';
import '/backend/firebase/firebase_config.dart';
import '/components/capy/premium.dart';
import '/components/capy/reglages.dart';
import '/components/feedback_prompt.dart';
import '/components/onboarding_paywall.dart';
import '/notifpage/notifpage_widget.dart';
import '/pages/widget_tutorial/widget_tutorial_widget.dart';
import '/pages/widgets_page/widgets_page_widget.dart';
import '/backend/phil_coins.dart';
import '/backend/phil_serie.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/capy/boutique.dart';
import '/components/capy/affirmations.dart';
import '/backend/schema/enums/enums.dart';
import '/components/capy/capy_donnees.dart';
import '/components/capy/categories.dart';
import '/components/capy/themes.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/maison.dart';
import '/components/capy/mission_faite.dart';
import '/components/capy/phil.dart';
import '/carnet/carnet_model.dart';
import '/carnet/carnet_store.dart';
import '/carnet/carnet_theme.dart';
import '/carnet/carnet_view.dart';
import '/components/capy/respirer.dart';
import '/respiration/respiration_catalog.dart';
import '/respiration/respiration_choice.dart' show rhythmOf;
import '/respiration/respiration_feedback.dart';
import '/components/capy/serie.dart';
import '/lecture/paysages.dart';

Map<String, String> _file = {};

Future<void> _readFile() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    _file = {
      for (final line in File('${dir.path}/capy.txt').readAsLinesSync())
        if (line.contains('='))
          line.substring(0, line.indexOf('=')).trim():
              line.substring(line.indexOf('=') + 1).trim(),
    };
  } catch (_) {}
}

String _env(String name, String fallback) => _file[name] ?? fallback;

Future<void> _accomplit(DailyMission m) async {
  for (var i = 0; i < m.target; i++) {
    await DailyMissions.instance.add(m);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _readFile();
  if (_env('ECRAN', '') == 'app') {
    // ECRAN=app : la vraie app (lib/main.dart), avec les touchers simulés
    // (TAPS, GLISSEX, GLISSEY, TIENS, ECRIT). NEUF=1 : repart de zéro
    // (déconnexion, préférences du téléphone vidées).
    if (_env('NEUF', '0') == '1') {
      await initFirebase();
      await FirebaseAuth.instance.signOut();
      await (await SharedPreferences.getInstance()).clear();
    }
    // VIDE=1 : vide seulement les préférences du téléphone (missions du
    // jour, première visite), sans changer de compte.
    if (_env('VIDE', '0') == '1') {
      await (await SharedPreferences.getInstance()).clear();
    }
    // ETAPE=paywall : l'onboarding s'ouvre sur cette étape.
    final etape = _env('ETAPE', '');
    InscriptionWidget.apercuEtape = int.tryParse(etape) ??
        OnboardingStep.values.asNameMap()[etape]?.index ??
        0;
    _gestes();
    return app.main();
  }
  final prefs = await SharedPreferences.getInstance();
  final vue = _env('VISITE', '0') == '1';
  await prefs.clear();
  if (!vue) await prefs.setBool('capy_vue_maison', true);
  // Pas de demande d'avis dans l'aperçu.
  await prefs.setBool('store_review_requested', true);
  await prefs.setBool('feedback_done', true);
  await Future.wait(
      [PhilFichiers.charge(), PhilApp.charge(), PhilSons.charge()]);
  await DailyMissions.instance.load();
  await PhilCoins.instance.load();
  final done = int.parse(_env('DONE', '2'));
  for (final mission in kDailyMissions.take(done)) {
    await _accomplit(mission);
  }
  await Future<void>.delayed(const Duration(milliseconds: 200));
  // Les missions du démarrage sont déjà annoncées.
  for (final m in DailyMission.values) {
    PhilCoins.instance.release(m.name);
  }
  DailyMissions.instance.pending.clear();
  // ignore: invalid_use_of_visible_for_testing_member
  PhilCoins.instance.debugSetBalance(int.parse(_env('COINS', '420')));
  if (_env('NUIT', '') != '') maisonForceNuit.value = _env('NUIT', '0') == '1';
  await PhilShop.instance.load();
  Map<String, String> pairs(String v) => {
        for (final e in v.split(';'))
          if (e.contains('=')) e.split('=').first: e.split('=').last,
      };
  // ignore: invalid_use_of_visible_for_testing_member
  PhilShop.instance.debugSetState(ShopState(
    // ACQUIS=chapeau:bonnet;lieu:plage;monstera:corail
    owned: {
      for (final a in _env('ACQUIS', '').split(';'))
        if (a.isNotEmpty) a,
    },
    worn: pairs(_env('WORN', '')),
    room: pairs(_env('ROOM', '')),
    lieu: _env('DECOR', 'cabane'),
  ));
  await loadHomeDecor();
  homeShopUnseen.value = true;
  // Affirmations : THEME=collines|mer…  MODE=jour|nuit  FAV=1 (onglet
  // Favoris)  AIMEES=0;3 (rangs déjà aimés)  MISSION=likes
  await LandscapeCatalog.load();
  // ignore: invalid_use_of_visible_for_testing_member
  LectureTheme.instance.debugSet(
      _env('THEME', 'collines'), LandscapeMode.byName(_env('MODE', 'jour')));
  // La série : STREAK jours, dernier jour hier (ou aujourd'hui avec FAIT=1).
  final auj = jourDe(DateTime.now());
  final fait = _env('FAIT', '0') == '1';
  final serie = int.parse(_env('STREAK', '6'));
  final repos = int.parse(_env('REPOS', '1'));
  // ignore: invalid_use_of_visible_for_testing_member
  PhilSerie.instance.debugSetEtat(SerieEtat(
    serie: serie,
    record: int.parse(_env('RECORD', '12')),
    dernier: fait ? auj : auj.subtract(const Duration(days: 1)),
    reposAchetes: repos - kReposDepart,
    paliers: {
      for (final p in _env('PALIERS', '').split(';'))
        if (int.tryParse(p) case final n?) n,
    },
    jours: {
      if (fait) cleJour(auj): JourSerie.fait,
      for (final j in _env('JOURS', '').split(';'))
        if (RegExp(r'^(-?\d+)([fg])$').firstMatch(j.trim()) case final m?)
          cleJour(auj.add(Duration(days: int.parse(m[1]!)))):
              m[2] == 'g' ? JourSerie.repos : JourSerie.fait,
    },
  ));
  if (_env('ECRAN', '') == 'carnet') await _setupCarnet();
  if (_env('ECRAN', '') == 'onb') {
    // L'onboarding entier, avec un compte anonyme de test (comme
    // `flutter run --dart-define=ONBOARDING_STEP=…`).
    //   ETAPE=greeting (nom ou numéro de l'étape)  DECONNEXION=1 (nouveau
    //   compte)  ECRIT=camille@3000  TIENS=195,300,3300@2000 (appui long)
    await initFirebase();
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
    if (_env('DECONNEXION', '0') == '1') {
      await FirebaseAuth.instance.signOut();
    }
    philOFirebaseUserStream()
        .listen((user) => AppStateNotifier.instance.update(user));
    jwtTokenStream.listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final etape = _env('ETAPE', '');
    InscriptionWidget.apercuEtape = int.tryParse(etape) ??
        OnboardingStep.values.asNameMap()[etape]?.index ??
        0;
    // ANDROID=1 : la fin de l'onboarding d'Android, vue sur un iPhone.
    InscriptionWidget.apercuAndroid = _env('ANDROID', '0') == '1';
    _gestes();
    runApp(const _Onb());
    return;
  }
  if (_reglages.contains(_env('ECRAN', ''))) {
    // Ces écrans notent leur passage : Firebase démarre, sans compte et
    // sans rien envoyer.
    try {
      await initFirebase();
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
    } catch (_) {}
  }
  runApp(const _App());
}

const _reglages = {
  'reglages',
  'profil',
  'pratiquejour',
  'notifs',
  'widgets',
  'tutow',
  'avis',
  'paywall',
  'paywall_retour',
  'finessai',
  'merciprem',
};

const _sx = 86.0, _sy = 303.0, _sr = -0.13, _ss = 0.95;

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

final _routesOnb = GoRouter(
  routes: [
    GoRoute(
      name: InscriptionWidget.routeName,
      path: '/',
      builder: (context, state) => const InscriptionWidget(),
    ),
    GoRoute(
      name: SwipePageWidget.routeName,
      path: SwipePageWidget.routePath,
      builder: (context, state) => const ColoredBox(
        color: Color(0xFFC6EEF4),
        child: Center(
          child: Text('APP', style: TextStyle(fontSize: 40.0)),
        ),
      ),
    ),
  ],
);

class _Onb extends StatelessWidget {
  const _Onb();

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: _cadreTaille,
        routerConfig: _routesOnb,
      );
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: _cadreTaille,
        home: _env('ECRAN', 'maison') == 'popupjour'
            ? const _PopupJour()
            : _env('ECRAN', 'maison').startsWith('affirmations')
                ? const _Lecture()
                : const {'respirer', 'seance', 'bravoresp'}
                        .contains(_env('ECRAN', 'maison'))
                    ? const _Respirer()
                    : _env('ECRAN', 'maison') == 'carnet'
                        ? const _Carnet()
                        : _reglages.contains(_env('ECRAN', 'maison'))
                            ? const _Reglages()
                            : const _Accueil(),
      );
}

/// ECRAN=popupjour : la pop-up du premier lancement de la journée.
class _PopupJour extends StatefulWidget {
  const _PopupJour();

  @override
  State<_PopupJour> createState() => _PopupJourState();
}

class _PopupJourState extends State<_PopupJour> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => capyDemande(
          context,
          image: capyImg('visage_content'),
          titre: 'Ta séance est prête',
          texte: 'Deux minutes d’affirmations positives pour reprendre '
              'le contrôle de tes pensées.',
          oui: 'C’est parti\u00a0!',
          non: 'Plus tard',
        ));
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF3F8F86));
}

// TAILLE=375x667 (HAUT=20 BAS=0) : un autre écran simulé, calé en haut à
// gauche (réduit s'il dépasse).
Widget _cadreTaille(BuildContext context, Widget? child) {
  {
    {
      final t = _env('TAILLE', '').split('x');
      if (t.length != 2) return child!;
      final taille = Size(double.parse(t[0]), double.parse(t[1]));
      final marges = EdgeInsets.only(
          top: double.parse(_env('HAUT', '20')),
          bottom: double.parse(_env('BAS', '0')));
      return ColoredBox(
        color: Colors.black,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: taille,
            child: MediaQuery(
              // TEXTE=1.3 : le texte agrandi dans les réglages du téléphone.
              data: MediaQuery.of(context).copyWith(
                  size: taille,
                  padding: marges,
                  viewPadding: marges,
                  textScaler:
                      TextScaler.linear(double.parse(_env('TEXTE', '1')))),
              child: ClipRect(child: child),
            ),
          ),
        ),
      );
    }
  }
}

class _Accueil extends StatefulWidget {
  const _Accueil();

  @override
  State<_Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<_Accueil> {
  @override
  void initState() {
    super.initState();
    final ecran = _env('ECRAN', 'maison');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (ecran == 'mission') {
        final m = kDailyMissions
            .where((m) => !DailyMissions.instance.isDone(m))
            .firstOrNull;
        if (m != null) await _accomplit(m);
        if (mounted) await annonceMissions(context);
      } else if (ecran == 'coffre') {
        await showCoffre(context);
      } else if (ecran == 'serie') {
        await showSerie(context);
      } else if (ecran == 'serie_fete') {
        // Comme après la première mission du jour.
        final e = PhilSerie.instance.etat;
        final apres = e.avance(DateTime.now()) ?? e;
        // ignore: invalid_use_of_visible_for_testing_member
        PhilSerie.instance.debugSetEtat(apres, aFeter: e.serie);
        await feteSerieDuJour(context);
      } else if (ecran == 'boutique') {
        // ONGLET=m (Maison)  PREMIUM=1
        await _boutique(maison: _env('ONGLET', 'v') == 'm');
      } else if (ecran == 'essayage') {
        // A=v:chapeau:bonnet | t:hiver | m:monstera
        final a = _env('A', 't:hiver').split(':');
        final arrivee = await Navigator.of(context).push(capyRoute(
          (_) => switch (a[0]) {
            't' => CapyEssayage.tenue(CapyCatalogue.tenue(a[1])!),
            'm' => CapyEssayageMeuble(PhilShop.instance.catalog!.item(a[1])!),
            _ => CapyEssayage.article(CapyCatalogue.article(a[1], a[2])!),
          },
        ));
        if (arrivee is MaisonArrivee) arriveeMaison.value = arrivee;
      } else if (ecran == 'categories') {
        // PREMIUM=1  CATS=general;calme
        var premium = _env('PREMIUM', '0') == '1';
        final fin = await Navigator.of(context).push(capyRoute(
          (_) => CapyCategories(
            choisies: {
              for (final c in _env('CATS', 'general').split(';'))
                Category.values.firstWhere((v) => v.name == c),
            },
            premium: () => premium,
            onChange: (_) {},
            onPremium: () async {
              _note('Premium');
              premium = true;
            },
          ),
          venue: CapyVenue.bas,
        ));
        _note('$fin');
      } else if (ecran == 'themes' || ecran == 'theme_apercu') {
        var premium = _env('PREMIUM', '0') == '1';
        if (ecran == 'theme_apercu') {
          await Navigator.of(context).push(capyRoute(
              (_) => CapyThemeApercu(
                  lieu: LandscapeCatalog.loaded!.byId(_env('LIEU', 'mer'))),
              venue: CapyVenue.bas));
          return;
        }
        await Navigator.of(context).push(capyRoute(
          (_) => CapyThemes(
            premium: () => premium,
            onPremium: () async {
              _note('Premium');
              premium = true;
            },
          ),
          venue: CapyVenue.bas,
        ));
      } else if (ecran == 'serie_palier') {
        final p = PhilApp.paliers
            .firstWhere((p) => p.jours == int.parse(_env('PALIER', '7')));
        await showPalierFete(context, p);
      }
    });
    // TAPS=350,605@3500;195,700@5000 : touchers simulés (points, puis ms).
    for (final t in _env('TAPS', '').split(';')) {
      final m = RegExp(r'^([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
      if (m == null) continue;
      final p = Offset(double.parse(m[1]!), double.parse(m[2]!));
      Future.delayed(Duration(milliseconds: int.parse(m[3]!)), () async {
        GestureBinding.instance
            .handlePointerEvent(PointerDownEvent(position: p, pointer: 90));
        await Future<void>.delayed(const Duration(milliseconds: 60));
        GestureBinding.instance
            .handlePointerEvent(PointerUpEvent(position: p, pointer: 90));
      });
    }
    // GLISSE=195,700,200@3000 : un doigt glisse de y=700 à y=200 (points).
    for (final t in _env('GLISSE', '').split(';')) {
      final m =
          RegExp(r'^([\d.]+),([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
      if (m == null) continue;
      final x = double.parse(m[1]!);
      final y1 = double.parse(m[2]!), y2 = double.parse(m[3]!);
      Future.delayed(Duration(milliseconds: int.parse(m[4]!)), () async {
        final b = GestureBinding.instance;
        b.handlePointerEvent(
            PointerDownEvent(position: Offset(x, y1), pointer: 91));
        for (var i = 1; i <= 12; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 16));
          b.handlePointerEvent(PointerMoveEvent(
              position: Offset(x, y1 + (y2 - y1) * i / 12),
              delta: Offset(0.0, (y2 - y1) / 12),
              pointer: 91));
        }
        await Future<void>.delayed(const Duration(milliseconds: 120));
        b.handlePointerEvent(
            PointerUpEvent(position: Offset(x, y2), pointer: 91));
      });
    }
    if (_env('AUTO', '0') == '1') {
      Future.delayed(const Duration(seconds: 4), () async {
        final next = kDailyMissions
            .where((m) => !DailyMissions.instance.isDone(m))
            .firstOrNull;
        if (next == null || !mounted) return;
        await _accomplit(next);
        if (mounted) await annonceMissions(context);
      });
    }
  }

  void _note(String t) => capyToast(context, t);

  Future<void> _boutique({bool maison = false}) async {
    var premium = _env('PREMIUM', '0') == '1';
    await ouvreBoutique(
      context,
      maison: maison,
      premium: () => premium,
      onPremium: () async {
        _note('Premium');
        premium = true;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HomeDecor>(
      valueListenable: homeDecor,
      builder: (context, decor, _) => Scaffold(
        backgroundColor: decor.ground,
        body: Stack(
          children: [
            PhilMaison(
              onOpenMission: (m) async {
                await _accomplit(m);
                if (context.mounted) await annonceMissions(context);
              },
              onOnglet: (t) => _note('Onglet ${t.name}'),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top,
              left: 0.0,
              right: 0.0,
              child: ListenableBuilder(
                listenable: PhilSerie.instance,
                builder: (context, _) => HomeTopBar(
                  streak: PhilSerie.instance.montree,
                  onSettings: () => maisonForceNuit.value =
                      !(maisonForceNuit.value ?? estNuitChezPhil),
                  onStreak: () => showSerie(context),
                  onCoins: _boutique,
                ),
              ),
            ),
            Positioned(
              left: 0.0,
              right: 0.0,
              bottom: 0.0,
              child: ValueListenableBuilder<bool?>(
                valueListenable: maisonForceNuit,
                builder: (context, _, __) => HomeNavBar(
                  decor: decor,
                  selected: HomeNavTab.home,
                  color: estNuitChezPhil ? kHomeNightBlock : null,
                  onTap: (t) => t == HomeNavTab.shop
                      ? _boutique()
                      : _note('Onglet ${t.name}'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Les affirmations, avec les phrases du prototype.
class _Lecture extends StatefulWidget {
  const _Lecture();

  @override
  State<_Lecture> createState() => _LectureState();
}

class _LectureState extends State<_Lecture> {
  late bool _fav = _env('FAV', '0') == '1';
  late final List<String> _phrases = () {
    final toutes = [
      for (final t in ((PhilApp.j['affirmations_du_prototype']
              as Map?)?['general'] as List? ??
          const []))
        accordCapy(t as String),
    ];
    // Celle des captures en premier.
    final i = toutes.indexWhere((t) => t.startsWith('Je choisis'));
    if (i > 0) toutes.insert(0, toutes.removeAt(i));
    return toutes;
  }();
  late final Set<String> _aimees = {
    for (final r in _env('AIMEES', '').split(';'))
      if (int.tryParse(r) case final i? when i < _phrases.length) _phrases[i],
  };

  DailyMission? get _mission => DailyMission.values
      .where((m) => m.name == _env('MISSION', ''))
      .firstOrNull;

  @override
  void initState() {
    super.initState();
    LectureTheme.instance.addListener(_change);
    for (final t in _env('TAPS', '').split(';')) {
      final m = RegExp(r'^([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
      if (m == null) continue;
      final p = Offset(double.parse(m[1]!), double.parse(m[2]!));
      Future.delayed(Duration(milliseconds: int.parse(m[3]!)), () async {
        GestureBinding.instance
            .handlePointerEvent(PointerDownEvent(position: p, pointer: 90));
        await Future<void>.delayed(const Duration(milliseconds: 60));
        GestureBinding.instance
            .handlePointerEvent(PointerUpEvent(position: p, pointer: 90));
      });
    }
    for (final t in _env('GLISSE', '').split(';')) {
      final m =
          RegExp(r'^([\d.]+),([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
      if (m == null) continue;
      final x = double.parse(m[1]!);
      final y1 = double.parse(m[2]!), y2 = double.parse(m[3]!);
      Future.delayed(Duration(milliseconds: int.parse(m[4]!)), () async {
        final b = GestureBinding.instance;
        b.handlePointerEvent(
            PointerDownEvent(position: Offset(x, y1), pointer: 91));
        for (var i = 1; i <= 8; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 16));
          b.handlePointerEvent(PointerMoveEvent(
              position: Offset(x, y1 + (y2 - y1) * i / 8),
              delta: Offset(0.0, (y2 - y1) / 8),
              pointer: 91));
        }
        if (_env('TENIR', '0') == '1') return;
        b.handlePointerEvent(
            PointerUpEvent(position: Offset(x, y2), pointer: 91));
      });
    }
  }

  void _change() => setState(() {});

  @override
  void dispose() {
    LectureTheme.instance.removeListener(_change);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = LectureTheme.instance;
    final scene = theme.scene!;
    final liste = _fav ? _aimees.toList().reversed.toList() : _phrases;
    return Scaffold(
      backgroundColor: scene.bar,
      body: Stack(
        children: [
          Positioned.fill(
            child: CapyLecture(
              scene: scene,
              eau: theme.id == 'mer' || theme.id == 'lac',
              favoris: _fav,
              onFil: (f) => setState(() => _fav = f),
              onCategories: () => capyToast(context, 'Catégories'),
              // ignore: invalid_use_of_visible_for_testing_member
              onThemes: () => theme.debugSet(theme.id,
                  theme.night ? LandscapeMode.jour : LandscapeMode.nuit),
              count: liste.length,
              item: (i) => CapyAffirmation(
                texte: liste[i],
                etiquette: _fav ? 'Mes favoris' : 'Généralités',
                aimee: _aimees.contains(liste[i]),
              ),
              onLike: (i) => setState(() {
                final t = liste[i];
                if (!_aimees.remove(t)) {
                  _aimees.add(t);
                  final m = _mission;
                  if (m != null) unawaited(DailyMissions.instance.add(m));
                }
              }),
              onChanged: (_) {},
              mission: _mission,
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 0.0,
            child: HomeNavBar(
              decor: homeDecor.value,
              selected: HomeNavTab.affirmations,
              color: scene.bar,
              onTap: (t) => capyToast(context, 'Onglet ${t.name}'),
            ),
          ),
        ],
      ),
    );
  }
}

/// La respiration, sans compte : le choix, la séance, l'après.
class _Respirer extends StatefulWidget {
  const _Respirer();

  @override
  State<_Respirer> createState() => _RespirerState();
}

class _RespirerState extends State<_Respirer> {
  RespirationCatalog? _cat;
  String _ecran = _env('ECRAN', 'respirer');
  String _id = _env('RYTHME', 'coherence');
  int _min = int.parse(_env('MIN', '1'));
  final _feedback = RespFeedback();

  // CYCLES=1 : une séance d'une seule respiration.
  int get _cycles =>
      int.tryParse(_env('CYCLES', '')) ??
      (_min * 60 / rhythmOf(_id).cycleSeconds).round().clamp(1, 999);

  @override
  void initState() {
    super.initState();
    CapySeance.debugTemps = double.tryParse(_env('T', ''));
    CapySeance.debugPause = _env('PAUSE', '0') == '1';
    RespirationCatalog.load().then((c) {
      if (mounted) setState(() => _cat = c);
    });
    _gestes();
  }

  @override
  Widget build(BuildContext context) {
    final cat = _cat;
    if (cat == null) return const ColoredBox(color: Color(0xFFC6EEF4));
    final ex = cat.exercises[_id]!;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (_ecran) {
        'seance' => CapySeance(
            key: const ValueKey('seance'),
            exercice: ex,
            cycles: _cycles,
            feedback: _feedback,
            onFinie: () => setState(() => _ecran = 'bravoresp'),
            onArret: () => setState(() => _ecran = 'respirer'),
          ),
        'bravoresp' => CapyBravoResp(
            key: const ValueKey('bravo'),
            titre: ex.title,
            minutes: _min,
            respirations: _cycles,
            onTermine: (r) async {
              if (r == 2) {
                final encore = await capyDemande(
                  context,
                  titre: 'On recommence\u00a0?',
                  texte:
                      'Une minute de plus peut vraiment aider. Rien ne presse.',
                  oui: 'Encore une minute',
                  non: 'Pas maintenant',
                );
                if (encore && mounted) {
                  setState(() {
                    _id = 'sigh';
                    _min = 1;
                    _ecran = 'seance';
                  });
                  return;
                }
              }
              if (mounted) setState(() => _ecran = 'respirer');
            },
          ),
        _ => CapyRespirer(
            key: const ValueKey('choix'),
            catalogue: cat,
            exercice: _id,
            minutes: _min,
            onExercice: (id) => setState(() => _id = id),
            onMinutes: () =>
                setState(() => _min = const {1: 3, 3: 5, 5: 1}[_min] ?? 3),
            onCommence: () => setState(() => _ecran = 'seance'),
            navBar: HomeNavBar(
              decor: homeDecor.value,
              selected: HomeNavTab.breathe,
              color: const Color(0x47140A28),
              onTap: (_) {},
            ),
          ),
      },
    );
  }
}

/// Le carnet de rêves, comme dans l'onglet « Manifester ».
class _Carnet extends StatefulWidget {
  const _Carnet();

  @override
  State<_Carnet> createState() => _CarnetState();
}

class _CarnetState extends State<_Carnet> {
  @override
  void initState() {
    super.initState();
    _gestes();
  }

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

/// Les réglages, les widgets et Premium.
class _Reglages extends StatefulWidget {
  const _Reglages();

  @override
  State<_Reglages> createState() => _ReglagesState();
}

class _ReglagesState extends State<_Reglages> {
  @override
  void initState() {
    super.initState();
    _gestes();
    if (_env('ECRAN', '') == 'avis') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        FeedbackPrompt.show(context, source: 'profile');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Future<bool> achat(String id) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return true;
    }

    final liens = PaywallLinks(
      onRestore: () => capyToast(context, 'Restaurer'),
      onTerms: () => capyToast(context, 'CGU'),
      onPrivacy: () => capyToast(context, 'Confidentialité'),
    );
    final bloque = _env('BLOQUE', '0') == '1';
    return switch (_env('ECRAN', '')) {
      'profil' => const ProfilEcran(),
      'pratiquejour' => const PratiqueDuJourEcran(),
      'notifs' => const NotifpageWidget(),
      'widgets' => const WidgetsPageWidget(),
      'tutow' => const WidgetTutorialWidget(),
      'paywall' => CapyPaywall(onPurchase: achat, links: liens),
      'paywall_retour' =>
        CapyPaywall(onPurchase: achat, links: liens, lapsed: true),
      'finessai' => CapyFinEssai(
          trialEnded: true,
          locked: bloque,
          onPurchase: achat,
          links: liens,
        ),
      'merciprem' => const MerciPremium(),
      'avis' =>
        const ColoredBox(color: Color(0xFFC6EEF4), child: SizedBox.expand()),
      _ => const ReglagesEcran(),
    };
  }
}

/// TAPS=350,605@3500;195,700@5000 : touchers simulés (points, puis ms).
/// GLISSEX=300,400,100@3000 : un doigt glisse de x=300 à x=100, à y=400.
void _gestes() {
  for (final t in _env('TAPS', '').split(';')) {
    final m = RegExp(r'^([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
    if (m == null) continue;
    final p = Offset(double.parse(m[1]!), double.parse(m[2]!));
    Future.delayed(Duration(milliseconds: int.parse(m[3]!)), () async {
      if (_env('DBGHIT', '0') == '1') {
        final r = HitTestResult();
        // ignore: deprecated_member_use
        WidgetsBinding.instance.hitTest(r, p);
        debugPrint(
            'DBGHIT $p : ${r.path.take(14).map((e) => e.target.runtimeType).join(' > ')}');
      }
      GestureBinding.instance
          .handlePointerEvent(PointerDownEvent(position: p, pointer: 90));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      GestureBinding.instance
          .handlePointerEvent(PointerUpEvent(position: p, pointer: 90));
    });
  }
  // TIENS=195,300,3300@2000 : un doigt reste posé 3,3 s.
  for (final t in _env('TIENS', '').split(';')) {
    final m = RegExp(r'^([\d.]+),([\d.]+),(\d+)@(\d+)$').firstMatch(t.trim());
    if (m == null) continue;
    final p = Offset(double.parse(m[1]!), double.parse(m[2]!));
    Future.delayed(Duration(milliseconds: int.parse(m[4]!)), () async {
      GestureBinding.instance
          .handlePointerEvent(PointerDownEvent(position: p, pointer: 93));
      await Future<void>.delayed(Duration(milliseconds: int.parse(m[3]!)));
      GestureBinding.instance
          .handlePointerEvent(PointerUpEvent(position: p, pointer: 93));
    });
  }
  // ECRIT=camille@3000 : le texte arrive dans le champ qui a le clavier.
  for (final t in _env('ECRIT', '').split(';')) {
    final m = RegExp(r'^(.*)@(\d+)$').firstMatch(t.trim());
    if (m == null) continue;
    final texte = m[1]!;
    Future.delayed(Duration(milliseconds: int.parse(m[2]!)), () {
      ServicesBinding.instance.channelBuffers.push(
        'flutter/textinput',
        const JSONMethodCodec().encodeMethodCall(
          MethodCall('TextInputClient.updateEditingState', [
            -1,
            {
              'text': texte,
              'selectionBase': texte.length,
              'selectionExtent': texte.length,
              'composingBase': -1,
              'composingExtent': -1,
            },
          ]),
        ),
        (_) {},
      );
    });
  }
  // GLISSEX=300,400,100@3000 : un doigt glisse de x=300 à x=100, à y=400.
  for (final t in _env('GLISSEX', '').split(';')) {
    final m =
        RegExp(r'^([\d.]+),([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
    if (m == null) continue;
    final x1 = double.parse(m[1]!), x2 = double.parse(m[3]!);
    final y = double.parse(m[2]!);
    Future.delayed(Duration(milliseconds: int.parse(m[4]!)), () async {
      final b = GestureBinding.instance;
      b.handlePointerEvent(
          PointerDownEvent(position: Offset(x1, y), pointer: 91));
      for (var i = 1; i <= 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        b.handlePointerEvent(PointerMoveEvent(
            position: Offset(x1 + (x2 - x1) * i / 12, y),
            delta: Offset((x2 - x1) / 12, 0.0),
            pointer: 91));
      }
      b.handlePointerEvent(
          PointerUpEvent(position: Offset(x2, y), pointer: 91));
    });
  }
  // GLISSEY=195,700,200@3000 : un doigt glisse de y=700 à y=200, à x=195.
  for (final t in _env('GLISSEY', '').split(';')) {
    final m =
        RegExp(r'^([\d.]+),([\d.]+),([\d.]+)@(\d+)$').firstMatch(t.trim());
    if (m == null) continue;
    final y1 = double.parse(m[2]!), y2 = double.parse(m[3]!);
    final x = double.parse(m[1]!);
    Future.delayed(Duration(milliseconds: int.parse(m[4]!)), () async {
      final b = GestureBinding.instance;
      b.handlePointerEvent(
          PointerDownEvent(position: Offset(x, y1), pointer: 92));
      for (var i = 1; i <= 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        b.handlePointerEvent(PointerMoveEvent(
            position: Offset(x, y1 + (y2 - y1) * i / 12),
            delta: Offset(0.0, (y2 - y1) / 12),
            pointer: 92));
      }
      await Future<void>.delayed(const Duration(milliseconds: 120));
      b.handlePointerEvent(
          PointerUpEvent(position: Offset(x, y2), pointer: 92));
    });
  }
}
