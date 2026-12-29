import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import '/auth/firebase_auth/auth_util.dart';
import '/backend/schema/users_record.dart';
import '/components/accueil_v2/phil_rig.dart' show PhilAssetImages;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Paysages de la lecture (docs/phil/lecture/FICHE.md) : 8 lieux, chacun en
/// jour et en nuit, lus dans `assets/jsons/phil_paysages.json`.

const _dir = 'assets/images/lecture';

/// Lieu gratuit ; les autres viennent avec l'abonnement.
const kFreeLandscape = 'collines';

/// Repère des calques : 390 × 844.
const kLandscapeSize = Size(390.0, 844.0);

/// Ordre des calques, de l'arrière vers l'avant (après le ciel).
const _layerOrder = [
  'etoiles', 'halo', 'fond', 'reflets', //
  'plan1', 'plan1_sapins', 'plan2', 'plan2_sapins', 'plan3', 'plan3_sapins',
  'plan4', 'plan4_sapins', 'plan5', 'plan5_sapins',
];

@immutable
class LandscapeLayer {
  const LandscapeLayer(this.name, this.image, this.rect);

  final String name;
  final String image;
  final Rect rect;

  /// Numéro du plan (1 à 5), 0 sinon.
  int get plan {
    final m = RegExp(r'^plan(\d)').firstMatch(name);
    return m == null ? 0 : int.parse(m.group(1)!);
  }

  bool get sapins => name.endsWith('_sapins');
}

/// Une scène : un lieu, de jour ou de nuit.
@immutable
class LandscapeScene {
  const LandscapeScene({
    required this.skyStops,
    required this.skyColors,
    required this.skyHeight,
    required this.text,
    required this.bar,
    required this.layers,
    required this.vignette,
    required this.night,
    this.philCenterX,
    this.philFeet,
    this.philWidth,
  });

  final List<double> skyStops;
  final List<Color> skyColors;
  final double skyHeight;

  /// Couleur du texte et de la barre de navigation.
  final Color text;
  final Color bar;
  final List<LandscapeLayer> layers;
  final String vignette;
  final bool night;

  /// Petit Phil' (Vallée, Montagnes de nuit), entre `plan3` et `plan4`.
  final double? philCenterX;
  final double? philFeet;
  final double? philWidth;

  bool get hasPhil => philCenterX != null;

  Iterable<String> get assets => [
        for (final l in layers) l.image,
        if (hasPhil) '$_dir/phil_mini.webp',
      ];
}

@immutable
class Landscape {
  const Landscape(this.id, this.nom, this.day, this.night);

  final String id;
  final String nom;
  final LandscapeScene day;
  final LandscapeScene night;

  bool get free => id == kFreeLandscape;

  LandscapeScene scene(bool night) => night ? this.night : day;
}

class LandscapeCatalog {
  LandscapeCatalog._(this.all);

  final List<Landscape> all;

  static LandscapeCatalog? _loaded;
  static LandscapeCatalog? get loaded => _loaded;
  static Future<LandscapeCatalog>? _loading;

  static Future<LandscapeCatalog> load() => _loading ??= () async {
        final json = jsonDecode(
                await rootBundle.loadString('assets/jsons/phil_paysages.json'))
            as Map<String, dynamic>;
        return _loaded = parse(json);
      }();

  /// Lieu [id], ou Collines pour un ancien thème.
  Landscape byId(String? id) =>
      all.where((l) => l.id == id).firstOrNull ??
      all.firstWhere((l) => l.id == kFreeLandscape);

  bool isLandscape(String? id) => all.any((l) => l.id == id);

  @visibleForTesting
  static LandscapeCatalog parse(Map<String, dynamic> json) {
    Color color(String hex) =>
        Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));
    Rect rect(Object? v) {
      final r = [for (final x in v as List) (x as num).toDouble()];
      return Rect.fromLTWH(r[0], r[1], r[2], r[3]);
    }

    LandscapeScene scene(Map<String, dynamic> s, bool night) {
      final sky = s['ciel'] as Map<String, dynamic>;
      final stops = [for (final g in sky['degrade'] as List) g as List];
      final layers = s['calques'] as Map<String, dynamic>;
      final phil = s['phil'] as Map<String, dynamic>?;
      return LandscapeScene(
        skyStops: [for (final g in stops) (g[0] as num).toDouble()],
        skyColors: [for (final g in stops) color(g[1] as String)],
        skyHeight: (sky['hauteur'] as num).toDouble(),
        text: color(s['texte'] as String),
        bar: color(s['barre'] as String),
        layers: [
          for (final name in _layerOrder)
            if (layers[name] case final Map<String, dynamic> l)
              LandscapeLayer(
                  name, '$_dir/paysages/${l['image']}', rect(l['rect'])),
        ],
        vignette: '$_dir/vignettes/${s['vignette']}',
        night: night,
        philCenterX: (phil?['centreX'] as num?)?.toDouble(),
        philFeet: (phil?['pieds'] as num?)?.toDouble(),
        philWidth: (phil?['largeur'] as num?)?.toDouble(),
      );
    }

    return LandscapeCatalog._([
      for (final l in json['lieux'] as List)
        Landscape(
          l['id'] as String,
          l['nom'] as String,
          scene(l['jour'] as Map<String, dynamic>, false),
          scene(l['nuit'] as Map<String, dynamic>, true),
        ),
    ]);
  }
}

