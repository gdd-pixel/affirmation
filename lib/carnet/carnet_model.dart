import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Pages du carnet de rêves. Une page = un document de
/// `users/{uid}/myaffirmation` (champ `text` gardé : widget, missions et
/// statistiques en dépendent). Les champs du carnet sont tous facultatifs :
/// un ancien écrit s'affiche sur une page simple, sans rien réécrire.
/// Voir docs/phil/manifester/FICHE.md, point 7.

/// Taille d'une page, en unités de page : le rendu est identique sur tous
/// les téléphones.
const kPageWidth = 340.0;
const kPageHeight = 640.0;

/// Les cinq lignes du sommaire (`kind`).
enum CarnetKind {
  manifestation('manifestation', 'Je manifeste',
      'Un rêve, un projet, une envie', 'herbier_ginkgo'),
  gratitude('gratitude', 'Merci', 'Ce qui m’a fait du bien', 'herbier_cosmos'),
  ressenti('ressenti', 'Aujourd’hui', 'Ce que je ressens, sans filtre',
      'herbier_lavande'),
  affirmation('affirmation', 'Je suis', 'Ma phrase à moi', 'herbier_fougere'),
  libre('libre', 'Page libre', 'Photos, collages, tout est permis',
      'herbier_eucalyptus');

  const CarnetKind(this.value, this.title, this.subtitle, this.plant);

  /// Valeur du champ `kind`.
  final String value;
  final String title;
  final String subtitle;

  /// Plante de l'herbier sur la ligne du sommaire.
  final String plant;

  /// Les anciennes manifestations n'ont pas de type ; un type inconnu
  /// (version plus récente) s'affiche aussi en manifestation.
  static CarnetKind of(String? value) => values.firstWhere(
        (k) => k.value == value,
        orElse: () => manifestation,
      );

  /// Texte d'aide de la page vide.
  String get hint => switch (this) {
        manifestation => 'un rêve, une envie…',
        gratitude => 'merci pour…',
        ressenti => 'aujourd’hui, je me sens…',
        affirmation => 'je suis…',
        libre => '',
      };

  /// Peut recevoir le sceau « C'est arrivé ».
  bool get canArrive => this == manifestation || this == libre;
}

/// Ce qu'on colle sur une page.
enum CarnetElementType { sticker, timbre, mot, photo, ruban, papier }

/// Un élément posé sur la page. Position du centre, en unités de page.
@immutable
class CarnetElement {
  const CarnetElement({
    required this.id,
    required this.type,
    required this.ref,
    required this.x,
    required this.y,
    this.rotation = 0,
    this.scale = 1,
    this.order = 0,
    this.text,
    this.color,
    this.ribbon,
  });

  factory CarnetElement.fromMap(Map<String, dynamic> m) => CarnetElement(
        id: m['id'] as String? ?? newCarnetId(),
        type: CarnetElementType.values.firstWhere((t) => t.name == m['type'],
            orElse: () => CarnetElementType.sticker),
        ref: m['ref'] as String? ?? '',
        x: (m['x'] as num?)?.toDouble() ?? kPageWidth / 2,
        y: (m['y'] as num?)?.toDouble() ?? kPageHeight / 2,
        rotation: (m['rotation'] as num?)?.toDouble() ?? 0,
        scale: (m['scale'] as num?)?.toDouble() ?? 1,
        order: (m['order'] as num?)?.toInt() ?? 0,
        text: m['text'] as String?,
        color: (m['color'] as num?)?.toInt(),
        ribbon: (m['ribbon'] as num?)?.toInt(),
      );

  final String id;
  final CarnetElementType type;

  /// Image (`herbier_lavande`, `timbre_calme`, `ruban_2`,
  /// `papier_dechire_1`), texte du mot, ou nom du fichier de la photo.
  final String ref;
  final double x;
  final double y;

  /// En radians.
  final double rotation;
  final double scale;

  /// Ordre d'empilement (plus grand = devant).
  final int order;

  /// Texte écrit sur un papier déchiré.
  final String? text;

