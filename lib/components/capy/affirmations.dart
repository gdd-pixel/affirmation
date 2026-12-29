import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/daily_missions.dart';
import '/backend/phil_shop.dart';
import '/lecture/paysages.dart';
import 'capy_effets.dart';
import 'capy_tenue.dart';
import 'capy_ui.dart';
import 'phil.dart';

/// Les affirmations (`ECRANS.affirmations` dans
/// `docs/phil/app/prototype/affirmations.js`) : une affirmation à la fois
/// sur le paysage du thème, Phil' en bas. Glisser vers le haut : la
/// suivante. Double toucher ou cœur : aimer.

/// Une affirmation du fil.
@immutable
class CapyAffirmation {
  const CapyAffirmation(
      {required this.texte, this.etiquette, required this.aimee});

  final String texte;

  /// Nom de la catégorie (pastille au-dessus du texte).
  final String? etiquette;
  final bool aimee;
}

/// Coupe un texte centré en lignes de longueurs voisines, comme
/// `text-wrap: balance` : la plus petite largeur qui garde le même nombre
/// de lignes.
class CapyTexteEquilibre extends StatelessWidget {
  const CapyTexteEquilibre(this.texte, {super.key, required this.style});

  final String texte;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final echelle = MediaQuery.textScalerOf(context);
    final sens = Directionality.of(context);
    return LayoutBuilder(builder: (context, c) {
      final max = c.maxWidth;
      int lignes(double largeur) {
        final p = TextPainter(
          text: TextSpan(text: texte, style: style),
          textDirection: sens,
          textScaler: echelle,
        )..layout(maxWidth: largeur);
        final n = p.computeLineMetrics().length;
        p.dispose();
        return n;
      }

      final n = lignes(max);
      var bas = max / 2.0, haut = max;
      if (n > 1) {
        for (var i = 0; i < 9; i++) {
          final m = (bas + haut) / 2.0;
          if (lignes(m) > n) {
            bas = m;
          } else {
            haut = m;
          }
        }
      }
      return Center(
        heightFactor: 1.0,
        child: SizedBox(
          width: n > 1 ? haut : max,
          child: Text(texte, textAlign: TextAlign.center, style: style),
        ),
      );
    });
  }
}

/// Taille d'une affirmation selon sa longueur (prototype, `tailleTexte`) :
/// les plus courtes en grand, les longues tiennent encore au-dessus de Phil'.
double tailleAffirmation(String texte) {
  final n = texte.length;
  return n < 34
      ? 34.0
      : n < 58
          ? 31.0
          : n < 90
              ? 27.5
              : 24.0;
}

class CapyLecture extends StatefulWidget {
  const CapyLecture({
    super.key,
    required this.scene,
    this.eau = false,
    required this.favoris,
    required this.onFil,
    required this.onCategories,
    required this.onThemes,
    required this.count,
    required this.item,
    required this.onLike,
    required this.onChanged,
    this.message,
    this.mission,
  });

  final LandscapeScene scene;

  /// Thème au bord de l'eau (mer, lac) : Phil' nage.
  final bool eau;

  /// Onglet « Favoris » (sinon « Pour toi »).
  final bool favoris;
  final ValueChanged<bool> onFil;
  final VoidCallback onCategories, onThemes;

  final int count;
  final CapyAffirmation Function(int index) item;

  /// Touche le cœur de l'affirmation [index] (aimer ou ne plus aimer).
  final void Function(int index) onLike;

  /// Une nouvelle affirmation est affichée.
  final ValueChanged<int> onChanged;

  /// Texte à la place du fil quand il est vide (hors favoris).
  final String? message;

  /// Mission ouverte depuis l'accueil : son avancement en bas à droite.
  final DailyMission? mission;

  @override
  State<CapyLecture> createState() => _CapyLectureState();
}