/// Jour ou nuit : Auto (selon l'heure), Jour, Nuit.
enum LandscapeMode {
  auto('Auto', 'Clair en journée, étoilé le soir'),
  jour('Jour', 'Toujours en plein jour'),
  nuit('Nuit', 'Toujours sous les étoiles');

  const LandscapeMode(this.label, this.hint);

  final String label;
  final String hint;

  static LandscapeMode byName(String? name) =>
      values.where((m) => m.name == name).firstOrNull ?? auto;

  /// Nuit à [time] ? En Auto : jour de 7 h à 19 h (heure du téléphone).
  bool isNight(DateTime time) => switch (this) {
        jour => false,
        nuit => true,
        auto => time.hour < 7 || time.hour >= 19,
      };
}

/// Thème de lecture choisi : lieu et mode, lus dans le document de
/// l'utilisateur (`currentheme`, `thememode`). Un ancien thème s'affiche
/// comme Collines, sans rien effacer.
class LectureTheme extends ChangeNotifier with WidgetsBindingObserver {
  LectureTheme._() {
    WidgetsBinding.instance.addObserver(this);
    Timer.periodic(const Duration(minutes: 1), (_) => _checkHour());
  }

  static final instance = LectureTheme._();

  String _id = kFreeLandscape;
  LandscapeMode _mode = LandscapeMode.auto;
  bool _night = LandscapeMode.auto.isNight(DateTime.now());

  /// Écran d'essai : heure imposée.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  String get id => _id;
  LandscapeMode get mode => _mode;
  bool get night => _night;

  /// Scène affichée, ou null tant que le catalogue n'est pas chargé.
  LandscapeScene? get scene => LandscapeCatalog.loaded?.byId(_id).scene(_night);

  Future<void> load() async {
    await LandscapeCatalog.load();
    onUserDocument(currentUserDocument);
    notifyListeners();
  }

  void onUserDocument(UsersRecord? user) {
    if (user == null) return;
    final catalog = LandscapeCatalog.loaded;
    final saved = user.currentheme;
    final id =
        catalog == null || catalog.isLandscape(saved) ? saved : kFreeLandscape;
    final mode =
        LandscapeMode.byName(user.snapshotData['thememode'] as String?);
    if (id.isNotEmpty && (id != _id || mode != _mode)) {
      _id = id;
      _mode = mode;
      _night = mode.isNight(clock());
      notifyListeners();
    }
  }

  /// Choix dans l'écran Thèmes : appliqué tout de suite, puis enregistré.
  Future<void> choose({String? id, LandscapeMode? mode}) async {
    _id = id ?? _id;
    _mode = mode ?? _mode;
    _night = _mode.isNight(clock());
    notifyListeners();
    final ref = currentUserReference;
    if (ref != null) {
      await ref.update({
        'currentheme': _id,
        'thememode': _mode.name,
        'darkmode': _night,
      }).catchError((_) {});
    }
  }

  @visibleForTesting
  void debugSet(String id, LandscapeMode mode) {
    _id = id;
    _mode = mode;
    _night = mode.isNight(clock());
    notifyListeners();
  }

  void _checkHour() {
    final night = _mode.isNight(clock());
    if (night != _night) {
      _night = night;
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkHour();
  }
}

/// Mouvement du paysage pendant le passage d'une affirmation à l'autre :
/// le plan n bouge de (0,8 n² + 2) dans le sens du texte, puis revient.
class LandscapeNudge extends ChangeNotifier {
  double _direction = 0.0;
  double _start = -1e9;

  /// [direction] : −1 vers le haut (suivante), +1 vers le bas.
  void kick(double direction) {
    _direction = direction;
    // Appelé hors d'une image (fin d'un glissement) : l'heure de départ est
    // prise à la prochaine image, dans [offset].
    _pending = true;
    notifyListeners();
  }

