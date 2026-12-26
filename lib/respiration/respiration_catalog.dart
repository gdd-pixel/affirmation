import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Respiration, version 2 (docs/phil/respiration/FICHE.md).
///
/// Tout ce qui se règle (positions, couleurs, textes, calques) vient de
/// `assets/jsons/phil_respiration.json` : rien en dur ici.
const kRespirationDir = 'assets/images/respirer_v2';

/// Écran de référence des captures (390 × 844, sans zone sûre).
const kRespirationScreen = Size(390.0, 844.0);

Color _hex(String? s, [Color fallback = const Color(0xFF000000)]) {
  if (s == null || !s.startsWith('#')) return fallback;
  final v = int.parse(s.substring(1), radix: 16);
  return Color(s.length == 7 ? 0xFF000000 | v : v);
}

Rect _rect(dynamic r) {
  final l = (r as List).map((e) => (e as num).toDouble()).toList();
  return Rect.fromLTWH(l[0], l[1], l[2], l[3]);
}

/// Une image posée dans un rectangle (unités de l'écran ou du repère).
class RespImage {
  const RespImage(this.path, this.rect);

  final String path;
  final Rect rect;

  static RespImage? parse(dynamic m) {
    if (m is! Map || m['image'] == null) return null;
    return RespImage('$kRespirationDir/${m['image']}', _rect(m['rect']));
  }
}

/// Vague dessinée dans le code (scène `sigh`).
class RespWave {
  const RespWave({
    required this.y,
    required this.trough,
    required this.fill,
    required this.stroke,
    required this.seconds,
    required this.direction,
  });

  final double y;
  final double trough;
  final Color fill;
  final Color stroke;
  final double seconds;
  final double direction;
}

/// Rayons tournants (scène `bellows`).
class RespRays {
  const RespRays({
    required this.center,
    required this.count,
    required this.openingDeg,
    required this.length,
    required this.color,
    required this.turnSeconds,
  });

  final Offset center;
  final int count;
  final double openingDeg;
  final double length;
  final Color color;
  final double turnSeconds;
}

/// Un calque de scène : image, aplat, vague, rayons, ou la place de Phil'.
class RespLayer {
  const RespLayer({
    required this.depth,
    this.id,
    this.image,
    this.color,
    this.rect,
    this.wave,
    this.rays,
    this.phil = false,
    this.mirrorOf,
    this.mirrorAxis,
    this.pivot,
  });

  /// Profondeur : 0 au fond, 1 tout devant.
  final double depth;
  final String? id;
  final RespImage? image;

  /// Aplat de couleur (voile gris de la tempête).
  final Color? color;
  final Rect? rect;
  final RespWave? wave;
  final RespRays? rays;
  final bool phil;

  /// Calque dessiné en miroir d'un autre (rideau droit).
  final String? mirrorOf;
  final double? mirrorAxis;
  final Offset? pivot;

  static RespLayer parse(Map m) {
    final w = m['vague'] as Map?;
    final r = m['rayons'] as Map?;
    final pivot = m['pivot'] as List?;
    return RespLayer(
      depth: (m['prof'] as num?)?.toDouble() ?? 0.0,
      id: m['id'] as String?,
      image: RespImage.parse(m),
      color: m['couleur'] == null ? null : _hex(m['couleur'] as String),
      rect: m['rect'] == null ? null : _rect(m['rect']),
      phil: m['phil'] == true,
      mirrorOf: m['miroir_de'] as String?,
      mirrorAxis: (m['axe_x'] as num?)?.toDouble(),
      pivot: pivot == null
          ? null
          : Offset((pivot[0] as num).toDouble(), (pivot[1] as num).toDouble()),
      wave: w == null
          ? null
          : RespWave(
              y: (w['y'] as num).toDouble(),
              trough: (w['creux'] as num).toDouble(),
              fill: _hex(w['remplissage'] as String),
              stroke: _hex(w['trait'] as String),
              seconds: (w['duree_s'] as num).toDouble(),
              direction: (w['sens'] as num).toDouble(),
            ),
      rays: r == null
          ? null
          : RespRays(
              center: Offset((r['centre'][0] as num).toDouble(),
                  (r['centre'][1] as num).toDouble()),
              count: (r['nombre'] as num).toInt(),
              openingDeg: (r['ouverture_deg'] as num).toDouble(),
              length: (r['longueur'] as num).toDouble(),
              color: _hex(r['couleur'] as String),
              turnSeconds: (r['tour_s'] as num).toDouble(),
            ),
    );
  }
}

/// Place de Phil' dans la scène (toile du rig, 700 × 766).
class RespPhilPlace {
  const RespPhilPlace(this.x, this.y, this.width,
      {required this.legs, required this.arms});

  final double x;
  final double y;
  final double width;
  final bool legs;
  final bool arms;
}

class RespColors {
  const RespColors({
    required this.sessionBackground,
    required this.sessionGround,
    required this.ring,
    required this.sessionText,
    required this.title,
    required this.buttonText,
  });

  final Color sessionBackground;
  final Color sessionGround;
  final Color ring;
  final Color sessionText;
  final Color title;
  final Color buttonText;
}

