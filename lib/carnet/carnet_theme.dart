import 'dart:async';
import 'dart:convert';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/schema/users_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Carnet de rêves (« Je manifeste ») : couleurs, listes et images lues dans
/// `assets/jsons/phil_carnet.json`, livré par Studio. Aucune couleur du
/// carnet n'est écrite en dur dans les écrans : tout passe par [CarnetLook].
/// Voir docs/phil/manifester/FICHE.md.

const kCarnetDir = 'assets/images/carnet';
const _jsonPath = 'assets/jsons/phil_carnet.json';

Color _hex(String v) =>
    Color(int.parse('ff${v.replaceFirst('#', '')}', radix: 16));

/// Couleur d'un carnet (`carnets` du JSON).
@immutable
class CarnetColor {
  const CarnetColor({
    required this.id,
    required this.nom,
    required this.toile,
    required this.trancheEtBarre,
    required this.trame,
    required this.elastique,
    required this.signetEtCire,
    required this.cireCreux,
    required this.cireRelief,
    required this.dorure,
  });

  factory CarnetColor.fromJson(Map<String, dynamic> j) => CarnetColor(
        id: j['id'] as String,
        nom: j['nom'] as String,
        toile: _hex(j['toile'] as String),
        trancheEtBarre: _hex(j['tranche_et_barre'] as String),
        trame: _hex(j['trame'] as String),
        elastique: _hex(j['elastique'] as String),
        signetEtCire: _hex(j['signet_et_cire'] as String),
        cireCreux: _hex(j['cire_creux'] as String),
        cireRelief: _hex(j['cire_relief'] as String),
        dorure: _hex(j['dorure'] as String),
      );

  final String id;
  final String nom;
  final Color toile;
  final Color trancheEtBarre;
  final Color trame;
  final Color elastique;
  final Color signetEtCire;
  final Color cireCreux;
  final Color cireRelief;
  final Color dorure;

  static CarnetColor lerp(CarnetColor a, CarnetColor b, double t) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return CarnetColor(
      id: t < 0.5 ? a.id : b.id,
      nom: t < 0.5 ? a.nom : b.nom,
      toile: l(a.toile, b.toile),
      trancheEtBarre: l(a.trancheEtBarre, b.trancheEtBarre),
      trame: l(a.trame, b.trame),
      elastique: l(a.elastique, b.elastique),
      signetEtCire: l(a.signetEtCire, b.signetEtCire),
      cireCreux: l(a.cireCreux, b.cireCreux),
      cireRelief: l(a.cireRelief, b.cireRelief),
      dorure: l(a.dorure, b.dorure),
    );
  }
}

/// Fond derrière le carnet (`fonds` du JSON).
@immutable
class CarnetBackground {
  const CarnetBackground({
    required this.id,
    required this.nom,
    required this.fond,
    required this.feuillage,
    required this.texte,
    required this.texte2,
  });

  factory CarnetBackground.fromJson(Map<String, dynamic> j) => CarnetBackground(
        id: j['id'] as String,
        nom: j['nom'] as String,
        fond: _hex(j['fond'] as String),
        feuillage: _hex(j['feuillage'] as String),
        texte: _hex(j['texte'] as String),
        texte2: _hex(j['texte_2'] as String),
      );

  final String id;
  final String nom;
  final Color fond;
  final Color feuillage;
  final Color texte;
  final Color texte2;

  static CarnetBackground lerp(
      CarnetBackground a, CarnetBackground b, double t) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return CarnetBackground(
      id: t < 0.5 ? a.id : b.id,
      nom: t < 0.5 ? a.nom : b.nom,
      fond: l(a.fond, b.fond),
      feuillage: l(a.feuillage, b.feuillage),
      texte: l(a.texte, b.texte),
      texte2: l(a.texte2, b.texte2),
    );
  }
}

/// Image livrée : taille en points et décalage du dessin dans l'image.
@immutable
class CarnetImage {
  const CarnetImage(this.path, this.size, this.origin);

  final String path;
  final Size size;
  final Offset origin;
}

/// Mot à coller (`mots` du JSON). `fond` et `couleur` valent une couleur ou
/// `toile` (couleur du carnet).
@immutable
class CarnetWord {
  const CarnetWord(this.texte, this.fond, this.couleur);

  final String texte;
  final String fond;
  final String couleur;

  Color background(CarnetColor c) => fond == 'toile' ? c.toile : _hex(fond);
  Color ink(CarnetColor c) => couleur == 'toile' ? c.toile : _hex(couleur);
}