  bool _pending = false;

  /// Doigt posé (capybara) : le plan n suit de 0,012 × n × [glisse] points.
  double get glisse => _glisse;
  double _glisse = 0.0;
  set glisse(double v) {
    if (v == _glisse) return;
    _glisse = v;
    notifyListeners();
  }

  /// Décalage du plan [plan] à l'instant [nowMs].
  double offset(int plan, double nowMs) {
    if (_pending) {
      _pending = false;
      _start = nowMs;
    }
    if (plan == 0) return 0.0;
    final t = (nowMs - _start) / 950.0;
    if (t <= 0.0 || t >= 1.0) return 0.0;
    final e = math.sin(math.pi * Curves.easeOut.transform(t));
    return _direction * (0.8 * plan * plan + 2.0) * e;
  }
}

/// Fond de la lecture : le paysage plein écran, calé en bas et centré,
/// avec ses mouvements très doux. Le passage de jour à nuit est un fondu de
/// 1,1 s.
class LandscapeBackground extends StatelessWidget {
  const LandscapeBackground({
    super.key,
    required this.scene,
    this.nudge,
    this.capy = false,
    this.bas = 0.0,
  });

  final LandscapeScene scene;
  final LandscapeNudge? nudge;

  /// Version capybara (`paysage` dans `prototype/affirmations.js`) : le
  /// paysage garde la largeur de l'écran (390 points du prototype), posé à
  /// [bas] du bord inférieur ; le ciel monte au-dessus ; plus de petit
  /// ourson ni de houle.
  final bool capy;
  final double bas;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 1100),
      layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [...previous, if (current != null) current]),
      child: _LandscapeView(
          key: ValueKey(scene),
          scene: scene,
          nudge: nudge,
          capy: capy,
          bas: bas),
    );
  }
}

class _LandscapeView extends StatefulWidget {
  const _LandscapeView({
    super.key,
    required this.scene,
    this.nudge,
    this.capy = false,
    this.bas = 0.0,
  });

  final LandscapeScene scene;
  final LandscapeNudge? nudge;
  final bool capy;
  final double bas;

  @override
  State<_LandscapeView> createState() => _LandscapeViewState();
}