/// Un exercice : `coherence`, `relax`, `sigh`, `bellows`, `square`.
class RespExercise {
  const RespExercise({
    required this.id,
    required this.title,
    required this.phrase,
    required this.accessory,
    required this.colors,
    required this.thumbBackground,
    required this.thumb,
    required this.phil,
    required this.background,
    required this.layers,
    required this.sessionGround,
  });

  final String id;
  final String title;
  final String phrase;

  /// `acc_serviette`… ou null.
  final String? accessory;
  final RespColors colors;
  final Color thumbBackground;

  /// Tête de la vignette, dans le repère de Phil' (1199 × 1312).
  final RespImage thumb;
  final RespPhilPlace phil;
  final Color background;
  final List<RespLayer> layers;
  final RespImage sessionGround;

  RespLayer? layer(String id) => layers.where((l) => l.id == id).firstOrNull;
}

/// Tout le fichier de Studio, chargé une fois.
class RespirationCatalog {
  RespirationCatalog._(this.order, this.exercises, this.extras, this.head);

  final List<String> order;
  final Map<String, RespExercise> exercises;
  final Map<String, dynamic> extras;

  /// Images de la grosse tête (repère 1199 × 1312).
  final Map<String, RespImage> head;

  static RespirationCatalog? loaded;
  static Future<RespirationCatalog>? _loading;

  static Future<RespirationCatalog> load() => _loading ??= () async {
        final raw =
            await rootBundle.loadString('assets/jsons/phil_respiration.json');
        return loaded = parse(jsonDecode(raw) as Map<String, dynamic>);
      }();

  static RespirationCatalog parse(Map<String, dynamic> json) {
    final exercises = <String, RespExercise>{};
    (json['exercices'] as Map).forEach((id, v) {
      final m = v as Map;
      final c = m['couleurs'] as Map;
      final p = m['phil'] as Map;
      final vig = m['vignette'] as Map;
      exercises[id as String] = RespExercise(
        id: id,
        title: m['titre'] as String,
        phrase: m['phrase'] as String,
        accessory: m['accessoire'] as String?,
        colors: RespColors(
          sessionBackground: _hex(c['fond_seance'] as String),
          sessionGround: _hex(c['sol_seance'] as String),
          ring: _hex(c['anneau'] as String),
          sessionText: _hex(c['texte_seance'] as String),
          title: _hex(c['titre'] as String),
          buttonText: _hex(c['texte_boutons'] as String),
        ),
        thumbBackground: _hex(vig['fond'] as String),
        thumb: RespImage.parse(vig)!,
        phil: RespPhilPlace(
          (p['x'] as num).toDouble(),
          (p['y'] as num).toDouble(),
          (p['largeur'] as num).toDouble(),
          legs: p['jambes'] == true,
          arms: p['bras'] == true,
        ),
        background: _hex((m['scene'] as Map)['fond'] as String),
        layers: [
          for (final l in (m['scene'] as Map)['calques'] as List)
            RespLayer.parse(l as Map),
        ],
        sessionGround: RespImage.parse(m['seance_sol'])!,
      );
    });
    final head = <String, RespImage>{};
    ((json['tete'] as Map)['images'] as Map).forEach((k, v) {
      head[k as String] = RespImage.parse(v)!;
    });
    return RespirationCatalog._(
      [for (final id in json['ordre'] as List) id as String],
      exercises,
      json['extras'] as Map<String, dynamic>,
      head,
    );
  }

  List<RespExercise> get ordered => [for (final id in order) exercises[id]!];

  RespImage extra(String key) => RespImage.parse(extras[key])!;

  /// Positions (x, y, retard) d'un extra (`goutte`, `fumee`).
  List<(Offset, double)> extraPositions(String key) => [
        for (final p in (extras[key] as Map)['positions'] as List)
          (
            Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
            (p[2] as num).toDouble()
          ),
      ];

  /// Soleil qui se lève derrière le sol pendant la séance `square`.
  (Offset, double, Color) get wakeSun {
    final m = extras['soleil_reveil_seance'] as Map;
    final c = m['centre'] as List;
    return (
      Offset((c[0] as num).toDouble(), (c[1] as num).toDouble()),
      (m['rayon'] as num).toDouble(),
      _hex(m['couleur'] as String),
    );
  }

  /// Toutes les images du fichier, pour les décoder avant d'afficher.
  Iterable<String> get allImages sync* {
    for (final e in exercises.values) {
      yield e.thumb.path;
      yield e.sessionGround.path;
      for (final l in e.layers) {
        if (l.image != null) yield l.image!.path;
      }
    }
    for (final i in head.values) {
      yield i.path;
    }
    for (final k in ['barque', 'goutte', 'fumee']) {
      if (extras[k] is Map && (extras[k] as Map)['image'] != null) {
        yield extra(k).path;
      }
    }
  }
}

/// Images décodées une fois (dessin direct sur la toile, sans attendre).
class RespImages {
  static final Map<String, ui.Image> _images = {};
  static final Map<String, Future<void>> _loading = {};

  static ui.Image? of(String path) => _images[path];

  static Future<void> load(String path) => _loading[path] ??= () async {
        try {
          final data = await rootBundle.load(path);
          final codec =
              await ui.instantiateImageCodec(data.buffer.asUint8List());
          _images[path] = (await codec.getNextFrame()).image;
        } catch (_) {}
      }();

  static Future<void> loadAll(Iterable<String> paths) =>
      Future.wait([for (final p in paths) load(p)]);
}
