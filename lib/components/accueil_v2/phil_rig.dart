import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Phil' en calques, animé avec les réglages de Studio
/// (`assets/jsons/phil_animations.json`, copie exacte de
/// `docs/phil/accueil/animations.json`).
///
/// Tout Phil' est isolé ici (humeur, animation demandée, parapluie) : le
/// fichier Rive pourra le remplacer plus tard sans toucher à l'écran.
///
/// Calcul repris de `docs/phil/apercu_animations.html`, qui fait foi :
/// - chaque nœud : translate(px, py + dy) rotate(r) scale(sx, sy)
///   translate(-px, -py), en unités du dessin (1199 × 1312) ;
/// - interpolation t²(3 − 2t) entre deux clés, piste absente = défaut ;
/// - fondu de 150 ms d'une animation à l'autre, expressions par pas de
///   170 ms en suivant les passages autorisés.

/// Taille de la toile des calques, en unités du dessin.
const kPhilCanvas = Size(1199.0, 1312.0);

const _layerDir = 'assets/images/accueil_v2/phil';

/// Visage de Phil' : yeux et bouche. Les yeux ouverts sont deux calques
/// (gauche, droit) qui clignent, avec leurs reflets ; les autres yeux sont
/// dessinés en un seul calque.
enum PhilFace {
  /// Pas de reflets, bouche de base (expression « actuel » de l'aperçu).
  actuel(null, 'bouche_contente', reflets: false),
  neutre(null, 'bouche_neutre'),

  /// Joie : bouche « sourire » (`m-smile` de l'aperçu).
  joie(null, 'bouche_sourire'),
  joyeux(null, 'bouche_joyeuse'),
  rire('yeux_rire', 'bouche_rire'),
  tendre('yeux_tendres', 'bouche_tendre'),
  triste('yeux_tristes', 'bouche_triste'),
  ronchon('yeux_ronchons', 'bouche_ronchon'),
  surpris('yeux_surpris', 'bouche_surprise'),
  calme('yeux_tendres', 'bouche_tendre'),
  inspire('yeux_tendres', 'bouche_fermee'),
  retiens('yeux_tendres', 'bouche_fermee'),
  expire('yeux_tendres', 'bouche_souffle');

  const PhilFace(this.eyes, this.mouth, {this.reflets = true});

  /// Calque des yeux, ou null pour les yeux ouverts (deux calques).
  final String? eyes;
  final String mouth;
  final bool reflets;

  bool get openEyes => eyes == null;

  /// Nom de l'expression dans animations.json.
  static PhilFace? byJsonName(String name) => switch (name) {
        'actuel' => actuel,
        'neutre' => neutre,
        'joie' => joie,
        'rire' => rire,
        'tendre' => tendre,
        'triste' => triste,
        'surpris' => surpris,
        'calme' => calme,
        'inspire' => inspire,
        'retiens' => retiens,
        'expire' => expire,
        _ => null,
      };
}

/// Une piste : clés (image à 60/s, valeur).
typedef _Keys = List<(double, double)>;

class PhilAnimation {
  const PhilAnimation(this.frames, this.loop, this.tracks);

  final double frames;
  final bool loop;

  /// nœud → propriété (dy, r, sx, sy) → clés.
  final Map<String, Map<String, _Keys>> tracks;

  Duration get duration =>
      Duration(microseconds: (frames / 60.0 * 1e6).round());
}

/// Réglages lus dans animations.json.
class PhilAnimationData {
  PhilAnimationData._({
    required this.pivots,
    required this.defaults,
    required this.animations,
    required this.expressions,
    required this.passages,
    required this.mixMs,
    required this.stepMs,
  });

  final Map<String, Offset> pivots;
  final Map<String, double> defaults;
  final Map<String, PhilAnimation> animations;

  /// Expressions pendant une animation : (seconde, visage).
  final Map<String, List<(double, PhilFace)>> expressions;

  /// Passages d'expression autorisés.
  final Map<PhilFace, List<PhilFace>> passages;
  final double mixMs;
  final double stepMs;

  static Future<PhilAnimationData>? _loading;

  static PhilAnimationData? _loaded;
  static PhilAnimationData? get loaded => _loaded;