class _LandscapeViewState extends State<_LandscapeView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  double _now = 0.0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final images = widget.capy
        ? widget.scene.layers.map((l) => l.image)
        : widget.scene.assets;
    unawaited(Future.wait(images.map(PhilAssetImages.load)).then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _ticker.start();
    }, onError: (_) {}));
  }

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / 1000.0;
    _frame.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    // Boucles en pause quand l'écran n'est pas visible.
    _ticker.muted = !TickerMode.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _LandscapePainter(
          scene: widget.scene,
          ready: _ready,
          state: this,
          still: still,
          capy: widget.capy,
          bas: widget.bas,
        ),
      ),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  _LandscapePainter({
    required this.scene,
    required this.ready,
    required this.state,
    required this.still,
    this.capy = false,
    this.bas = 0.0,
  }) : super(
            repaint: Listenable.merge([
          state._frame,
          if (state.widget.nudge != null) state.widget.nudge
        ]));

  final LandscapeScene scene;
  final bool ready;
  final _LandscapeViewState state;
  final bool still;
  final bool capy;
  final double bas;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Valeur entre 0 et 1, aller-retour doux de période [period] secondes.
  static double _wave(double ms, double period, [double phase = 0.0]) =>
      (1.0 - math.cos(2 * math.pi * (ms / 1000.0 / period + phase))) / 2.0;

  void _image(Canvas canvas, String asset, Rect rect, [double opacity = 1.0]) {
    final image = PhilAssetImages.image(asset);
    if (image == null) return;
    final paint = opacity >= 1.0
        ? _paint
        : (Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, opacity));
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        rect,
        paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Échelle : la plus grande des deux, calée en bas et centrée.
    // Capybara : la largeur de l'écran, calée à [bas] du bord inférieur.
    final s = capy
        ? size.width / kLandscapeSize.width
        : math.max(size.width / kLandscapeSize.width,
            size.height / kLandscapeSize.height);
    final ox = (size.width - kLandscapeSize.width * s) / 2.0;
    final oy = size.height - (capy ? bas : 0.0) - kLandscapeSize.height * s;

    // Ciel : dégradé de y = 0 à `hauteur`, couleurs prolongées au-delà.
    // Capybara : il part de 12 % d'une bande qui commence 120 points plus
    // haut.
    final cielHaut = capy ? -120.0 + 0.12 * (scene.skyHeight + 120.0) : 0.0;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0.0, oy + cielHaut * s),
          Offset(0.0, oy + scene.skyHeight * s),
          scene.skyColors,
          scene.skyStops,
        ),
    );
    if (!ready) return;

    final now = still ? 0.0 : state._now;
    final nudge = state.widget.nudge;
    final nudgeNow =
        SchedulerBinding.instance.currentFrameTimeStamp.inMicroseconds / 1000.0;
    final sea = scene.layers.any((l) => l.name == 'reflets');

    canvas.save();
    canvas.translate(ox, oy);
    canvas.scale(s);
    for (final layer in scene.layers) {
      final r = layer.rect;
      final dy = (nudge?.offset(layer.plan, nudgeNow) ?? 0.0) +
          (nudge?.glisse ?? 0.0) * 0.012 * layer.plan;
      canvas.save();
      canvas.translate(0.0, dy);
      switch (layer.name) {
        case 'etoiles' when capy:
          // Tout le ciel scintille : 1 → 0,35 → 1 en 3,6 s.
          _image(canvas, layer.image, r,
              still ? 1.0 : 1.0 - 0.65 * _wave(now, 3.6));
        case 'reflets' when capy:
          _image(canvas, layer.image, r,
              still ? 1.0 : 1.0 - 0.65 * _wave(now, 3.4));
        case 'etoiles':
          // Trois zones qui scintillent en décalé : 1 → 0,25 → 1 en 3,6 s.
          for (var i = 0; i < 3; i++) {
            final o = still ? 1.0 : 1.0 - 0.75 * _wave(now, 3.6, i / 3.0);
            canvas.save();
            canvas.clipRect(Rect.fromLTWH(r.left + r.width * i / 3.0,
                r.top - 50, r.width / 3.0 + 0.5, r.height + 100));
            _image(canvas, layer.image, r, o);
            canvas.restore();
          }
        case 'halo':
          final k = 1.0 + 0.07 * _wave(now, 6.0);
          canvas.translate(r.center.dx, r.center.dy);
          canvas.scale(k);
          canvas.translate(-r.center.dx, -r.center.dy);
          _image(canvas, layer.image, r);
        case 'reflets':
          final w = _wave(now, 3.4);
          final grow = 5.0 * (2.0 * w - 1.0);
          _image(
              canvas,
              layer.image,
              Rect.fromLTRB(r.left - grow, r.top, r.right + grow, r.bottom),
              1.0 - 0.45 * w);
        default:
          if (layer.sapins) {
            // Inclinaison de ±1,1° en 5 s, depuis la base.
            final a = 1.1 * math.pi / 180.0 * (2.0 * _wave(now, 5.0) - 1.0);
            canvas.translate(r.center.dx, r.bottom);
            canvas.transform(
                (Matrix4.identity()..setEntry(0, 1, -math.tan(a))).storage);
            canvas.translate(-r.center.dx, -r.bottom);
          } else if (sea && layer.plan > 0 && !capy) {
            // Mer : le plan n va de (−13, 0) à (13, 4) en (9 − n) s.
            final w = _wave(now, 9.0 - layer.plan, layer.plan * 0.17);
            canvas.translate(-13.0 + 26.0 * w, 4.0 * w);
          }
          _image(canvas, layer.image, r);
      }
      canvas.restore();
      // Petit Phil' entre plan3 et plan4.
      if (scene.hasPhil &&
          !capy &&
          (layer.name == 'plan3_sapins' ||
              (layer.name == 'plan3' &&
                  !scene.layers.any((l) => l.name == 'plan3_sapins')))) {
        _phil(canvas, now, nudge?.offset(3, nudgeNow) ?? 0.0);
      }
    }
    canvas.restore();
  }

  void _phil(Canvas canvas, double now, double dy) {
    final image = PhilAssetImages.image('$_dir/phil_mini.webp');
    if (image == null) return;
    final w = scene.philWidth!;
    final h = w * image.height / image.width;
    final cx = scene.philCenterX!;
    final feet = scene.philFeet! + dy;
    final b = _wave(now, 3.6);
    canvas.save();
    canvas.translate(cx, feet);
    canvas.scale(1.0 + 0.012 * b, 1.0 + 0.03 * b);
    _image(canvas, '$_dir/phil_mini.webp', Rect.fromLTWH(-w / 2, -h, w, h));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LandscapePainter old) =>
      old.scene != scene ||
      old.ready != ready ||
      old.still != still ||
      old.capy != capy ||
      old.bas != bas;
}
