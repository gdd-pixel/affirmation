// Phil' le capybara, animé par Rive (docs/phil/app/FICHE.md, point 2).
//
// Trois fichiers, chargés une fois au démarrage (`PhilFichiers.charge`) :
// `phil.riv`, `marchands.riv`, `effets.riv`. Un `Phil` sans planche est de
// face et sait se tourner de trois quarts ; avec une planche (`PhilLit`,
// `Marcelle`, `Cadeau`…), il montre cette planche et sa machine à états.
//
// Les proportions ne changent jamais : la planche est toujours contenue en
// entier dans la boîte donnée, centrée, sans être étirée.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

/// Entrée `humeur` de la machine `Phil`. L'ordre est celui du fichier Rive.
enum PhilHumeur {
  triste,
  ronchon,
  content,
  joyeux,
  auxAnges,
  calme,
  dort,
  fatigue,
  ecrit,
  danse,
  debout,
  marche;

  /// Seulement de trois quarts : il se tourne pour écrire ou marcher.
  bool get deCote => this == ecrit || this == marche;

  /// Nom dans `phil_app.json` et dans les images (`visage_aux_anges`).
  String get cle => this == auxAnges ? 'aux_anges' : name;

  static PhilHumeur? deCle(String cle) {
    for (final h in values) {
      if (h.cle == cle) return h;
    }
    return null;
  }
}

/// Gestes : déclencheurs de la machine `Phil`. Le geste se joue par-dessus
/// l'humeur, puis rend la main.
abstract final class PhilGeste {
  static const coucou = 'coucou';
  static const joie = 'joie';
  static const caresse = 'caresse';
  static const surpris = 'surpris';
  static const baille = 'baille';
  static const mange = 'mange';
  static const oui = 'oui';
  static const non = 'non';
  static const eternue = 'eternue';
  static const essaye = 'essaye';
  static const refuse = 'refuse';
}

/// Ce que Phil' porte. Chaque emplacement est un nom de `kPhilTenues`, ou ''.
@immutable
class PhilTenue {
  const PhilTenue({
    this.chapeau = '',
    this.lunettes = '',
    this.cou = '',
    this.dos = '',
    this.haut = '',
  });

  factory PhilTenue.deMap(Map<String, dynamic>? m) => PhilTenue(
        chapeau: m?['chapeau'] as String? ?? '',
        lunettes: m?['lunettes'] as String? ?? '',
        cou: m?['cou'] as String? ?? '',
        dos: m?['dos'] as String? ?? '',
        haut: m?['haut'] as String? ?? '',
      );

  final String chapeau, lunettes, cou, dos, haut;

  static const rien = PhilTenue();

  Map<String, String> get map => {
        'chapeau': chapeau,
        'lunettes': lunettes,
        'cou': cou,
        'dos': dos,
        'haut': haut,
      };

  PhilTenue avec(String emplacement, String article) {
    final m = map..[emplacement] = article;
    return PhilTenue.deMap(m);
  }

  @override
  bool operator ==(Object other) =>
      other is PhilTenue && mapEquals(other.map, map);

  @override
  int get hashCode => Object.hash(chapeau, lunettes, cou, dos, haut);
}

/// Ordre des vêtements dans le fichier Rive (`TENUES` de `core.js`,
/// `tenues_rive` de `phil_app.json`) : la valeur de l'entrée est le rang.
const kPhilTenues = <String, List<String>>{
  'chapeau': [
    '',
    'bonnet',
    'paille',
    'serviette',
    'couronne',
    'nuit',
    'bandeau',
    'beret',
    'fleur',
    'feuille',
    'casque'
  ],
  'lunettes': ['', 'soleil', 'jaunes', 'coeur', 'rondes', 'masque'],
  'cou': ['', 'echarpe', 'noeud'],
  'dos': ['', 'cape', 'sac'],
  'haut': ['', 'raye', 'mariniere', 'pyjama', 'hoodie', 'tricot'],
};

enum PhilVue { face, cote }

/// Les fichiers Rive, lus une fois.
abstract final class PhilFichiers {
  static final _fichiers = <String, rive.File>{};
  static Future<void>? _chargement;

  /// Moteur de dessin. `Factory.flutter` dessine dans la toile de Flutter :
  /// Phil' suit sans décalage les fondus, découpes et déplacements.
  static rive.Factory get _moteur => rive.Factory.flutter;

