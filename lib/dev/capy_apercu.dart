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
import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/daily_missions.dart';
import '/backend/phil_coins.dart';
import '/backend/phil_serie.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/capy/capy_donnees.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/maison.dart';
import '/components/capy/mission_faite.dart';
import '/components/capy/phil.dart';
import '/components/capy/serie.dart';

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
  homeDecor.value =
      HomeDecor.values.firstWhere((d) => d.name == _env('DECOR', 'cabane'));
  if (_env('NUIT', '') != '') maisonForceNuit.value = _env('NUIT', '0') == '1';
  await PhilShop.instance.load();
  Map<String, String> pairs(String v) => {
        for (final e in v.split(';'))
          if (e.contains('=')) e.split('=').first: e.split('=').last,
      };
  // ignore: invalid_use_of_visible_for_testing_member
  PhilShop.instance.debugSetState(ShopState(
    worn: pairs(_env('WORN', '')),
    room: pairs(_env('ROOM', '')),
  ));
  homeShopUnseen.value = true;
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
  runApp(const _App());
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // TAILLE=375x667 (HAUT=20 BAS=0) : un autre écran simulé, calé en
        // haut à gauche (réduit s'il dépasse).
        builder: (context, child) {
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
                  data: MediaQuery.of(context).copyWith(
                      size: taille, padding: marges, viewPadding: marges),
                  child: ClipRect(child: child),
                ),
              ),
            ),
          );
        },
        home: const _Accueil(),
      );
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
                  onCoins: () => _note('Boutique'),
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
                  onTap: (t) => _note('Onglet ${t.name}'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