  /// Couleur d'un ruban ou d'un papier déchiré (ARGB).
  final int? color;

  /// Ruban posé en haut d'une photo (ARGB).
  final int? ribbon;

  static const minScale = 0.4;
  static const maxScale = 2.5;

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'ref': ref,
        'x': _round(x),
        'y': _round(y),
        'rotation': _round(rotation, 1000),
        'scale': _round(scale, 1000),
        'order': order,
        if (text != null) 'text': text,
        if (color != null) 'color': color,
        if (ribbon != null) 'ribbon': ribbon,
      };

  CarnetElement copyWith({
    double? x,
    double? y,
    double? rotation,
    double? scale,
    int? order,
    String? text,
    int? color,
    int? ribbon,
  }) =>
      CarnetElement(
        id: id,
        type: type,
        ref: ref,
        x: x ?? this.x,
        y: y ?? this.y,
        rotation: rotation ?? this.rotation,
        scale: (scale ?? this.scale).clamp(minScale, maxScale),
        order: order ?? this.order,
        text: text ?? this.text,
        color: color ?? this.color,
        ribbon: ribbon ?? this.ribbon,
      );

  @override
  bool operator ==(Object other) =>
      other is CarnetElement && mapEquals(other.toMap(), toMap());

  @override
  int get hashCode => Object.hash(id, x, y, rotation, scale, order, text);
}

double _round(double v, [double k = 10]) => (v * k).roundToDouble() / k;

final _random = math.Random();

/// Identifiant local d'un élément ou d'une photo.
String newCarnetId() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(12, (_) => chars[_random.nextInt(chars.length)]).join();
}

/// Une page du carnet.
@immutable
class CarnetPage {
  const CarnetPage({
    this.id,
    required this.kind,
    this.createdAt,
    this.updatedAt,
    this.text = '',
    this.feeling = '',
    this.step = '',
    this.title = '',
    this.paper,
    this.elements = const [],
    this.favorite = false,
    this.arrivedAt,
    this.legacy = false,
    this.rawKind,
    this.practiceCounted = false,
  });

  /// Lit un document de `myaffirmation`, ancien ou nouveau.
  factory CarnetPage.fromData(String id, Map<String, dynamic> d) {
    final page = d['page'];
    final elements = <CarnetElement>[];
    String? paper;
    if (page is Map) {
      paper = page['paper'] as String?;
      final list = page['elements'];
      if (list is List) {
        for (final e in list) {
          if (e is Map) {
            elements.add(CarnetElement.fromMap(e.cast<String, dynamic>()));
          }
        }
      }
    }
    return CarnetPage(
      id: id,
      kind: CarnetKind.of(d['kind'] as String?),
      rawKind: d['kind'] as String?,
      createdAt: _date(d['createdAt']),
      updatedAt: _date(d['updatedAt']),
      text: d['text'] as String? ?? '',
      feeling: d['feeling'] as String? ?? '',
      step: d['step'] as String? ?? '',
      title: d['title'] as String? ?? '',
      paper: paper,
      elements: elements,
      favorite: d['favorite'] as bool? ?? false,
      arrivedAt: _date(d['arrivedAt']),
      legacy: page is! Map,
      practiceCounted: d['practiceCounted'] as bool? ?? false,
    );
  }

  /// Document Firestore (sans `createdAt`, géré à la création).
  Map<String, dynamic> toData() => {
        'kind': kind.value,
        'text': text.trim(),
        'feeling': feeling.trim(),
        'step': step.trim(),
        'page': {
          'paper': paper ?? 'uni',
          'elements': [for (final e in elements) e.toMap()],
        },
        'favorite': favorite,
        if (practiceCounted) 'practiceCounted': true,
      };

  /// Brouillon gardé sur le téléphone.
  Map<String, dynamic> toDraft() => {
        ...toData(),
        if (id != null) 'id': id,
        if (createdAt != null) 'createdAt': createdAt!.millisecondsSinceEpoch,
        if (title.isNotEmpty) 'title': title,
      };