  static bool get prets => _fichiers.length == 3;

  static rive.File? de(String nom) => _fichiers[nom];

  static Future<void> charge() => _chargement ??= _charge();

  static Future<void> _charge() async {
    try {
      final pret = await rive.RiveNative.init();
      debugPrint('Phil : moteur Rive $pret');
      for (final nom in const ['phil', 'marchands', 'effets']) {
        final f = await rive.File.asset(
          'assets/rive_animations/$nom.riv',
          riveFactory: _moteur,
        );
        if (f != null) _fichiers[nom] = f;
      }
    } catch (e) {
      debugPrint('Phil : fichiers Rive illisibles ($e)');
    }
  }
}

/// Machine à états de chaque planche.
const _machines = <String, String>{
  'PhilTete': 'Tete',
  'PhilTeteFace': 'Tete',
  'PhilCouche': 'Couche',
  'PhilNage': 'Couche',
  'PhilLit': 'Lit',
  'Flamme': 'Flamme',
  'Cadeau': 'Cadeau',
};

base class _Peintre extends rive.BasicArtboardPainter {
  _Peintre(this.machine) : super(fit: rive.Fit.contain);

  final rive.StateMachine? machine;
  bool pause = false;

  /// Des animations viennent d'être posées à la main : une mise à jour du
  /// dessin est due (sans elle, rien ne bouge à l'écran).
  bool aPoser = false;

  @override
  bool advance(double elapsedSeconds) {
    if (pause) return false;
    final m = machine;
    if (m != null) return m.advanceAndApply(elapsedSeconds);
    if (aPoser) {
      aPoser = false;
      super.advance(0);
    }
    return false;
  }
}

/// Une planche à l'écran : son dessin, sa machine, ses entrées.
class _Planche {
  _Planche(rive.File fichier, this.nom, String? machine, {required bool fige})
      : artboard = fichier.artboard(nom) {
    final a = artboard;
    final m = (a == null || fige)
        ? null
        : a.stateMachine(machine ?? _machines[nom] ?? 'Phil');
    peintre = _Peintre(m);
    if (m == null) return;
    // ignore: deprecated_member_use
    for (final e in m.inputs) {
      entrees[e.name] = e;
    }
  }

  final String nom;
  final rive.Artboard? artboard;
  late final _Peintre peintre;
  final entrees = <String, rive.Input>{};
  final _anims = <String, rive.Animation?>{};

  void met(String nom, Object v) {
    final e = entrees[nom];
    if (e is rive.NumberInput && v is num) {
      e.value = v.toDouble();
    } else if (e is rive.BooleanInput && v is bool) {
      e.value = v;
    }
    peintre.scheduleRepaint();
  }

  void geste(String nom) {
    final e = entrees[nom];
    if (e is rive.TriggerInput) e.fire();
    peintre.scheduleRepaint();
  }

  /// Pose des animations à un instant, dans l'ordre (sans machine à états).
  void pose(Iterable<(String, double)> anims) {
    final a = artboard;
    if (a == null) return;
    for (final (nom, t) in anims) {
      if (!_anims.containsKey(nom)) {
        _anims[nom] = a.animationNamed(nom);
        if (_anims[nom] == null) {
          debugPrint('Phil : animation « $nom » absente de ${this.nom}');
        }
      }
      final anim = _anims[nom];
      if (anim == null) continue;
      anim.time = t;
      anim.apply();
    }
    // Le dessin se met à jour au prochain passage du peintre.
    peintre.aPoser = true;
    peintre.scheduleRepaint();
  }

  void dispose() {
    for (final a in _anims.values) {
      a?.dispose();
    }
    peintre.dispose();
    peintre.machine?.dispose();
    artboard?.dispose();
  }
}

/// Pilote un [Phil] : humeur, gestes, vêtements, regard, parole, demi-tour.
/// Les valeurs données avant que Phil' soit à l'écran sont gardées.
class PhilController {
  final _memoire = <String, Object>{};
  _PhilState? _etat;

  /// De quel côté il est tourné en ce moment.
  PhilVue get vue => _etat?._vue ?? PhilVue.face;

  /// Dernière valeur donnée à une entrée.
  Object? valeur(String nom) => _memoire[nom];