/// Papier de la page.
@immutable
class CarnetPaper {
  const CarnetPaper(this.id, {this.step = 0, this.radius = 0});

  final String id;
  final double step;
  final double radius;
}

/// Tout le contenu de `phil_carnet.json`.
class CarnetCatalog {
  CarnetCatalog._(Map<String, dynamic> j) {
    final fixed = (j['couleurs_fixes'] as Map).cast<String, String>();
    page = _hex(fixed['page']!);
    tranche1 = _hex(fixed['tranche_1']!);
    tranche2 = _hex(fixed['tranche_2']!);
    margeGauche = _hex(fixed['marge_gauche']!);
    encre = _hex(fixed['encre_manuscrite']!);
    texteImprime = _hex(fixed['texte_imprime']!);
    texteSecondaire = _hex(fixed['texte_secondaire']!);
    filet = _hex(fixed['filet']!);
    points = _hex(fixed['points']!);
    pochette = _hex(fixed['pochette']!);
    dorureSurClair = _hex(fixed['dorure_sur_clair']!);
    carnets = [
      for (final c in j['carnets'] as List)
        CarnetColor.fromJson((c as Map).cast<String, dynamic>()),
    ];
    fonds = [
      for (final c in j['fonds'] as List)
        CarnetBackground.fromJson((c as Map).cast<String, dynamic>()),
    ];
    final d = (j['par_defaut'] as Map).cast<String, String>();
    defaultCarnet = d['carnet']!;
    defaultFond = d['fond']!;
    defaultDorure = d['dorure']!;
    defaultPaper = d['papier']!;
    final t = (j['timbres'] as Map).cast<String, dynamic>();
    stampsStart = (t['au_depart'] as List).cast<String>();
    stampsToEarn = (t['a_gagner'] as List).cast<String>();
    dorures = (j['dorures'] as List).cast<String>();
    papers = [
      for (final p in j['papiers'] as List)
        CarnetPaper(
          (p as Map)['id'] as String,
          step: (p['pas'] as num?)?.toDouble() ?? 0,
          radius: (p['rayon'] as num?)?.toDouble() ?? 0,
        ),
    ];
    tornPaperColors = [
      for (final c in j['papiers_dechires'] as List) _hex(c as String),
    ];
    ribbonColors = [for (final c in j['rubans'] as List) _hex(c as String)];
    words = [
      for (final w in j['mots'] as List)
        CarnetWord((w as Map)['texte'] as String, w['fond'] as String,
            w['couleur'] as String),
    ];
    images = {
      for (final e in (j['images'] as Map).entries)
        e.key as String: CarnetImage(
          '$kCarnetDir/${(e.value as Map)['image']}',
          Size(((e.value as Map)['taille'] as List)[0].toDouble(),
              ((e.value as Map)['taille'] as List)[1].toDouble()),
          Offset(((e.value as Map)['origine'] as List)[0].toDouble(),
              ((e.value as Map)['origine'] as List)[1].toDouble()),
        ),
    };
    _capybara();
  }

  /// Phil' est un capybara (docs/phil/app/FICHE.md) : son emblème remplace
  /// l'ourson sur la couverture et dans la cire du sceau, et les timbres
  /// sont ceux de `assets/images/capy/`. Les noms ne changent pas : les
  /// pages déjà écrites gardent leurs timbres.
  void _capybara() {
    const dossier = 'assets/images/capy';
    // Couverture : la taille est donnée par `CarnetDorure.taille`.
    images['dorure_phil'] = const CarnetImage(
        '$dossier/embleme.webp', Size(360.0, 307.0), Offset.zero);
    // Sceau : 51 × 43 à (27, 30) dans un sceau de 104, soit dans le carré
    // de 240 du fichier (la cire y fait 224,3).
    images['sceau_3_relief'] = const CarnetImage(
        '$dossier/embleme.webp', Size(110.0, 92.7), Offset(64.9, 72.0));
    for (final nom in const [
      'calme',
      'confiance',
      'amour',
      'dev',
      'carriere',
      'foi',
      'general',
      'sarcasme',
    ]) {
      images['timbre_$nom'] = CarnetImage(
          '$dossier/timbre_$nom.webp', const Size(180.0, 222.0), Offset.zero);
    }
    // Pas de timbre « favoris » en capybara : provisoire, celui de l'amour
    // (voir le journal, « Pour Studio »).
    images['timbre_favoris'] = const CarnetImage(
        '$dossier/timbre_amour.webp', Size(180.0, 222.0), Offset.zero);
  }

  static CarnetCatalog? _loaded;
  static CarnetCatalog? get loaded => _loaded;