class _CapyLectureState extends State<CapyLecture>
    with TickerProviderStateMixin {
  final _phil = PhilController();
  final _nudge = LandscapeNudge();
  final _effets = GlobalKey<CapyEffetsState>();
  final _hasard = math.Random();

  int _i = 0;

  /// Texte qui s'en va, et son sens (1 : vers le haut).
  CapyAffirmation? _ancien;
  int _sens = 1;

  late final _sort = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 200), value: 1.0);
  late final _entre = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 670), value: 1.0);
  late final _coeur = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 350), value: 1.0);
  late final _pastille = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260), value: 1.0);

  /// Glissement en cours, en points du prototype.
  final _doigt = ValueNotifier(0.0);
  Offset? _depart;
  int? _pointeur;
  DateTime _departT = DateTime.now();
  DateTime _dernierTape = DateTime.fromMillisecondsSinceEpoch(0);

  bool _astuce = false;
  final _timers = <Timer>[];
  int _progres = -1;

  bool get _calme => MediaQuery.disableAnimationsOf(context);
  int get _n => widget.count;
  int _dans(int i) => _n == 0 ? 0 : i % _n;
  CapyAffirmation? get _courante => _n == 0 ? null : widget.item(_dans(_i));
  bool get _vide => _n == 0;

  PhilHumeur get _humeur => widget.favoris && _vide
      ? PhilHumeur.triste
      : widget.scene.night
          ? PhilHumeur.calme
          : PhilHumeur.content;

  @override
  void initState() {
    super.initState();
    PhilSons.prepare(
        const ['page_tourne', 'coche', 'toucher', 'caresse', 'onglet']);
    DailyMissions.instance.addListener(_missions);
    PhilShop.instance.addListener(_tenue);
    _progres = _avancement;
    unawaited(_premiereVisite());
  }

  @override
  void didUpdateWidget(CapyLecture ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.favoris != widget.favoris) {
      // Autre onglet : on repart de la première.
      _i = 0;
      _ancien = null;
      _sort.value = 1.0;
      if (!_calme) _entre.forward(from: 0.1);
    } else if (_n > 0 && _i >= _n && widget.favoris) {
      // Un favori retiré : on reste dans la liste.
      _i = _n - 1;
    }
    if (ancien.mission != widget.mission) _progres = _avancement;
    if (!widget.eau &&
        (ancien.favoris != widget.favoris ||
            ancien.scene.night != widget.scene.night ||
            (ancien.count == 0) != _vide)) {
      _phil.humeur(_humeur);
    }
  }

  @override
  void dispose() {
    DailyMissions.instance.removeListener(_missions);
    PhilShop.instance.removeListener(_tenue);
    for (final t in _timers) {
      t.cancel();
    }
    _sort.dispose();
    _entre.dispose();
    _coeur.dispose();
    _pastille.dispose();
    _doigt.dispose();
    _nudge.dispose();
    super.dispose();
  }

  void _tenue() {
    if (mounted && !widget.eau) _phil.tenue(tenueDePhil);
  }

  // --- Mission en cours ---

  int get _avancement {
    final m = widget.mission;
    return m == null ? -1 : DailyMissions.instance.progress(m);
  }

  void _missions() {
    if (!mounted) return;
    final n = _avancement;
    if (n != _progres) {
      _progres = n;
      if (n > 0 && !_calme) _pastille.forward(from: 0.0);
      setState(() {});
    }
  }

  // --- Première visite ---

  static const _cleVisite = 'capy_vue_fil';

  Future<void> _premiereVisite() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_cleVisite) ?? false) return;
      await prefs.setBool(_cleVisite, true);
    } catch (_) {
      return;
    }
    _timers.add(Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _astuce = true);
      _timers.add(Timer(const Duration(milliseconds: 3400), () {
        if (mounted) setState(() => _astuce = false);
      }));
    }));
  }

  // --- Le fil ---

  void _change(int d) {
    if (_n < 2) {
      _phil.geste('non');
      return;
    }
    setState(() {
      _ancien = _courante;
      _sens = d;
      _i = (_i + d) % _n;
      if (_i < 0) _i += _n;
    });
    PhilSons.joue('page_tourne', 0.22, 1.25);
    PhilSons.vib(const [6]);
    if (!_calme) {
      _sort.forward(from: 0.0);
      _entre.forward(from: 0.0);
      // Les collines suivent le texte, puis reviennent.
      _nudge.kick(-d.toDouble());
    }
    if (d > 0 && _hasard.nextDouble() < 0.3) _phil.geste('oui');
    widget.onChanged(_dans(_i));
  }

  /// [force] : double toucher, qui aime sans jamais retirer.
  void _aime({bool force = false, Offset? ou, Offset? bouton}) {
    final a = _courante;
    if (a == null) return;
    final point = ou ?? bouton;
    if (a.aimee) {
      if (force) {
        if (point != null) _effets.currentState?.coeurs(point, 5);
        return;
      }
      PhilSons.vib(const [6]);
      PhilSons.joue('toucher', 0.3);
      widget.onLike(_dans(_i));
      return;
    }
    widget.onLike(_dans(_i));
    if (!_calme) _coeur.forward(from: 0.0);
    PhilSons.joue('coche', 0.4);
    PhilSons.vib(const [8, 20, 14]);
    if (point != null) _effets.currentState?.coeurs(point, 6);
    _phil.geste('joie');
  }

  // --- Le doigt ---

  void _pose(PointerDownEvent e) {
    if (_pointeur != null) return;
    _pointeur = e.pointer;
    _depart = e.localPosition;
    _departT = DateTime.now();
  }

  void _bouge(PointerMoveEvent e) {
    if (e.pointer != _pointeur || _depart == null) return;
    final dy = e.localPosition.dy - _depart!.dy;
    _doigt.value = dy;
    if (!_calme) _nudge.glisse = dy;
  }

  void _leve(PointerEvent e, CapyMesures m, {bool annule = false}) {
    if (e.pointer != _pointeur || _depart == null) return;
    final depart = _depart!;
    final d = e.localPosition - depart;
    final dt = DateTime.now().difference(_departT).inMilliseconds;
    _pointeur = null;
    _depart = null;
    _doigt.value = 0.0;
    _nudge.glisse = 0.0;
    if (annule) return;
    if (d.distance < 8.0 && dt < 450) {
      _tape(depart, m);
      return;
    }
    if (d.dy.abs() > 46.0 || (d.dy.abs() > 18.0 && dt < 260)) {
      _change(d.dy < 0 ? 1 : -1);
    }
  }

  void _tape(Offset p, CapyMesures m) {
    final r = _boitePhil(m);
    if (p.dx > r.left + 30.0 &&
        p.dx < r.right - 30.0 &&
        p.dy > r.top + 40.0 &&
        p.dy < r.bottom) {
      _phil.geste('caresse');
      PhilSons.joue('caresse', 0.3);
      _effets.currentState?.coeurs(p, 3);
      return;
    }
    final t = DateTime.now();
    if (t.difference(_dernierTape).inMilliseconds < 320) {
      _dernierTape = DateTime.fromMillisecondsSinceEpoch(0);
      _aime(force: true, ou: p);
    } else {
      _dernierTape = t;
    }
  }

  /// Le cadre de Phil', dans le repère de l'écran (390 de large).
  Rect _boitePhil(CapyMesures m) {
    final pied = m.h - m.bas - (m.petit ? 172.0 : 184.0);
    return widget.eau
        ? Rect.fromLTWH(195.0 - 105.0, pied + 26.0 - 144.0, 210.0, 144.0)
        : Rect.fromLTWH(195.0 - 86.0, pied + 8.0 - 210.0, 172.0, 210.0);
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final jour = !scene.night;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: jour ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: CapyCadre(
        builder: (context, m) {
          final petit = m.petit;
          final boite = _boitePhil(m);
          final a = _courante;
          return Stack(
            children: [
              Positioned.fill(
                child: LandscapeBackground(
                  scene: scene,
                  nudge: _nudge,
                  capy: true,
                  bas: m.bas,
                ),
              ),
              Positioned.fromRect(
                rect: boite,
                child: widget.eau
                    ? ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black,
                            Colors.black,
                            Color(0x40000000),
                            Color(0x00000000),
                          ],
                          stops: [0.0, 0.56, 0.68, 0.82],
                        ).createShader(r),
                        child: Phil(
                          key: const ValueKey('nage'),
                          controller: _phil,
                          planche: 'PhilNage',
                          label: 'Phil’ nage',
                        ),
                      )
                    : Phil(
                        key: const ValueKey('debout'),
                        controller: _phil,
                        humeur: _humeur,
                        tenue: tenueDePhil,
                      ),
              ),
              // La zone qui glisse : tout l'écran, sous les boutons.
              Positioned.fill(
                child: Semantics(
                  label: a == null
                      ? (widget.favoris ? 'Aucun favori' : widget.message)
                      : '${a.texte} Glisse vers le haut pour la suivante.',
                  onScrollUp: () => _change(1),
                  onScrollDown: () => _change(-1),
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _pose,
                    onPointerMove: _bouge,
                    onPointerUp: (e) => _leve(e, m),
                    onPointerCancel: (e) => _leve(e, m, annule: true),
                  ),
                ),
              ),
              // La pastille de la catégorie.
              Positioned(
                left: 0.0,
                right: 0.0,
                top: m.haut + (petit ? 88.0 : 110.0),
                child: IgnorePointer(
                  child: Center(
                    child: _etiquette(a, scene, jour),
                  ),
                ),
              ),
              // L'affirmation.
              Positioned(
                left: 28.0,
                right: 28.0,
                top: m.haut + (petit ? 134.0 : 160.0),
                height: 230.0,
                child: IgnorePointer(
                  child: ExcludeSemantics(child: _texte(a, scene)),
                ),
              ),
              // L'en-tête.
              Positioned(
                left: 16.0,
                top: m.haut + 22.0,
                child: CapyRond(
                  CapyTrait.plus,
                  label: 'Catégories',
                  onTap: widget.onCategories,
                  enfant:
                      Image.asset(capyIcone('mission_categories'), width: 42.0),
                ),
              ),
              Positioned(
                right: 16.0,
                top: m.haut + 22.0,
                child: CapyRond(
                  CapyTrait.plus,
                  label: 'Thèmes',
                  onTap: widget.onThemes,
                  enfant: Image.asset(capyIcone('mission_theme'), width: 42.0),
                ),
              ),
              Positioned(
                left: 84.0,
                top: m.haut + 23.0,
                child: CapyOnglets(
                  largeur: 222.0,
                  libelles: const ['Pour toi', 'Favoris'],
                  choisi: widget.favoris ? 1 : 0,
                  fond: jour
                      ? const Color(0x1F141E14)
                      : Colors.white.withValues(alpha: 0.18),
                  repos: scene.text,
                  onChoix: (i) => widget.onFil(i == 1),
                ),
              ),
              // Le cœur.
              if (a != null)
                Positioned(
                  left: 157.0,
                  bottom: m.bas + (petit ? 90.0 : 96.0),
                  child: ScaleTransition(
                    scale: TweenSequence<double>([
                      TweenSequenceItem(
                          tween: Tween(begin: 0.8, end: 1.14), weight: 1.0),
                      TweenSequenceItem(
                          tween: Tween(begin: 1.14, end: 1.0), weight: 1.0),
                    ]).animate(_coeur),
                    child: CapyRelief(
                      onTap: () => _aime(
                          bouton: Offset(
                              195.0,
                              m.h -
                                  m.bas -
                                  (petit ? 90.0 : 96.0) -
                                  68.0 +
                                  20.0)),
                      label: a.aimee ? 'Retirer des favoris' : 'Aimer',
                      son: false,
                      width: 76.0,
                      height: 68.0,
                      rayon: 26.0,
                      creux: 6.0,
                      alignment: Alignment.center,
                      child: a.aimee
                          ? Image.asset(capyIcone('mission_likes'), width: 44.0)
                          : const CustomPaint(
                              size: Size.square(44.0),
                              painter: _CoeurVidePainter()),
                    ),
                  ),
                ),
              if (widget.mission case final mission?
                  when !DailyMissions.instance.isDone(mission) &&
                      DailyMissions.instance.isToday(mission))
                Positioned(
                  right: 16.0,
                  bottom: m.bas + (petit ? 100.0 : 106.0),
                  child: IgnorePointer(child: _avance(mission)),
                ),
              if (_astuce)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: m.bas + (petit ? 306.0 : 392.0),
                  child: const IgnorePointer(
                    child: Center(
                      child: CapyEntree.pop(
                        child: CapyBulle(
                          'Glisse vers le haut pour la suivante',
                          queue: CapyQueue.aucune,
                          maxWidth: 320.0,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(child: CapyEffets(key: _effets)),
            ],
          );
        },
      ),
    );
  }

  Widget _etiquette(CapyAffirmation? a, LandscapeScene scene, bool jour) {
    final texte = a?.etiquette ?? (widget.favoris ? 'Mes favoris' : null);
    if (texte == null || (a == null && !widget.favoris)) {
      return const SizedBox(height: 32.0);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: jour ? 0.6 : 0.18),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: SizedBox(
        height: 32.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Center(
            widthFactor: 1.0,
            child: Text(texte,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: capyTexte(14.0, FontWeight.w600, scene.text)),
          ),
        ),
      ),
    );
  }

  TextStyle _style(String t, Color couleur) {
    final z = tailleAffirmation(t);
    return capyTexte(z, FontWeight.w600, couleur, (z * 1.26).round() / z)
        .copyWith(letterSpacing: -0.3);
  }

  Widget _phrase(CapyAffirmation a, Color couleur) => Align(
        alignment: Alignment.topCenter,
        child: CapyTexteEquilibre(a.texte, style: _style(a.texte, couleur)),
      );

  Widget _texte(CapyAffirmation? a, LandscapeScene scene) {
    final couleur = scene.text;
    final Widget contenu;
    if (a == null) {
      contenu = Align(
        alignment: Alignment.topCenter,
        child: widget.favoris
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Ton coin favoris est vide.',
                      textAlign: TextAlign.center,
                      style:
                          capyTexte(24.0, FontWeight.w600, couleur, 31.0 / 24.0)
                              .copyWith(letterSpacing: -0.3)),
                  const SizedBox(height: 10.0),
                  Text(
                      'Touche le cœur d’une affirmation\n'
                      'pour la retrouver ici.',
                      textAlign: TextAlign.center,
                      style:
                          capyTexte(15.5, FontWeight.w500, couleur, 22.0 / 15.5)
                              .copyWith(letterSpacing: -0.3)),
                ],
              )
            : widget.message == null
                ? const SizedBox.shrink()
                : CapyTexteEquilibre(widget.message!,
                    style:
                        capyTexte(24.0, FontWeight.w600, couleur, 31.0 / 24.0)
                            .copyWith(letterSpacing: -0.3)),
      );
    } else {
      contenu = _phrase(a, couleur);
    }
    final ancien = _ancien;
    return ValueListenableBuilder<double>(
      valueListenable: _doigt,
      builder: (context, dy, child) => Opacity(
        opacity: 1.0 - math.min(0.5, dy.abs() / 420.0),
        child:
            Transform.translate(offset: Offset(0.0, dy * 0.35), child: child),
      ),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (ancien != null)
            AnimatedBuilder(
              animation: _sort,
              builder: (context, child) {
                if (_sort.isCompleted) return const SizedBox.shrink();
                final t = Curves.easeIn.transform(_sort.value);
                return Opacity(
                  opacity: 1.0 - t,
                  child: Transform.translate(
                      offset: Offset(0.0, -_sens * 26.0 * t), child: child),
                );
              },
              child: _phrase(ancien, couleur),
            ),
          AnimatedBuilder(
            animation: _entre,
            builder: (context, child) {
              // 110 ms d'attente, puis 560 ms de montée.
              final v =
                  ((_entre.value * 670.0 - 110.0) / 560.0).clamp(0.0, 1.0);
              if (_entre.isCompleted) return child!;
              final t = kCapyGlisse.transform(v);
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                    offset: Offset(0.0, _sens * 34.0 * (1.0 - t)),
                    child: child),
              );
            },
            child: KeyedSubtree(
                key: ValueKey('${widget.favoris}-$_i-${a?.texte}'),
                child: contenu),
          ),
        ],
      ),
    );
  }

  /// Avancement de la mission : « 3/5 » et son icône.
  Widget _avance(DailyMission mission) {
    final n = DailyMissions.instance.progress(mission);
    return ScaleTransition(
      scale: TweenSequence<double>([
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12), weight: 1.0),
        TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 1.0),
      ]).animate(_pastille),
      child: Semantics(
        liveRegion: true,
        label: '${mission.title} : $n sur ${mission.target}',
        child: Container(
          height: 42.0,
          padding: const EdgeInsets.only(left: 6.0, right: 14.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(21.0),
            boxShadow: const [
              BoxShadow(color: kCapyOmbreBlanc, offset: Offset(0.0, 4.0)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(capyIcone('mission_${mission.name}'), width: 32.0),
              const SizedBox(width: 6.0),
              ExcludeSemantics(
                child: Text('$n/${mission.target}',
                    textScaler: TextScaler.noScaling,
                    style: capyTexte(15.0, FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le cœur vide du bouton (`I.coeur`).
class _CoeurVidePainter extends CustomPainter {
  const _CoeurVidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24.0;
    final p = Path()
      ..moveTo(12, 20)
      ..cubicTo(4, 14.5, 2.5, 10, 4.2, 7)
      ..cubicTo(6, 4, 10, 4.3, 12, 7.5)
      ..cubicTo(14, 4.3, 18, 4, 19.8, 7)
      ..cubicTo(21.5, 10, 20, 14.5, 12, 20)
      ..close();
    canvas
      ..save()
      ..scale(k)
      ..drawPath(
          p,
          Paint()
            ..color = const Color(0xFF43301F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Onglets en pastille (« Pour toi / Favoris », « Auto / Jour / Nuit ») :
/// 46 de haut, arrondi 18, l'onglet actif est une pastille blanche qui
/// glisse avec un petit rebond.
class CapyOnglets extends StatelessWidget {
  const CapyOnglets({
    super.key,
    required this.largeur,
    required this.libelles,
    required this.choisi,
    required this.onChoix,
    this.fond = const Color(0x2E141E14),
    this.repos = Colors.white,
  });

  final double largeur;
  final List<String> libelles;
  final int choisi;
  final ValueChanged<int> onChoix;
  final Color fond;

  /// Couleur d'un libellé non choisi.
  final Color repos;

  @override
  Widget build(BuildContext context) {
    final n = libelles.length;
    final w = (largeur - 8.0) / n;
    return Container(
      width: largeur,
      height: 46.0,
      padding: const EdgeInsets.all(4.0),
      decoration:
          BoxDecoration(color: fond, borderRadius: BorderRadius.circular(18.0)),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
            curve: const Cubic(0.34, 1.3, 0.6, 1.0),
            left: w * choisi,
            top: 0.0,
            width: w,
            height: 38.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.0),
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, l) in libelles.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == choisi,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i == choisi) return;
                        PhilSons.joue('onglet', 0.35);
                        PhilSons.vib(const [6]);
                        onChoix(i);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: capyTexte(15.0, FontWeight.w600,
                              i == choisi ? kCapyInk : repos),
                          child: Text(l,
                              maxLines: 1, textScaler: TextScaler.noScaling),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