  /// Règle une entrée (nombre ou oui/non) de la machine à états.
  void met(String nom, Object valeur) {
    _memoire[nom] = valeur;
    _etat?._met(nom, valeur);
  }

  void geste(String nom) => _etat?._geste(nom);

  /// Change l'humeur. Pour écrire ou marcher, il se tourne de trois quarts ;
  /// pour le reste, il revient de face.
  void humeur(PhilHumeur h) {
    final e = _etat;
    if (e != null && e._duo) {
      if (h.deCote) {
        e._tourne(PhilVue.cote);
      } else if (e._vue == PhilVue.cote && e.widget.vue != PhilVue.cote) {
        e._tourne(PhilVue.face);
      }
    }
    met('humeur', h.index);
  }

  void tenue(PhilTenue t) {
    t.map.forEach((emplacement, article) {
      final rang = kPhilTenues[emplacement]!.indexOf(article);
      met(emplacement, rang < 0 ? 0 : rang);
    });
  }

  /// Il suit le doigt : de −100 à 100 sur chaque axe.
  void regarde(double x, double y) {
    met('regardX', x.clamp(-100.0, 100.0));
    met('regardY', y.clamp(-100.0, 100.0));
  }

  Timer? _finParole;

  /// La bouche bouge le temps d'une bulle : 45 ms par lettre, 1,2 s au plus.
  void dit(String texte) {
    met('parle', true);
    _finParole?.cancel();
    _finParole = Timer(
      Duration(milliseconds: (texte.length * 45).clamp(0, 1200)),
      () => met('parle', false),
    );
  }

  /// Il se tourne (seulement s'il n'a pas de planche imposée).
  void tourne(PhilVue v) => _etat?._tourne(v);

  /// Pose des animations à un instant (planche figée, `Phil.fige`).
  void pose(Iterable<(String, double)> anims) => _etat?._a?.pose(anims);

  void _oublie() {
    _finParole?.cancel();
  }
}

class Phil extends StatefulWidget {
  const Phil({
    super.key,
    this.controller,
    this.fichier = 'phil',
    this.planche,
    this.machine,
    this.humeur,
    this.tenue,
    this.vue = PhilVue.face,
    this.fige = false,
    this.pose,
    this.label = 'Phil’',
  });

  final PhilController? controller;

  /// `phil`, `marchands` ou `effets`.
  final String fichier;

  /// Planche imposée. Sans elle : `PhilFace`, qui sait se tourner vers `Phil`.
  final String? planche;

  /// Machine à états, si ce n'est pas celle de la planche.
  final String? machine;

  final PhilHumeur? humeur;
  final PhilTenue? tenue;

  /// Côté de départ, et côté de repos : il y revient après avoir agi.
  final PhilVue vue;

  /// Sans machine à états : les animations sont posées à la main par
  /// [PhilController.pose] (tête de la séance de respiration).
  final bool fige;

  /// Animations posées dès l'arrivée, avec [fige].
  final List<(String, double)>? pose;

  /// Lu par les lecteurs d'écran.
  final String label;

  @override
  State<Phil> createState() => _PhilState();
}

class _PhilState extends State<Phil> with SingleTickerProviderStateMixin {
  _Planche? _a; // affichée
  _Planche? _b; // l'autre profil, en pause
  Timer? _prepare;
  late PhilVue _vue = widget.vue;
  // Créé dès initState : une planche seule (flamme, cadeau) ne s'en sert
  // pas, et un contrôleur ne peut pas naître dans dispose.
  late final AnimationController _tour;
  PhilController? _propre;

  PhilController get _c => widget.controller ?? (_propre ??= PhilController());

  bool get _duo => widget.planche == null && widget.fichier == 'phil';

  String _nomPlanche(PhilVue v) =>
      widget.planche ?? (v == PhilVue.cote ? 'Phil' : 'PhilFace');

