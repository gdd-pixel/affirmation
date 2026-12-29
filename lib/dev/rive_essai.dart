// Écran d'essai des trois fichiers Rive du capybara (demande H du journal).
//
//   flutter run -t lib/dev/rive_essai.dart
//
// Deux modes :
//  - « Jouer » : une planche, sa machine à états, toutes ses entrées en boutons.
//  - « Planches » : des images figées, calculées pas à pas, à comparer une à
//    une avec le lecteur officiel (voir docs/phil/app/essai_rive/).
//
// Jamais dans une version envoyée sur les stores.
import 'dart:convert';
import 'dart:io' as io;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rive/rive.dart' as rive;

import '/components/capy/phil.dart';
import 'rive_essai_cas.dart';

/// Planche, fichier, machine à états.
const kEssaiPlanches = <(String, String, String)>[
  ('PhilFace', 'phil', 'Phil'),
  ('Phil', 'phil', 'Phil'),
  ('PhilTeteFace', 'phil', 'Tete'),
  ('PhilTete', 'phil', 'Tete'),
  ('PhilCouche', 'phil', 'Couche'),
  ('PhilNage', 'phil', 'Couche'),
  ('PhilLit', 'phil', 'Lit'),
  ('Marcelle', 'marchands', 'Phil'),
  ('Gus', 'marchands', 'Phil'),
  ('Flamme', 'effets', 'Flamme'),
  ('Cadeau', 'effets', 'Cadeau'),
];

const _fond = Color(0xFFCFE0FF);

final _fichiers = <String, rive.File>{};
bool _renduRive = false;
String? _erreur;

Future<void> _charge() async {
  for (final f in _fichiers.values) {
    f.dispose();
  }
  _fichiers.clear();
  _erreur = null;
  for (final nom in const ['phil', 'marchands', 'effets']) {
    try {
      final f = await rive.File.asset(
        'assets/rive_animations/$nom.riv',
        riveFactory: _renduRive ? rive.Factory.rive : rive.Factory.flutter,
      );
      if (f == null) {
        _erreur = '$nom.riv : illisible';
      } else {
        _fichiers[nom] = f;
      }
    } catch (e) {
      _erreur = '$nom.riv : $e';
    }
  }
}

Map<String, String> _reglages = {};

/// Ouvre l'écran d'essai depuis les outils de test de l'app (Réglages) :
/// les trois fichiers Rive, leurs humeurs, vêtements et gestes, et le
/// nombre d'images par seconde.
Future<void> ouvreRiveEssai(BuildContext context) async {
  final navigator = Navigator.of(context);
  final pret = await rive.RiveNative.init();
  debugPrint('Rive : $pret');
  await _charge();
  await PhilFichiers.charge();
  await navigator
      .push(MaterialPageRoute<void>(builder: (context) => const RiveEssai()));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final pret = await rive.RiveNative.init();
  debugPrint('Rive : $pret');
  // Réglages pour les captures : Documents/essai.txt (mode, page, rendu).
  try {
    final dir = await getApplicationDocumentsDirectory();
    final f = io.File('${dir.path}/essai.txt');
    if (f.existsSync()) {
      for (final l in f.readAsLinesSync()) {
        final i = l.indexOf('=');
        if (i > 0)
          _reglages[l.substring(0, i).trim()] = l.substring(i + 1).trim();
      }
    }
  } catch (_) {}
  _renduRive = _reglages['rendu'] == 'rive';
  await _charge();
  await PhilFichiers.charge();
  runApp(const _App());
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
        home: const RiveEssai(),
      );
}

/// Dessine sans avancer : l'image a été calculée avant.
base class _Fige extends rive.BasicArtboardPainter {
  _Fige() : super(fit: rive.Fit.contain);

  @override
  bool advance(double elapsedSeconds) => false;
}

/// Avance la machine à états à chaque image.
base class _Vivant extends rive.BasicArtboardPainter {
  _Vivant(this.machine) : super(fit: rive.Fit.contain);

  final rive.StateMachine? machine;
  bool pause = false;

  @override
  bool advance(double elapsedSeconds) {
    if (pause) return false;
    return machine?.advanceAndApply(elapsedSeconds) ?? false;
  }
}