  static Future<PhilAnimationData> load() => _loading ??= () async {
        final json = jsonDecode(await rootBundle.loadString(
            'assets/jsons/phil_animations.json')) as Map<String, dynamic>;
        return _loaded = PhilAnimationData._parse(json);
      }();

  @visibleForTesting
  static PhilAnimationData parseForTest(Map<String, dynamic> json) =>
      PhilAnimationData._parse(json);

  factory PhilAnimationData._parse(Map<String, dynamic> json) {
    double d(Object? v) => (v as num).toDouble();
    final pivots = {
      for (final e in (json['pivots'] as Map<String, dynamic>).entries)
        e.key: Offset(d((e.value as List)[0]), d((e.value as List)[1])),
    };
    final defaults = {
      for (final e
          in (json['valeurs_par_defaut'] as Map<String, dynamic>).entries)
        e.key: d(e.value),
    };
    final animations = <String, PhilAnimation>{};
    for (final e in (json['animations'] as Map<String, dynamic>).entries) {
      final a = e.value as Map<String, dynamic>;
      final tracks = <String, Map<String, _Keys>>{};
      for (final node in (a['pistes'] as Map<String, dynamic>).entries) {
        tracks[node.key] = {
          for (final prop in (node.value as Map<String, dynamic>).entries)
            prop.key: [
              for (final k in prop.value as List) (d((k as List)[0]), d(k[1])),
            ],
        };
      }
      animations[e.key] =
          PhilAnimation(d(a['duree_images']), a['boucle'] == true, tracks);
    }
    final expressions = <String, List<(double, PhilFace)>>{};
    for (final e
        in (json['expressions_pendant'] as Map<String, dynamic>).entries) {
      expressions[e.key] = [
        for (final k in e.value as List)
          if (PhilFace.byJsonName((k as List)[1] as String) case final face?)
            (d(k[0]), face),
      ];
    }
    final passages = <PhilFace, List<PhilFace>>{};
    for (final e
        in (json['passages_expressions'] as Map<String, dynamic>).entries) {
      final from = PhilFace.byJsonName(e.key);
      if (from == null) continue;
      passages[from] = [
        for (final to in e.value as List)
          if (PhilFace.byJsonName(to as String) case final face?) face,
      ];
    }
    // Visages dessinés pour l'accueil (ronchon, joyeux) : l'humeur passe
    // par étapes, triste → ronchon → content (joie) → joyeux → aux anges
    // (rire).
    void link(PhilFace a, PhilFace b) {
      (passages[a] ??= []).add(b);
      (passages[b] ??= []).add(a);
    }

    link(PhilFace.triste, PhilFace.ronchon);
    link(PhilFace.ronchon, PhilFace.joie);
    link(PhilFace.joie, PhilFace.joyeux);
    link(PhilFace.joyeux, PhilFace.rire);
    return PhilAnimationData._(
      pivots: pivots,
      defaults: defaults,
      animations: animations,
      expressions: expressions,
      passages: passages,
      mixMs: d(json['fondu_entre_animations_ms']),
      stepMs: d(json['pas_expression_ms']),
    );
  }

  /// Plus court chemin d'expressions de [from] à [to] (sans [from]).
  List<PhilFace> route(PhilFace from, PhilFace to) {
    if (from == to) {
      return [to];
    }
    final previous = <PhilFace, PhilFace?>{from: null};
    final queue = Queue.of([from]);
    while (queue.isNotEmpty) {
      final x = queue.removeFirst();
      for (final y in passages[x] ?? const <PhilFace>[]) {
        if (previous.containsKey(y)) continue;
        previous[y] = x;
        if (y == to) {
          final path = <PhilFace>[];
          PhilFace? c = to;
          while (c != null && c != from) {
            path.insert(0, c);
            c = previous[c];
          }
          return path;
        }
        queue.add(y);
      }
    }
    return [to];
  }
}

/// Images des calques, décodées une fois.
class _PhilImages {
  static final Map<String, ui.Image> _images = {};
  static Future<void>? _loading;

