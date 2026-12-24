// Développement uniquement : l'accueil v2 seul, sans compte ni Firebase,
// pour le comparer aux captures de `docs/phil/accueil/reference/`.
//
// flutter run -t lib/dev/accueil_v2_preview.dart \
//   --dart-define=DECOR=cabane --dart-define=DONE=0 --dart-define=COINS=120
//
// Toucher une mission l'accomplit (jauge, pièces, saut, nouvelle humeur).
import 'dart:async';
import 'dart:io';

import '/backend/daily_missions.dart';
import '/backend/phil_coins.dart';
import '/backend/phil_shop.dart';
import '/boutique/boutique_page.dart';
import '/components/accueil_v2/daily_goals_home_v2.dart';
import '/components/accueil_v2/home_chrome_v2.dart';
import '/components/accueil_v2/phil_rig.dart';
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