class RiveEssai extends StatefulWidget {
  const RiveEssai({super.key});

  @override
  State<RiveEssai> createState() => _RiveEssaiState();
}

class _RiveEssaiState extends State<RiveEssai> {
  bool _planches = _reglages['mode'] == 'planches';
  bool _composant = _reglages['mode'] == 'composant';
  int _page = int.tryParse(_reglages['page'] ?? '') ?? 0;
  int _choix = 0;

  // Images par seconde, mesurées sur la dernière seconde.
  final _temps = <FrameTiming>[];
  String _ips = '';

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_mesure);
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_mesure);
    super.dispose();
  }

  void _mesure(List<FrameTiming> t) {
    _temps.addAll(t);
    if (_temps.length < 30) return;
    final debut = _temps.first.timestampInMicroseconds(FramePhase.vsyncStart);
    final fin = _temps.last.timestampInMicroseconds(FramePhase.rasterFinish);
    final duree = (fin - debut) / 1e6;
    var pire = 0, somme = 0;
    for (final f in _temps) {
      final d = f.totalSpan.inMicroseconds;
      somme += d;
      if (d > pire) pire = d;
    }
    final texte = '${(_temps.length / duree).toStringAsFixed(0)} i/s · '
        'moy. ${(somme / _temps.length / 1000).toStringAsFixed(1)} ms · '
        'pire ${(pire / 1000).toStringAsFixed(1)} ms';
    _temps.clear();
    if (mounted) setState(() => _ips = texte);
  }

  Future<void> _changeRendu() async {
    _renduRive = !_renduRive;
    await _charge();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fond,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  // Ouvert depuis les outils de test de l'app : un retour.
                  if (Navigator.of(context).canPop())
                    _Bouton('Fermer', () => Navigator.of(context).pop()),
                  _Bouton(_planches ? 'Jouer' : 'Planches',
                      () => setState(() => _planches = !_planches)),
                  _Bouton(
                      'Phil’', () => setState(() => _composant = !_composant),
                      actif: _composant),
                  _Bouton(_renduRive ? 'Rendu : Rive' : 'Rendu : Flutter',
                      _changeRendu),
                  Expanded(
                    child: Text(_erreur ?? _ips,
                        textAlign: TextAlign.right,
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: 10,
                            color:
                                _erreur == null ? Colors.black87 : Colors.red)),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            Expanded(
              child: _composant
                  ? const _Composant()
                  : _planches
                      ? _Planches(
                          key: ValueKey('p$_page$_renduRive'),
                          page: _page,
                          onPage: (p) => setState(() => _page = p),
                        )
                      : _Jouer(
                          key: ValueKey('j$_choix$_renduRive'),
                          choix: _choix,
                          onChoix: (i) => setState(() => _choix = i),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bouton extends StatelessWidget {
  const _Bouton(this.texte, this.onTap, {this.actif = false});

  final String texte;
  final VoidCallback onTap;
  final bool actif;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Material(
          color: actif ? const Color(0xFF2B2440) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              child: Text(texte,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: actif ? Colors.white : const Color(0xFF2B2440))),
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------- Planches

/// Une image figée : animations posées à un instant, ou machine à états
/// avancée par pas de 1/60 s. Même calcul que le script de comparaison.
class EssaiCas {
  EssaiCas(Map<String, dynamic> j)
      : planche = j['ab'] as String,
        fichier = j['f'] as String,
        machine = j['sm'] as String?,
        anims = [
          for (final a in (j['anims'] as List? ?? const []))
            ((a as List)[0] as String, (a[1] as num).toDouble())
        ],
        valeurs = (j['set'] as Map? ?? const {}).cast<String, dynamic>(),
        gestes = (j['fire'] as List? ?? const []).cast<String>(),
        quand = (j['at'] as num? ?? 0).toDouble(),
        temps = (j['t'] as num? ?? 0).toDouble(),
        nom = j['lab'] as String? ?? '';

  final String planche, fichier, nom;
  final String? machine;
  final List<(String, double)> anims;
  final Map<String, dynamic> valeurs;
  final List<String> gestes;
  final double quand, temps;
}

final kEssaiCas = [
  for (final j in jsonDecode(kEssaiCasJson) as List)
    EssaiCas((j as Map).cast<String, dynamic>())
];

const kEssaiParPage = 12;

class _Planches extends StatelessWidget {
  const _Planches({super.key, required this.page, required this.onPage});

  final int page;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final pages = (kEssaiCas.length / kEssaiParPage).ceil();
    final p = page.clamp(0, pages - 1);
    final cas = kEssaiCas.skip(p * kEssaiParPage).take(kEssaiParPage).toList();
    return Column(
      children: [
        // Grille fixe : 3 colonnes de 130 × 159, lue par le script.
        SizedBox(
          width: 390,
          height: 636,
          child: Wrap(
            children: [
              for (final c in cas) _Cellule(key: ValueKey(c), cas: c),
            ],
          ),
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Bouton('Précédente', () => onPage((p - 1) % pages)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text('${p + 1} / $pages'),
            ),
            _Bouton('Suivante', () => onPage((p + 1) % pages)),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Cellule extends StatefulWidget {
  const _Cellule({super.key, required this.cas});

  final EssaiCas cas;

  @override
  State<_Cellule> createState() => _CelluleState();
}

class _CelluleState extends State<_Cellule> {
  rive.Artboard? _planche;
  rive.StateMachine? _machine;
  final _anims = <rive.Animation>[];
  final _peintre = _Fige();
  String? _souci;

  @override
  void initState() {
    super.initState();
    final c = widget.cas;
    try {
      final p = _planche = _fichiers[c.fichier]?.artboard(c.planche);
      if (p == null) {
        _souci = 'planche absente';
        return;
      }
      for (final (nom, t) in c.anims) {
        final a = p.animationNamed(nom);
        if (a == null) {
          _souci = 'animation « $nom » absente';
          continue;
        }
        a.time = t;
        a.apply();
        _anims.add(a);
      }
      if (c.machine != null) {
        final m = _machine = p.stateMachine(c.machine!);
        if (m == null) {
          _souci = 'machine absente';
          return;
        }
        c.valeurs.forEach((nom, v) {
          if (v is bool) {
            // ignore: deprecated_member_use
            final e = m.boolean(nom);
            if (e == null) _souci = 'entrée « $nom » absente';
            e?.value = v;
          } else {
            // ignore: deprecated_member_use
            final e = m.number(nom);
            if (e == null) _souci = 'entrée « $nom » absente';
            e?.value = (v as num).toDouble();
          }
        });
        const pas = 1 / 60;
        final total = (c.temps * 60).round();
        final tir = (c.quand * 60).round();
        for (var i = 0; i <= total; i++) {
          if (i == tir) {
            for (final g in c.gestes) {
              // ignore: deprecated_member_use
              final e = m.trigger(g);
              if (e == null) _souci = 'geste « $g » absent';
              e?.fire();
            }
          }
          m.advanceAndApply(i == 0 ? 0 : pas);
        }
      } else {
        p.advance(0);
        // ignore: invalid_use_of_internal_member
        p.updatePass();
      }
    } catch (e) {
      _souci = '$e';
    }
  }

  @override
  void dispose() {
    _peintre.dispose();
    for (final a in _anims) {
      a.dispose();
    }
    _machine?.dispose();
    _planche?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _planche;
    return SizedBox(
      width: 130,
      height: 159,
      child: Stack(
        children: [
          if (p != null)
            Positioned.fill(
              child: rive.RiveArtboardWidget(artboard: p, painter: _peintre),
            ),
          if (_souci != null)
            Positioned(
              left: 2,
              right: 2,
              bottom: 2,
              child: Text(_souci!,
                  style: const TextStyle(fontSize: 8, color: Colors.red)),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- Jouer

class _Jouer extends StatefulWidget {
  const _Jouer({super.key, required this.choix, required this.onChoix});

  final int choix;
  final ValueChanged<int> onChoix;

  @override
  State<_Jouer> createState() => _JouerState();
}

class _Vue {
  _Vue(rive.File fichier, String planche, String machine)
      : artboard = fichier.artboard(planche) {
    final m = artboard?.stateMachine(machine);
    peintre = _Vivant(m);
    if (m == null) return;
    // ignore: deprecated_member_use
    for (final e in m.inputs) {
      if (e is rive.NumberInput) nombres[e.name] = e;
      if (e is rive.BooleanInput) bascules[e.name] = e;
      if (e is rive.TriggerInput) gestes[e.name] = e;
    }
  }

  final rive.Artboard? artboard;
  late final _Vivant peintre;
  final nombres = <String, rive.NumberInput>{};
  final bascules = <String, rive.BooleanInput>{};
  final gestes = <String, rive.TriggerInput>{};

  void dispose() {
    peintre.dispose();
    peintre.machine?.dispose();
    artboard?.dispose();
  }
}

class _JouerState extends State<_Jouer> with SingleTickerProviderStateMixin {
  late final (String, String, String) _p = kEssaiPlanches[widget.choix];
  late _Vue _vue;
  _Vue? _autre; // Phil' de face et de trois quarts : il se tourne.
  bool _retourne = false;
  late final AnimationController _tour = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 305));
  int _nombre = 1; // combien de Phil' à la fois, pour la fluidité
  final _ordre = <String>[];

  bool get _duo => _p.$1 == 'PhilFace' || _p.$1 == 'Phil';

  @override
  void initState() {
    super.initState();
    final f = _fichiers[_p.$2];
    if (f == null) return;
    _vue = _Vue(f, _p.$1, _p.$3);
    if (_duo) {
      _autre = _Vue(f, _p.$1 == 'Phil' ? 'PhilFace' : 'Phil', _p.$3)
        ..peintre.pause = true;
    }
    _ordre
      ..addAll(_vue.nombres.keys)
      ..addAll(_vue.bascules.keys);
  }

  @override
  void dispose() {
    _tour.dispose();
    if (_fichiers[_p.$2] != null) {
      _vue.dispose();
      _autre?.dispose();
    }
    super.dispose();
  }

  Iterable<_Vue> get _vues => [_vue, if (_autre != null) _autre!];

  void _nb(String nom, double v) {
    for (final x in _vues) {
      x.nombres[nom]?.value = v;
    }
    setState(() {});
  }

  /// Il s'aplatit (95 ms), change de profil, dépasse puis se pose (210 ms).
  Future<void> _tourne() async {
    final b = _autre;
    if (b == null || _tour.isAnimating) return;
    await _tour.animateTo(95 / 305, duration: const Duration(milliseconds: 95));
    _vue.peintre.pause = true;
    b.peintre.pause = false;
    setState(() {
      _autre = _vue;
      _vue = b;
      _retourne = !_retourne;
    });
    await _tour.animateTo(1, duration: const Duration(milliseconds: 210));
    _tour.value = 0;
  }

  Matrix4 _forme(double t) {
    double sx, sy;
    const coupe = 95 / 305;
    if (t <= 0) {
      sx = 1;
      sy = 1;
    } else if (t < coupe) {
      final u = Curves.easeIn.transform(t / coupe);
      sx = 1 + (0.72 - 1) * u;
      sy = 1 + (1.03 - 1) * u;
    } else {
      final u = Curves.easeOut.transform((t - coupe) / (1 - coupe));
      if (u < 0.6) {
        final v = u / 0.6;
        sx = 0.72 + (1.045 - 0.72) * v;
        sy = 1.03 + (0.975 - 1.03) * v;
      } else {
        final v = (u - 0.6) / 0.4;
        sx = 1.045 + (1 - 1.045) * v;
        sy = 0.975 + (1 - 0.975) * v;
      }
    }
    return Matrix4.diagonal3Values(sx, sy, 1);
  }

  @override
  Widget build(BuildContext context) {
    if (_fichiers[_p.$2] == null || _vue.artboard == null) {
      return Center(child: Text('Planche ${_p.$1} introuvable'));
    }
    final ab = _vue.artboard!;
    final rapport = ab.width / ab.height;
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              for (var i = 0; i < kEssaiPlanches.length; i++)
                Center(
                  child: _Bouton(kEssaiPlanches[i].$1, () => widget.onChoix(i),
                      actif: i == widget.choix),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 300,
          child: LayoutBuilder(builder: (context, c) {
            final vues = <Widget>[];
            for (var i = 0; i < _nombre; i++) {
              vues.add(_UneVue(
                key: ValueKey('${_p.$1}$i$_retourne'),
                fichier: _fichiers[_p.$2]!,
                planche:
                    _retourne ? (_p.$1 == 'Phil' ? 'PhilFace' : 'Phil') : _p.$1,
                machine: _p.$3,
                principale: i == 0 ? _vue : null,
              ));
            }
            final h = _nombre == 1 ? 300.0 : 150.0;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) {
                final x = ((d.localPosition.dx / c.maxWidth) * 200 - 100)
                    .clamp(-100.0, 100.0);
                final y = ((d.localPosition.dy / 300) * 200 - 100)
                    .clamp(-100.0, 100.0);
                for (final v in _vues) {
                  v.nombres['regardX']?.value = x;
                  v.nombres['regardY']?.value = y;
                }
              },
              onPanEnd: (_) {
                for (final v in _vues) {
                  v.nombres['regardX']?.value = 0;
                  v.nombres['regardY']?.value = 0;
                }
              },
              child: Center(
                child: AnimatedBuilder(
                  animation: _tour,
                  builder: (context, child) => Transform(
                    alignment: const Alignment(0, 0.84), // 50 % 92 %
                    transform: _forme(_tour.value),
                    child: child,
                  ),
                  child: Wrap(
                    children: [
                      for (final v in vues)
                        SizedBox(width: h * rapport, height: h, child: v),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            children: [
              Wrap(
                runSpacing: 6,
                children: [
                  for (final g in _vue.gestes.keys)
                    _Bouton(g, () => _vue.gestes[g]?.fire()),
                  if (_duo) _Bouton('↻ se tourne', _tourne, actif: true),
                  _Bouton('× $_nombre', () {
                    setState(() => _nombre = _nombre == 1
                        ? 4
                        : _nombre == 4
                            ? 8
                            : 1);
                  }, actif: _nombre > 1),
                ],
              ),
              const SizedBox(height: 8),
              for (final nom in _ordre)
                if (nom != 'regardX' && nom != 'regardY')
                  _Reglage(
                    nom: nom,
                    valeur: _vue.nombres[nom]?.value,
                    bascule: _vue.bascules[nom]?.value,
                    onNombre: (v) => _nb(nom, v),
                    onBascule: (v) {
                      for (final x in _vues) {
                        x.bascules[nom]?.value = v;
                      }
                      setState(() {});
                    },
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

/// La vue principale est pilotée par les boutons ; les copies (× 4, × 8)
/// servent seulement à mesurer la fluidité avec plusieurs Phil' à l'écran.
class _UneVue extends StatefulWidget {
  const _UneVue({
    super.key,
    required this.fichier,
    required this.planche,
    required this.machine,
    this.principale,
  });

  final rive.File fichier;
  final String planche, machine;
  final _Vue? principale;

  @override
  State<_UneVue> createState() => _UneVueState();
}

class _UneVueState extends State<_UneVue> {
  _Vue? _copie;

  @override
  void initState() {
    super.initState();
    if (widget.principale == null) {
      _copie = _Vue(widget.fichier, widget.planche, widget.machine);
    }
  }

  @override
  void dispose() {
    _copie?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.principale ?? _copie!;
    return rive.RiveArtboardWidget(artboard: v.artboard!, painter: v.peintre);
  }
}

class _Reglage extends StatelessWidget {
  const _Reglage({
    required this.nom,
    required this.valeur,
    required this.bascule,
    required this.onNombre,
    required this.onBascule,
  });

  final String nom;
  final double? valeur;
  final bool? bascule;
  final ValueChanged<double> onNombre;
  final ValueChanged<bool> onBascule;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(nom,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          if (bascule != null)
            Switch(value: bascule!, onChanged: onBascule)
          else ...[
            _Bouton('−', () => onNombre((valeur! - 1).clamp(0, 20))),
            SizedBox(
              width: 34,
              child: Text(valeur!.toStringAsFixed(0),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            _Bouton('+', () => onNombre((valeur! + 1).clamp(0, 20))),
            _Bouton('0', () => onNombre(0)),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------- Le composant de l'app

/// Le composant `Phil` tel que les écrans l'utilisent : de face, il se tourne
/// pour marcher ou écrire, la tête figée de la séance, un marchand, le cadeau.
class _Composant extends StatefulWidget {
  const _Composant();

  @override
  State<_Composant> createState() => _ComposantState();
}

class _ComposantState extends State<_Composant> {
  final _phil = PhilController();
  final _tete = PhilController();
  final _cadeau = PhilController();
  final _gus = PhilController();
  double _t = double.tryParse(_reglages['t'] ?? '') ?? 0;
  PhilHumeur _h = PhilHumeur.content;
  int _tenue = 0;

  static const _tenues = [
    PhilTenue.rien,
    PhilTenue(chapeau: 'bonnet', cou: 'echarpe', haut: 'tricot'),
    PhilTenue(dos: 'cape', lunettes: 'masque'),
    PhilTenue(chapeau: 'paille', lunettes: 'soleil', haut: 'mariniere'),
  ];

  @override
  void initState() {
    super.initState();
    final h = PhilHumeur.deCle(_reglages['humeur'] ?? '');
    if (h != null) {
      _h = h;
      WidgetsBinding.instance.addPostFrameCallback((_) => _phil.humeur(h));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      children: [
        Center(
          child: SizedBox(
            width: 252,
            height: 308,
            child: Phil(controller: _phil, humeur: _h, tenue: _tenues[_tenue]),
          ),
        ),
        Wrap(
          runSpacing: 6,
          children: [
            for (final h in PhilHumeur.values)
              _Bouton(h.cle, () {
                setState(() => _h = h);
                _phil.humeur(h);
              }, actif: h == _h),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          runSpacing: 6,
          children: [
            for (final g in const [
              'coucou', 'joie', 'caresse', 'surpris', 'baille', 'mange', //
              'oui', 'non', 'eternue', 'essaye', 'refuse'
            ])
              _Bouton(g, () => _phil.geste(g)),
            _Bouton(
                '↻ se tourne',
                () => _phil.tourne(
                    _phil.vue == PhilVue.face ? PhilVue.cote : PhilVue.face),
                actif: true),
            _Bouton('tenue ${_tenue + 1}',
                () => setState(() => _tenue = (_tenue + 1) % _tenues.length),
                actif: true),
            _Bouton('il parle', () => _phil.dit('Bonjour, ça va bien ?'),
                actif: true),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(
              width: 140,
              height: 128,
              child: Phil(
                controller: _tete,
                planche: 'PhilTeteFace',
                fige: true,
                pose: [('inspire', _t), ('acc_serviette', 0)],
              ),
            ),
            Expanded(
              child: Slider(
                value: _t,
                max: 4,
                onChanged: (v) {
                  setState(() => _t = v);
                  _tete.pose([('inspire', v), ('acc_serviette', 0)]);
                },
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: () => _gus.geste('coucou'),
              child: SizedBox(
                width: 130,
                height: 159,
                child: Phil(
                    controller: _gus, fichier: 'marchands', planche: 'Gus'),
              ),
            ),
            GestureDetector(
              onTap: () => _cadeau.geste('ouvre'),
              child: SizedBox(
                width: 120,
                height: 175,
                child: Phil(
                    controller: _cadeau, fichier: 'effets', planche: 'Cadeau'),
              ),
            ),
            const SizedBox(
              width: 90,
              height: 110,
              child: Phil(fichier: 'effets', planche: 'Flamme'),
            ),
          ],
        ),
      ],
    );
  }
}