  static const _names = [
    'ear_left', 'ear_right', 'leg_left', 'leg_right', 'body', 'arm_left', //
    'arm_right', 'head', 'yeux_ouverts_gauche', 'yeux_ouverts_droit',
    'reflets_gauche', 'reflets_droit', 'yeux_rire', 'yeux_tendres',
    'yeux_tristes', 'yeux_ronchons', 'yeux_surpris', 'bouche_contente',
    'bouche_neutre', 'bouche_joyeuse', 'bouche_rire', 'bouche_tendre',
    'bouche_triste', 'bouche_ronchon', 'bouche_surprise', 'bouche_fermee',
    'bouche_souffle', 'bouche_sourire',
  ];

  static bool get ready => _images.length == _names.length;

  static ui.Image? image(String name) => _images[name];

  static Future<void> load() => _loading ??= Future.wait([
        for (final name in _names)
          () async {
            final data = await rootBundle.load('$_layerDir/$name.png');
            final codec =
                await ui.instantiateImageCodec(data.buffer.asUint8List());
            _images[name] = (await codec.getNextFrame()).image;
          }(),
      ]);
}

/// Images de vêtements (ou autres), décodées une fois, par chemin d'asset.
class PhilAssetImages {
  static final Map<String, ui.Image> _images = {};
  static final Map<String, Future<ui.Image>> _loading = {};

  static ui.Image? image(String asset) => _images[asset];

  static Future<ui.Image> load(String asset) =>
      _loading[asset] ??= () async {
        final data = await rootBundle.load(asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        return _images[asset] = (await codec.getNextFrame()).image;
      }();
}

/// Toile des vêtements : x de 0 à 1199, y de −200 à 1312, dans le repère
/// de Phil' (boutique/FICHE.md, point 4).
const kOutfitRect = Rect.fromLTWH(0.0, -200.0, 1199.0, 1512.0);

/// Toile du parapluie de la forêt (390 × 502 pt, posée en (0, 0)).
const kUmbrellaAsset = 'assets/images/accueil_v2/decors/parapluie.png';

/// Pose de la tête selon l'humeur (fiche, section 7), autour de (600, 560).
class PhilPose {
  const PhilPose({this.dy = 0.0, this.r = 0.0});

  final double dy;
  final double r;

  static PhilPose lerp(PhilPose a, PhilPose b, double t) =>
      PhilPose(dy: a.dy + (b.dy - a.dy) * t, r: a.r + (b.r - a.r) * t);
}

/// Commandes envoyées à Phil' par l'écran.
class PhilController extends ChangeNotifier {
  final _requests = <(String, VoidCallback?, bool)>[];

  /// Lance l'animation [name] (une fois). [keepFace] : Phil' garde le
  /// visage de son humeur (triste ou ronchon). [onDone] à la fin.
  void play(String name, {VoidCallback? onDone, bool keepFace = false}) {
    _requests.add((name, onDone, keepFace));
    notifyListeners();
  }

  /// Animation ponctuelle en cours (null au repos).
  String? get current => _current;
  String? _current;

  List<(String, VoidCallback?, bool)> _take() {
    final out = [..._requests];
    _requests.clear();
    return out;
  }
}

/// Phil' dessiné dans un rectangle de 155,2 × 169,6 pt à la taille de la
/// maquette (multiplié par [scale]). Le parapluie, s'il y en a un, est
/// dessiné derrière lui, en coordonnées de l'écran ([umbrellaRect]).
class PhilRig extends StatefulWidget {
  const PhilRig({
    super.key,
    required this.face,
    required this.controller,
    this.pose = const PhilPose(),
    this.idleSpeed = 1.0,
    this.umbrellaRect,
    this.still = false,
    this.outfit = const {},
  });

  /// Visage de l'humeur (hors animation).
  final PhilFace face;
  final PhilPose pose;
  final PhilController controller;

  /// Vitesse du repos (0,7 quand Phil' est triste ou ronchon).
  final double idleSpeed;

  /// Parapluie : sa toile, dans le repère de Phil' (en pt). Le bras droit
  /// est alors levé de −72°.
  final Rect? umbrellaRect;

  /// « Réduire les animations » : visages gardés, aucun mouvement.
  final bool still;

  /// Vêtements portés : calque (`tete`, `corps`, `manche_gauche`...) →
  /// image. Voir boutique/FICHE.md, point 4.
  final Map<String, String> outfit;