  static Future<CarnetCatalog> load() async {
    if (_loaded != null) return _loaded!;
    final raw = await rootBundle.loadString(_jsonPath);
    return _loaded = parse(raw);
  }

  static CarnetCatalog parse(String raw) =>
      CarnetCatalog._((jsonDecode(raw) as Map).cast<String, dynamic>());

  late final Color page;
  late final Color tranche1;
  late final Color tranche2;
  late final Color margeGauche;
  late final Color encre;
  late final Color texteImprime;
  late final Color texteSecondaire;
  late final Color filet;
  late final Color points;
  late final Color pochette;
  late final Color dorureSurClair;
  late final List<CarnetColor> carnets;
  late final List<CarnetBackground> fonds;
  late final String defaultCarnet;
  late final String defaultFond;
  late final String defaultDorure;
  late final String defaultPaper;
  late final List<String> stampsStart;
  late final List<String> stampsToEarn;
  late final List<String> dorures;
  late final List<CarnetPaper> papers;
  late final List<Color> tornPaperColors;
  late final List<Color> ribbonColors;
  late final List<CarnetWord> words;
  late final Map<String, CarnetImage> images;

  /// Les cinq plantes de l'herbier (`herbier_*`).
  List<String> get herbier => [
        for (final k in images.keys)
          if (k.startsWith('herbier_')) k,
      ];

  CarnetColor carnet(String? id) => carnets.firstWhere((c) => c.id == id,
      orElse: () => carnets.firstWhere((c) => c.id == defaultCarnet));

  CarnetBackground fond(String? id) => fonds.firstWhere((c) => c.id == id,
      orElse: () => fonds.firstWhere((c) => c.id == defaultFond));

  String dorure(String? id) => dorures.contains(id) ? id! : defaultDorure;

  CarnetPaper paper(String? id) => papers.firstWhere((p) => p.id == id,
      orElse: () => papers.firstWhere((p) => p.id == defaultPaper));

  CarnetImage image(String key) => images[key]!;
}

/// Couleurs du carnet affiché : carnet, fond et couleurs fixes.
@immutable
class CarnetLook {
  const CarnetLook(this.catalog, this.carnet, this.fond);

  final CarnetCatalog catalog;
  final CarnetColor carnet;
  final CarnetBackground fond;

  static CarnetLook lerp(CarnetLook a, CarnetLook b, double t) => CarnetLook(
        b.catalog,
        CarnetColor.lerp(a.carnet, b.carnet, t),
        CarnetBackground.lerp(a.fond, b.fond, t),
      );
}

/// Choix de l'utilisateur : couleur du carnet, fond, dorure, titre et
/// prénom de la couverture. Enregistré dans `users.carnet` (et sur le
/// téléphone pour l'ouverture hors ligne).
@immutable
class CarnetChoice {
  const CarnetChoice({
    required this.carnet,
    required this.fond,
    required this.dorure,
    this.titre,
    this.prenom,
    this.coverOffered = false,
  });

  factory CarnetChoice.fromMap(Map<String, dynamic> m) => CarnetChoice(
        carnet: m['carnet'] as String? ?? '',
        fond: m['fond'] as String? ?? '',
        dorure: m['dorure'] as String? ?? '',
        titre: m['titre'] as String?,
        prenom: m['prenom'] as String?,
        coverOffered: m['couvertureProposee'] as bool? ?? false,
      );

  final String carnet;
  final String fond;
  final String dorure;

  /// Titre de la couverture (« Carnet de rêves » si vide).
  final String? titre;

  /// Prénom sous le titre (prénom du compte si vide).
  final String? prenom;

  /// « Ma couverture » a déjà été proposée après la première page.
  final bool coverOffered;

  Map<String, dynamic> toMap() => {
        'carnet': carnet,
        'fond': fond,
        'dorure': dorure,
        if (titre != null) 'titre': titre,
        if (prenom != null) 'prenom': prenom,
        'couvertureProposee': coverOffered,
      };

  CarnetChoice copyWith({
    String? carnet,
    String? fond,
    String? dorure,
    String? titre,
    String? prenom,
    bool? coverOffered,
  }) =>
      CarnetChoice(
        carnet: carnet ?? this.carnet,
        fond: fond ?? this.fond,
        dorure: dorure ?? this.dorure,
        titre: titre ?? this.titre,
        prenom: prenom ?? this.prenom,
        coverOffered: coverOffered ?? this.coverOffered,
      );