  factory CarnetPage.fromDraft(Map<String, dynamic> d) {
    final page = CarnetPage.fromData(d['id'] as String? ?? '', {
      ...d,
      'createdAt': d['createdAt'] is int
          ? DateTime.fromMillisecondsSinceEpoch(d['createdAt'] as int)
          : null,
    });
    return page.copyWith(clearId: (d['id'] as String?) == null);
  }

  /// `null` tant que la page n'est pas gardée.
  final String? id;
  final CarnetKind kind;

  /// Valeur d'origine du champ `kind` (peut être absente ou inconnue).
  final String? rawKind;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Texte principal (champ `text`).
  final String text;

  /// « Quand j'y pense, je me sens » (manifestation).
  final String feeling;

  /// « Mon petit pas » (manifestation).
  final String step;

  /// Titre d'un ancien écrit, affiché au-dessus du texte.
  final String title;

  /// Papier : `uni`, `points` ou `lignes`.
  final String? paper;
  final List<CarnetElement> elements;

  /// Marque-page.
  final bool favorite;

  /// Date du sceau « C'est arrivé ».
  final DateTime? arrivedAt;

  /// Ancien écrit, sans mise en page du carnet.
  final bool legacy;

  /// La mission « Créer une intention » a déjà été comptée pour cette page.
  final bool practiceCounted;

  bool get arrived => arrivedAt != null;

  /// Rien d'écrit ni de collé.
  bool get isEmpty =>
      text.trim().isEmpty &&
      feeling.trim().isEmpty &&
      step.trim().isEmpty &&
      elements.isEmpty;

  /// Les trois parties de « Je manifeste » sont remplies (mission
  /// « Créer une intention »).
  bool get practiceComplete =>
      kind == CarnetKind.manifestation &&
      text.trim().isNotEmpty &&
      feeling.trim().isNotEmpty &&
      step.trim().isNotEmpty;

  List<CarnetElement> get sortedElements =>
      [...elements]..sort((a, b) => a.order.compareTo(b.order));

  int get nextOrder =>
      elements.fold<int>(0, (m, e) => math.max(m, e.order)) + 1;

  CarnetPage copyWith({
    String? id,
    bool clearId = false,
    CarnetKind? kind,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? text,
    String? feeling,
    String? step,
    String? paper,
    List<CarnetElement>? elements,
    bool? favorite,
    DateTime? arrivedAt,
    bool clearArrived = false,
    bool? practiceCounted,
  }) =>
      CarnetPage(
        id: clearId ? null : (id ?? this.id),
        kind: kind ?? this.kind,
        rawKind: rawKind,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        text: text ?? this.text,
        feeling: feeling ?? this.feeling,
        step: step ?? this.step,
        title: title,
        paper: paper ?? this.paper,
        elements: elements ?? this.elements,
        favorite: favorite ?? this.favorite,
        arrivedAt: clearArrived ? null : (arrivedAt ?? this.arrivedAt),
        legacy: legacy,
        practiceCounted: practiceCounted ?? this.practiceCounted,
      );

  /// Va dans le widget de l'écran d'accueil ? Jamais un ressenti, jamais
  /// une gratitude (règle d'avant), jamais une page libre sans texte.
  static bool showInWidget(Map<String, dynamic> data) {
    final kind = data['kind'];
    if (kind == 'ressenti' || kind == 'gratitude') return false;
    final text = data['text'];
    if (kind == 'libre' && (text is! String || text.trim().isEmpty)) {
      return false;
    }
    return true;
  }
}

DateTime? _date(Object? v) {
  if (v is DateTime) return v;
  // Timestamp Firestore, sans importer cloud_firestore ici.
  try {
    final d = (v as dynamic)?.toDate();
    if (d is DateTime) return d;
  } catch (_) {}
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  return null;
}

/// « 26 décembre », « 1er décembre ».
String carnetDate(DateTime d) {
  const months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];
  final now = DateTime.now();
  final day = d.day == 1 ? '1er' : '${d.day}';
  final year = d.year == now.year ? '' : ' ${d.year}';
  return '$day ${months[d.month - 1]}$year';
}