  /// Écran d'essai (lib/dev) : image du repos montrée quand [still].
  static double debugStillFrame = 0.0;

  @override
  State<PhilRig> createState() => _PhilRigState();
}

class _PhilRigState extends State<PhilRig> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _frame = ValueNotifier(0);
  PhilAnimationData? _data;
  ui.Image? _umbrella;

  // Horloge, en ms.
  double _now = 0.0;

  // Animation en cours.
  String _anim = 'idle';
  double _t0 = 0.0;
  VoidCallback? _onDone;
  bool _fired = false;
  bool _keepFace = false;
  Map<String, double> _snap = {};
  double _mix = -1e9;
  final Map<String, double> _vals = {};

  // Expressions.
  PhilFace? _exprTarget;
  final _exprQueue = <PhilFace>[];
  double _exprNext = 0.0;
  late PhilFace _faceShown = widget.face;
  PhilFace? _facePrevious;
  double _faceFade = -1e9;

  // Pose de la tête : passe d'une humeur à l'autre en 170 ms.
  late PhilPose _poseFrom = widget.pose;
  double _poseStart = -1e9;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    widget.controller.addListener(_onRequest);
    unawaited(_load());
  }

  Future<void> _load() async {
    final results = await Future.wait([
      PhilAnimationData.load(),
      _PhilImages.load(),
      if (widget.umbrellaRect != null) _loadUmbrella() else Future.value(),
    ]);
    if (!mounted) return;
    _data = results[0] as PhilAnimationData;
    _loadOutfit();
    _compute();
    _ticker.start();
    _frame.value++;
  }

  static ui.Image? _umbrellaImage;

  /// Charge les vêtements pas encore décodés, puis redessine.
  void _loadOutfit() {
    final missing = [
      for (final asset in widget.outfit.values)
        if (PhilAssetImages.image(asset) == null) asset,
    ];
    if (missing.isEmpty) return;
    unawaited(Future.wait(missing.map(PhilAssetImages.load)).then((_) {
      if (mounted) _frame.value++;
    }, onError: (_) {}));
  }

  Future<void> _loadUmbrella() async {
    if (_umbrellaImage == null) {
      final data = await rootBundle.load(kUmbrellaAsset);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      _umbrellaImage = (await codec.getNextFrame()).image;
    }
    _umbrella = _umbrellaImage;
  }

  @override
  void didUpdateWidget(PhilRig old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onRequest);
      widget.controller.addListener(_onRequest);
    }
    if (old.pose.dy != widget.pose.dy || old.pose.r != widget.pose.r) {
      _poseFrom = _currentPose(old.pose);
      _poseStart = _now;
    }
    if (!mapEquals(old.outfit, widget.outfit)) {
      _loadOutfit();
    }
    if (widget.umbrellaRect != null && _umbrella == null) {
      unawaited(_loadUmbrella().then((_) => _frame.value++));
    }
    _frame.value++;
  }

  PhilPose _currentPose(PhilPose target) {
    final step = _data?.stepMs ?? 170.0;
    final t = ((_now - _poseStart) / step).clamp(0.0, 1.0);
    return PhilPose.lerp(_poseFrom, target, _ease(t));
  }

  void _onRequest() {
    for (final (name, onDone, keepFace) in widget.controller._take()) {
      _play(name, onDone: onDone, keepFace: keepFace);
    }
  }

  void _play(String name, {VoidCallback? onDone, bool keepFace = false}) {
    final data = _data;
    if (data == null || !data.animations.containsKey(name)) {
      onDone?.call();
      return;
    }
    // L'animation précédente se termine sans rappeler sa fin.
    _onDone = onDone;
    _fired = false;
    _keepFace = keepFace;
    _snap = {..._vals};
    _mix = _now;
    _anim = name;
    _t0 = _now;
    widget.controller._current = name == 'idle' ? null : name;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onRequest);
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    _now = elapsed.inMicroseconds / 1000.0;
    _compute();
    _frame.value++;
  }

  static double _ease(double t) => t * t * (3 - 2 * t);

  static double _sample(_Keys keys, double f) {
    if (f <= keys.first.$1) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (f1, v1) = keys[i];
      if (f <= f1) {
        final (f0, v0) = keys[i - 1];
        return v0 + (v1 - v0) * _ease((f - f0) / (f1 - f0));
      }
    }
    return keys.last.$2;
  }

  void _compute() {
    final data = _data;
    if (data == null) return;
    final a = data.animations[_anim]!;
    final speed = _anim == 'idle' ? widget.idleSpeed : 1.0;
    var f = widget.still
        ? PhilRig.debugStillFrame
        : (_now - _t0) / 1000.0 * 60.0 * speed;
    if (a.loop) {
      f %= a.frames;
    } else if (f >= a.frames) {
      f = a.frames;
      if (!_fired) {
        _fired = true;
        final done = _onDone;
        _onDone = null;
        _play('idle');
        // Après le changement : la fin peut lancer une autre animation.
        done?.call();
        return _compute();
      }
    }

    // Parapluie : le bras droit le tient, seules les animations du repos
    // le font bouger.
    final umbrella = widget.umbrellaRect != null;
    final m = math.min(1.0, (_now - _mix) / data.mixMs);
    for (final node in data.pivots.keys) {
      final track = (umbrella && node == 'arm_right' && _anim != 'idle')
          ? null
          : a.tracks[node];
      for (final prop in const ['dy', 'r', 'sx', 'sy']) {
        final keys = track?[prop];
        final def = data.defaults[prop]!;
        var v = (keys == null || (widget.still && f == 0.0))
            ? def
            : _sample(keys, f);
        final key = '$node.$prop';
        final snap = _snap[key];
        if (m < 1.0 && snap != null) {
          v = snap + (v - snap) * m;
        }
        _vals[key] = v;
      }
    }

    // Expression voulue : celle de l'animation, sinon celle de l'humeur.
    var target = widget.face;
    final timeline = data.expressions[_anim];
    if (!_keepFace && timeline != null && timeline.isNotEmpty) {
      final sec = f / 60.0;
      target = timeline.first.$2;
      for (final (t, face) in timeline) {
        if (sec >= t) target = face;
      }
    }
    if (target != _exprTarget) {
      _exprTarget = target;
      _exprQueue
        ..clear()
        ..addAll(widget.still ? [target] : data.route(_faceShown, target));
      _exprNext = math.min(_exprNext, _now);
    }
    if (_exprQueue.isNotEmpty && _now >= _exprNext) {
      final face = _exprQueue.removeAt(0);
      if (face != _faceShown) {
        _facePrevious = _faceShown;
        _faceShown = face;
        _faceFade = _now;
      }
      _exprNext = _now + data.stepMs;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PhilPainter(this),
      ),
    );
  }
}