  @override
  bool operator ==(Object other) =>
      other is CarnetChoice &&
      other.carnet == carnet &&
      other.fond == fond &&
      other.dorure == dorure &&
      other.titre == titre &&
      other.prenom == prenom &&
      other.coverOffered == coverOffered;

  @override
  int get hashCode =>
      Object.hash(carnet, fond, dorure, titre, prenom, coverOffered);
}

const kCarnetDefaultTitle = 'Carnet de rêves';
const kCarnetTitleMax = 24;

/// Choix du carnet de l'utilisateur, partagé par tous les écrans.
class CarnetPrefs extends ChangeNotifier {
  CarnetPrefs._();

  static final instance = CarnetPrefs._();

  static const _storageKey = 'carnet_choice';

  CarnetCatalog? _catalog;
  CarnetChoice? _choice;

  CarnetCatalog? get catalog => _catalog;

  CarnetChoice get choice =>
      _choice ??
      CarnetChoice(
        carnet: _catalog?.defaultCarnet ?? '',
        fond: _catalog?.defaultFond ?? '',
        dorure: _catalog?.defaultDorure ?? '',
      );

  CarnetLook? get look => _catalog == null
      ? null
      : CarnetLook(_catalog!, _catalog!.carnet(choice.carnet),
          _catalog!.fond(choice.fond));

  String get dorure => _catalog?.dorure(choice.dorure) ?? '';

  String get title {
    final t = choice.titre?.trim() ?? '';
    return t.isEmpty ? kCarnetDefaultTitle : t;
  }

  String get prenom {
    final p = choice.prenom?.trim() ?? '';
    if (p.isNotEmpty) return p;
    final name = currentUserDisplayName.trim();
    return name.isEmpty ? '' : name.split(' ').first;
  }

  Future<void> load() async {
    _catalog ??= await CarnetCatalog.load();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && _choice == null) {
        _choice = CarnetChoice.fromMap(
            (jsonDecode(raw) as Map).cast<String, dynamic>());
      }
    } catch (_) {}
    notifyListeners();
  }

  /// Document de l'utilisateur mis à jour (autre appareil).
  void onUserDocument(UsersRecord? user) {
    final raw = user?.snapshotData['carnet'];
    if (raw is! Map) return;
    final next = CarnetChoice.fromMap(raw.cast<String, dynamic>());
    if (next == _choice) return;
    _choice = next;
    unawaited(_saveLocal());
    notifyListeners();
  }

  Future<void> choose(CarnetChoice next) async {
    if (next == _choice) return;
    _choice = next;
    notifyListeners();
    await _saveLocal();
    final ref = currentUserReference;
    if (ref != null) {
      // Pas d'attente du serveur : hors ligne, l'écriture part au retour
      // du réseau.
      unawaited(ref.update({'carnet': next.toMap()}).catchError((_) {}));
    }
  }

  Future<void> _saveLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(choice.toMap()));
    } catch (_) {}
  }

  @visibleForTesting
  void debugSet(CarnetCatalog catalog, CarnetChoice? choice) {
    _catalog = catalog;
    _choice = choice;
    notifyListeners();
  }
}

/// Polices du carnet, embarquées dans l'app (assets/fonts).
abstract final class CarnetFonts {
  /// Titres imprimés : Newsreader 500 (italique 400 pour les questions).
  /// Police variable : taille optique égale à la taille du texte.
  static TextStyle printed(double size, Color color,
      {bool italic = false, FontWeight? weight, double? height}) {
    final w = weight ?? (italic ? FontWeight.w400 : FontWeight.w500);
    return TextStyle(
      fontFamily: 'Newsreader',
      fontSize: size,
      color: color,
      fontWeight: w,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontVariations: [
        FontVariation('wght', w.value.toDouble()),
        FontVariation('opsz', size.clamp(6.0, 72.0)),
      ],
      height: height,
      letterSpacing: 0,
    );
  }

  /// Ce que la personne écrit : La Belle Aurore.
  static TextStyle hand(double size, Color color, {double? height}) =>
      TextStyle(
        fontFamily: 'La Belle Aurore',
        fontSize: size,
        color: color,
        height: height,
        letterSpacing: 0,
      );
}

/// Image blanche livrée, teintée dans l'app (dorures, sceau, rubans,
/// papiers déchirés, feuillage, trame).
class TintedImage extends StatelessWidget {
  const TintedImage(
    this.path, {
    super.key,
    required this.color,
    this.width,
    this.height,
    this.fit = BoxFit.fill,
  });

  final String path;
  final Color color;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        color: color,
        colorBlendMode: BlendMode.modulate,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
      );
}