  @override
  void initState() {
    super.initState();
    _tour = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 305),
    );
    _c._etat = this;
    final f = PhilFichiers.de(widget.fichier);
    if (f == null) return;
    if (widget.humeur != null) _c._memoire['humeur'] = widget.humeur!.index;
    if (widget.tenue != null) _c.tenue(widget.tenue!);
    _a = _Planche(f, _nomPlanche(_vue), widget.machine, fige: widget.fige);
    _c._memoire.forEach(_a!.met);
    if (widget.pose != null) _a!.pose(widget.pose!);
    // L'autre profil est préparé un peu après, pour ne pas ralentir l'arrivée.
    if (_duo) _prepare = Timer(const Duration(milliseconds: 900), _autre);
  }

  @override
  void didUpdateWidget(Phil old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?._etat = null;
      _c._etat = this;
    }
    if (widget.humeur != null && widget.humeur != old.humeur) {
      _c.humeur(widget.humeur!);
    }
    if (widget.tenue != null && widget.tenue != old.tenue) {
      _c.tenue(widget.tenue!);
    }
  }

  @override
  void dispose() {
    _prepare?.cancel();
    if (_c._etat == this) _c._etat = null;
    _propre?._oublie();
    _tour.dispose();
    _a?.dispose();
    _b?.dispose();
    super.dispose();
  }

  _Planche? _autre() {
    if (_b != null || !_duo || !mounted) return _b;
    final f = PhilFichiers.de(widget.fichier);
    if (f == null) return null;
    // L'autre profil que celui qui est affiché.
    final autre = _a?.nom == 'Phil' ? PhilVue.face : PhilVue.cote;
    final b = _Planche(f, _nomPlanche(autre), widget.machine, fige: false)
      ..peintre.pause = true;
    _c._memoire.forEach(b.met);
    return _b = b;
  }

  void _met(String nom, Object v) {
    _a?.met(nom, v);
    _b?.met(nom, v);
  }

  void _geste(String nom) => _a?.geste(nom);

  /// Il s'aplatit une fraction de seconde (95 ms), change de profil, dépasse
  /// un peu puis reprend sa place (210 ms).
  Future<void> _tourne(PhilVue v) async {
    if (!_duo || v == _vue || !mounted) return;
    _vue = v;
    final b = _autre();
    if (b == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _echange();
      return;
    }
    try {
      await _tour
          .animateTo(95 / 305, duration: const Duration(milliseconds: 95))
          .orCancel;
      if (!mounted) return;
      if (_a?.nom != _nomPlanche(_vue)) _echange();
      await _tour
          .animateTo(1, duration: const Duration(milliseconds: 210))
          .orCancel;
      _tour.value = 0;
    } on TickerCanceled {
      // Phil' a quitté l'écran pendant le demi-tour.
    }
  }

  void _echange() {
    final a = _a, b = _b;
    if (a == null || b == null) return;
    a.peintre.pause = true;
    b.peintre.pause = false;
    b.peintre.scheduleRepaint();
    setState(() {
      _a = b;
      _b = a;
    });
  }

  static Matrix4 _forme(double t) {
    const coupe = 95 / 305;
    double sx = 1, sy = 1;
    if (t <= 0 || t >= 1) {
      // au repos
    } else if (t < coupe) {
      final u = Curves.easeIn.transform(t / coupe);
      sx = 1 - 0.28 * u;
      sy = 1 + 0.03 * u;
    } else {
      final u = Curves.easeOut.transform((t - coupe) / (1 - coupe));
      if (u < 0.6) {
        final w = u / 0.6;
        sx = 0.72 + (1.045 - 0.72) * w;
        sy = 1.03 + (0.975 - 1.03) * w;
      } else {
        final w = (u - 0.6) / 0.4;
        sx = 1.045 + (1 - 1.045) * w;
        sy = 0.975 + (1 - 0.975) * w;
      }
    }
    return Matrix4.diagonal3Values(sx, sy, 1);
  }

  @override
  Widget build(BuildContext context) {
    final a = _a;
    final planche = a?.artboard;
    if (a == null || planche == null) return const SizedBox.expand();
    Widget dessin = rive.RiveArtboardWidget(
      key: ValueKey(a.nom),
      artboard: planche,
      painter: a.peintre,
    );
    if (_duo) {
      dessin = AnimatedBuilder(
        animation: _tour,
        builder: (context, child) => Transform(
          // Il pivote autour de ses pieds : 50 % en largeur, 92 % en hauteur.
          alignment: const Alignment(0, 0.84),
          transform: _forme(_tour.value),
          child: child,
        ),
        child: dessin,
      );
    }
    return IgnorePointer(
      child: Semantics(
        image: true,
        label: widget.label,
        child: ExcludeSemantics(child: dessin),
      ),
    );
  }
}