class _PhilPainter extends CustomPainter {
  _PhilPainter(this.state) : super(repaint: state._frame);

  final _PhilRigState state;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  Matrix4 _node(String node, PhilAnimationData data, {double extraR = 0.0}) {
    final p = data.pivots[node]!;
    final v = state._vals;
    final dy = v['$node.dy'] ?? 0.0;
    final r = (v['$node.r'] ?? 0.0) + extraR;
    final sx = (v['$node.sx'] ?? 100.0) / 100.0;
    final sy = (v['$node.sy'] ?? 100.0) / 100.0;
    return Matrix4.identity()
      ..translateByDouble(p.dx, p.dy + dy, 0.0, 1.0)
      ..rotateZ(r * math.pi / 180.0)
      ..scaleByDouble(sx, sy, 1.0, 1.0)
      ..translateByDouble(-p.dx, -p.dy, 0.0, 1.0);
  }

  /// Calque de vêtement [slot], s'il est porté et décodé.
  void _cloth(Canvas canvas, String slot, Matrix4 m) {
    final asset = state.widget.outfit[slot];
    if (asset == null) return;
    final image = PhilAssetImages.image(asset);
    if (image == null) return;
    canvas.save();
    canvas.transform(m.storage);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      kOutfitRect,
      _paint,
    );
    canvas.restore();
  }

  void _layer(Canvas canvas, String name, Matrix4 m, [double opacity = 1.0]) {
    final image = _PhilImages.image(name);
    if (image == null || opacity <= 0.0) return;
    canvas.save();
    canvas.transform(m.storage);
    final paint = opacity >= 1.0
        ? _paint
        : (Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, opacity));
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & kPhilCanvas,
      paint,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final data = state._data;
    if (data == null || !_PhilImages.ready) return;
    final widget = state.widget;
    final k = size.width / kPhilCanvas.width;

    final root = _node('Philo_nu', data);
    final rootDy = (state._vals['Philo_nu.dy'] ?? 0.0) * k;

    // Parapluie derrière Phil', qui suit ses sauts.
    final umbrella = state._umbrella;
    final umbrellaRect = widget.umbrellaRect;
    if (umbrella != null && umbrellaRect != null) {
      canvas.drawImageRect(
        umbrella,
        Rect.fromLTWH(
            0, 0, umbrella.width.toDouble(), umbrella.height.toDouble()),
        umbrellaRect.shift(Offset(0.0, rootDy)),
        _paint,
      );
    }

    canvas.save();
    canvas.scale(k);

    final pose = state._currentPose(widget.pose);
    final poseM = Matrix4.identity()
      ..translateByDouble(600.0, 560.0 + pose.dy, 0.0, 1.0)
      ..rotateZ(pose.r * math.pi / 180.0)
      ..translateByDouble(-600.0, -560.0, 0.0, 1.0);
    final head = root.multiplied(poseM).multiplied(_node('head', data));

    final body = root.multiplied(_node('body', data));
    final armLeft = root.multiplied(_node('arm_left', data));
    final armRight = root.multiplied(
        _node('arm_right', data, extraR: umbrellaRect != null ? -72.0 : 0.0));

    // Ordre de boutique/FICHE.md, point 4 (vêtements entre les calques).
    _cloth(canvas, 'dos', body);
    _layer(canvas, 'ear_left', head.multiplied(_node('ear_left', data)));
    _layer(canvas, 'ear_right', head.multiplied(_node('ear_right', data)));
    _layer(canvas, 'leg_left', root);
    _layer(canvas, 'leg_right', root);
    _cloth(canvas, 'jambes', root);
    _layer(canvas, 'body', body);
    _layer(canvas, 'arm_left', armLeft);
    _layer(canvas, 'arm_right', armRight);
    _cloth(canvas, 'manche_gauche', armLeft);
    _cloth(canvas, 'manche_droite', armRight);
    // Le corps après les bras : épaule propre bras levé.
    _cloth(canvas, 'corps', body);
    _cloth(canvas, 'col', body);
    _cloth(canvas, 'cou', body);
    _layer(canvas, 'head', head);

    // Visage : fondu d'environ 120 ms d'une expression à l'autre.
    final fade = ((state._now - state._faceFade) / 120.0).clamp(0.0, 1.0);
    final previous = state._facePrevious;
    if (previous != null && fade < 1.0) {
      _face(canvas, data, previous, head, 1.0 - fade);
    }
    _face(canvas, data, state._faceShown, head, previous == null ? 1.0 : fade);
    _cloth(canvas, 'visage', head);
    _cloth(canvas, 'tete', head);

    canvas.restore();
  }

  void _face(Canvas canvas, PhilAnimationData data, PhilFace face, Matrix4 head,
      double opacity) {
    if (face.openEyes) {
      for (final (side, node, reflet) in const [
        ('gauche', 'eye_left', 'reflets_gauche'),
        ('droit', 'eye_right', 'reflets_droit'),
      ]) {
        final m = head.multiplied(_node(node, data));
        _layer(canvas, 'yeux_ouverts_$side', m, opacity);
        // Reflets cachés dès que l'œil est fermé à plus de 45 %.
        final sy = state._vals['$node.sy'] ?? 100.0;
        if (face.reflets && sy > 55.0) {
          _layer(canvas, reflet, m, opacity);
        }
      }
    } else {
      _layer(canvas, face.eyes!, head, opacity);
    }
    // Seule la bouche de base suit la piste `mouth` (comme dans l'aperçu).
    final mouth = face.mouth == 'bouche_contente'
        ? head.multiplied(_node('mouth', data))
        : head;
    _layer(canvas, face.mouth, mouth, opacity);
  }

  @override
  bool shouldRepaint(_PhilPainter old) => true;
}
