import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import '/backend/daily_missions.dart';
import '/backend/phil_coins.dart';
import '/backend/phil_shop.dart';
import '/components/accueil_v2/phil_room.dart';
import '/components/accueil_v2/home_v2_style.dart';
import '/components/accueil_v2/phil_rig.dart';
import '/custom_code/phil_haptics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

export '/components/accueil_v2/home_v2_style.dart'
    show HomeDecor, homeDecor, loadHomeDecor, nextHomeDecor;

/// Accueil entièrement affiché (voir [DailyGoalsHome.reveal]).
const kHomeRevealAll = 3;

/// Arrivée du décor et de Phil' à l'entrée dans l'app (première visite).
const kHomeLanding = Duration(milliseconds: 1800);

/// Écart entre l'apparition de deux missions.
const kHomeMissionStagger = Duration(milliseconds: 280);

/// Onglet Accueil (v2) : Phil' dans son décor, son humeur, et les missions
/// du jour. Écran validé par Antoine le 23 décembre 2026, voir
/// `docs/phil/accueil/FICHE.md`.
///
/// Le moteur des missions ne change pas ([DailyMissions]) : toucher une
/// carte ouvre l'exercice ([onOpenMission]).
class DailyGoalsHome extends StatefulWidget {
  const DailyGoalsHome({
    super.key,
    required this.firstName,
    required this.onOpenMission,
    this.topInset = 0.0,
    this.bottomInset = 0.0,
    this.reveal = kHomeRevealAll,
  });

  final String firstName;
  final ValueChanged<DailyMission> onOpenMission;

  /// Arrivée dans l'app (première visite) : les éléments apparaissent un à
  /// un. 0 rien, 1 le décor et Phil', 2 sa bulle, 3 l'humeur et les
  /// missions ([kHomeRevealAll]).
  final int reveal;

  /// Gardé pour l'introduction. L'accueil v2 se cale lui-même sous la barre
  /// d'état (les mesures de la fiche commencent sous elle).
  final double topInset;

  /// Marge du bas de la liste (barre de navigation posée dessus).
  final double bottomInset;

  @override
  State<DailyGoalsHome> createState() => _DailyGoalsHomeState();
}

/// Ce que l'accueil a montré la dernière fois : au retour sur l'accueil
/// après une mission, la jauge monte depuis là et Phil' change d'humeur.
int? _shownDone;
int? _shownPoints;
String? _shownDay;

class _DailyGoalsHomeState extends State<DailyGoalsHome> {
  final _phil = PhilController();
  final _random = math.Random();
  Timer? _gestureTimer;

  /// Missions faites affichées (humeur de Phil').
  int _moodDone = 0;

  /// Points de la jauge : la jauge anime vers [_gaugePoints].
  int _gaugePoints = 0;

  /// Pastille « +15 » : son identifiant relance l'animation.
  int _gainId = 0;
  int _gain = 0;

  /// Mission accomplie en cours d'affichage (jauge, pièces, saut).
  bool _celebrating = false;
  bool _petting = false;
  bool _arrived = false;
  int _sequence = 0;

  @override
  void initState() {
    super.initState();
    unawaited(PhilCoins.instance.load());
    unawaited(PhilShop.instance.load());
    PhilShop.instance.addListener(_onShop);
    unawaited(PhilAnimationData.load());
    _scheduleGesture();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final decor in HomeDecor.values) {
      precacheImage(AssetImage(decor.image), context);
    }
  }

  void _onShop() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    PhilShop.instance.removeListener(_onShop);
    _gestureTimer?.cancel();
    _sequence++;
    _phil.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  PhilMood get _mood => PhilMood.of(_moodDone, kDailyMissions.length);

  /// Gestes de Phil' au repos : toutes les 4 à 8 s s'il va bien, une tête
  /// penchée toutes les 8 à 12 s (en gardant son visage) s'il est triste
  /// ou ronchon.
  void _scheduleGesture() {
    _gestureTimer?.cancel();
    final low = _mood.low;
    final seconds =
        low ? 8 + _random.nextDouble() * 4 : 4 + _random.nextDouble() * 4;
    _gestureTimer =
        Timer(Duration(milliseconds: (seconds * 1000).round()), _gesture);
  }

  void _gesture() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (!_celebrating &&
        !_petting &&
        !_still &&
        widget.reveal >= 1 &&
        (route?.isCurrent ?? true) &&
        _phil.current == null) {
      if (_mood.low) {
        _phil.play('tilt_curious', keepFace: true);
      } else {
        final gestures = [
          // Le bras droit tient le parapluie dans la forêt.
          if (homeDecor.value != HomeDecor.foret) 'wave',
          'wink', 'tilt_curious', 'look_up', 'hop',
        ];
        _phil.play(gestures[_random.nextInt(gestures.length)]);
      }
    }
    _scheduleGesture();
  }

  /// On touche Phil' : caresse, vibration légère, puis il revient à son
  /// humeur.
  void _pet() {
    if (_celebrating || widget.reveal < 1) return;
    PhilHaptics.lightImpact();
    _petting = true;
    _phil.play('pet_happy', onDone: () => _petting = false);
  }

  /// Suit l'avancement des missions : au premier affichage, l'état est
  /// montré tel quel ; une mission accomplie depuis lance la jauge, la
  /// pastille de pièces, le saut de joie, puis la nouvelle humeur.
  void _follow(int done, int points) {
    final missions = DailyMissions.instance;
    if (!missions.isReady) return;
    final day = DateUtils.dateOnly(DateTime.now()).toIso8601String();
    if (_shownDone == null || _shownDay != day || done < _shownDone!) {
      // Premier affichage ou nouveau jour : rien à fêter.
      _shownDone = done;
      _shownPoints = points;
      _shownDay = day;
      _moodDone = done;
      _gaugePoints = points;
      return;
    }
    if (!_celebrating) {
      _moodDone = _shownDone!;
      _gaugePoints = _shownPoints!;
    }
    final route = ModalRoute.of(context);
    if (done > _shownDone! && !_celebrating && (route?.isCurrent ?? true)) {
      final gained = points - _shownPoints!;
      _shownDone = done;
      _shownPoints = points;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _celebrate(done, points, gained));
    }
  }

  Future<void> _celebrate(int done, int points, int gained) async {
    final run = ++_sequence;
    bool stopped() => !mounted || run != _sequence;
    _celebrating = true;
    await Future.delayed(const Duration(milliseconds: 450));
    if (stopped()) return;
    // La jauge monte, « +15 » et une pièce apparaissent.
    setState(() {
      _gaugePoints = points;
      _gain = gained;
      _gainId++;
    });
    PhilHaptics.progress(duration: _gaugeFill);
    await Future.delayed(_gaugeFill);
    if (stopped()) return;
    // Saut de joie, puis la nouvelle humeur.
    final jumped = Completer<void>();
    _phil.play('joy_jump', onDone: jumped.complete);
    await jumped.future.timeout(const Duration(seconds: 2), onTimeout: () {});
    if (stopped()) return;
    setState(() => _moodDone = done);
    _celebrating = false;
    _scheduleGesture();
  }

  /// Arrivée sur l'accueil : coucou, à partir de content.
  void _arrive() {
    if (_arrived || widget.reveal < 1 || !DailyMissions.instance.isReady) {
      return;
    }
    _arrived = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_mood.low && !_celebrating && !_still) {
        if (homeDecor.value != HomeDecor.foret) {
          _phil.play('wave');
        }
      }
    });
  }

  void _openMore() {
    PhilHaptics.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _MoreSheet(
        onOpen: (mission) {
          Navigator.of(context).pop();
          widget.onOpenMission(mission);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Texte système agrandi : jusqu'à +20 % sur cet écran dessiné au point
    // près (au-delà, les titres couperaient le décor).
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: ValueListenableBuilder<HomeDecor>(
        valueListenable: homeDecor,
        builder: (context, decor, _) => ListenableBuilder(
          listenable: DailyMissions.instance,
          builder: (context, _) => _build(context, decor),
        ),
      ),
    );
  }

  Widget _build(BuildContext context, HomeDecor decor) {
    final missions = DailyMissions.instance;
    final today = kDailyMissions;
    final done = today.where(missions.isDone).length;
    _follow(done, missions.points);
    _arrive();

    final media = MediaQuery.of(context);
    final width = media.size.width;
    final k = width / kHomeV2Width;
    final safeTop = media.padding.top;
    final reveal = widget.reveal;
    final mood = _mood;
    final scrollTop = safeTop + kHomeV2ScrollTop * k;
    final still = _still;

    // Phil' et son parapluie, aux mesures de la maquette × k.
    final philRect =
        Rect.fromLTWH(117.4 * k, safeTop + 260.0 * k, 155.2 * k, 169.6 * k);
    // Parapluie : toile de 390 × 502 réduite à 0,8 autour de (195, 428),
    // dans le repère de Phil'.
    final umbrella = decor == HomeDecor.foret
        ? Rect.fromLTWH((195.0 - 195.0 * 0.8 - 117.4) * k,
            (428.0 - 428.0 * 0.8 - 260.0) * k, 390.0 * 0.8 * k, 502.0 * 0.8 * k)
        : null;

    final landing = reveal >= 1 ? 1.0 : 0.0;
    final shop = PhilShop.instance;
    final outfit = shop.layersFor(shop.state.worn);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: decor.darkTop
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: landing),
        duration: still ? Duration.zero : kHomeLanding,
        builder: (context, t, _) {
          final appear = Curves.easeInOut
              .transform(const Interval(0.0, 0.75).transform(t));
          final rise = 320.0 * (1.0 - Curves.easeOutCubic.transform(t));
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // 1-2. Sol, puis le décor calé en haut (sous la barre d'état).
              Positioned.fill(
                child: Opacity(
                  opacity: appear,
                  child: ColoredBox(color: decor.ground),
                ),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                top: 0.0,
                child: Opacity(
                  opacity: appear,
                  child: _Decor(decor: decor, safeTop: safeTop, k: k),
                ),
              ),
              // 3. Pluie de la forêt, flamme du camp.
              if (decor == HomeDecor.foret && !still)
                Positioned(
                  left: 0.0,
                  top: safeTop,
                  width: width,
                  height: 452.0 * k,
                  child: Opacity(opacity: appear, child: _Rain(k: k)),
                ),
              if (decor == HomeDecor.camp)
                Positioned(
                  left: 296.0 * k,
                  top: safeTop + 330.0 * k,
                  width: 68.0 * k,
                  height: 86.0 * k,
                  child: Opacity(opacity: appear, child: _Flame(still: still)),
                ),
              // 4-5. Parapluie (dessiné avec Phil'), Phil', sa bulle.
              Positioned.fromRect(
                rect: philRect,
                child: Transform.translate(
                  offset: Offset(0.0, rise),
                  child: Opacity(
                    opacity: const Interval(0.0, 0.3).transform(t),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _pet,
                      child: PhilRig(
                        key: ValueKey(decor == HomeDecor.foret),
                        face: mood.face,
                        pose: mood.pose,
                        controller: _phil,
                        idleSpeed: mood.low ? 0.7 : 1.0,
                        umbrellaRect: umbrella,
                        still: still,
                        outfit: outfit,
                      ),
                    ),
                  ),
                ),
              ),
              _Bubble(
                text: mood.bubble,
                decor: decor,
                k: k,
                safeTop: safeTop,
                visible: reveal >= 2,
              ),
              // 7. Bas de page qui défile : humeur, titre, missions.
              Positioned(
                left: 0.0,
                right: 0.0,
                top: scrollTop,
                bottom: 0.0,
                child: ClipRect(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: widget.bottomInset),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Appear(
                          visible: reveal >= 3,
                          child: _MoodBlock(
                            decor: decor,
                            mood: mood,
                            points: _gaugePoints,
                            still: still,
                          ),
                        ),
                        const SizedBox(height: 10.0),
                        _Appear(
                          visible: reveal >= 3,
                          child: _MissionsTitle(
                            decor: decor,
                            remaining: today.length - done,
                            onMore: _openMore,
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        for (final (i, mission) in today.indexed)
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 8.0),
                            child: _Appear(
                              visible: reveal >= 3,
                              delay: kHomeMissionStagger * (i + 1),
                              child: _MissionCard(
                                mission: mission,
                                done: missions.isDone(mission),
                                progress: missions.progress(mission),
                                tilt: i.isEven ? -6.0 : 5.0,
                                onTap: () => widget.onOpenMission(mission),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // Pastille de gain, à droite au-dessus du bloc Humeur.
              if (_gain > 0)
                Positioned(
                  right: 16.0,
                  top: scrollTop - 48.0,
                  child: _GainPill(
                      key: ValueKey(_gainId), amount: _gain, still: still),
                ),
            ],
          );
        },
      ),
    );
  }

  static const _gaugeFill = Duration(milliseconds: 900);
}

/// Décor calé sous la barre d'état et prolongé de 70 vers le haut pour la
/// couvrir. Cabane : composée avec les meubles choisis en boutique.
class _Decor extends StatelessWidget {
  const _Decor({required this.decor, required this.safeTop, required this.k});

  final HomeDecor decor;
  final double safeTop;
  final double k;

  @override
  Widget build(BuildContext context) {
    final width = kHomeV2Width * k;
    final height = PhilRoom.height * k;
    final Widget image;
    if (decor == HomeDecor.cabane) {
      image = ListenableBuilder(
        listenable: PhilShop.instance,
        builder: (context, _) => PhilShop.instance.catalog == null
            ? Image.asset(decor.image,
                width: width,
                height: height,
                fit: BoxFit.fill,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium)
            : PhilRoom(pieces: PhilShop.instance.roomWith(null, null), k: k),
      );
    } else {
      image = Image.asset(
        decor.image,
        width: width,
        height: height,
        fit: BoxFit.fill,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
    }
    final top = safeTop + PhilRoom.top * k;
    return SizedBox(
      height: safeTop + 844.0 * k,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
              left: 0.0, top: top, width: width, height: height, child: image),
        ],
      ),
    );
  }
}

/// Bulle de Phil' : cadre blanc, pointe en bas à gauche vers son visage.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.decor,
    required this.k,
    required this.safeTop,
    required this.visible,
  });

  final String text;
  final HomeDecor decor;
  final double k;
  final double safeTop;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final forest = decor == HomeDecor.foret;
    final left = (forest ? 260.0 : 160.0) * k;
    final top = safeTop + (forest ? 282.0 : 224.0) * k;
    final minWidth = (forest ? 124.0 : 136.0) * k;
    final fontSize = forest ? 13.5 : 14.5;
    final screen = MediaQuery.sizeOf(context).width;
    return Positioned(
      left: left,
      top: top,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 600),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: minWidth,
            // Plus longue : la bulle s'élargit vers la droite, sans
            // dépasser la marge de 16.
            maxWidth: math.max(minWidth, screen - 16.0 - left),
            minHeight: 38.0,
          ),
          child: CustomPaint(
            painter: _BubblePainter(
              // Pointe : de x = 189 à 204 (cabane), vers (191, 274).
              tailStart: (forest ? 270.0 : 189.0) * k - left,
              tailEnd: (forest ? 285.0 : 204.0) * k - left,
              tailTip: Offset((forest ? 266.0 : 191.0) * k - left, 12.0),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Padding(
                key: ValueKey(text),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14.0, vertical: 9.0),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: homeV2Text(fontSize, FontWeight.w500, kHomeV2Ink,
                      lineHeight: 20.0),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.tailStart,
    required this.tailEnd,
    required this.tailTip,
  });

  /// Pointe : bord bas de [tailStart] à [tailEnd], sommet à [tailTip] sous
  /// la bulle (dy compté depuis le bas).
  final double tailStart;
  final double tailEnd;
  final Offset tailTip;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(math.min(18.0, size.height / 2))),
      paint,
    );
    final bottom = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(tailStart, bottom - 1.0)
        ..lineTo(tailEnd, bottom - 1.0)
        ..quadraticBezierTo(tailTip.dx + 4.0, bottom + tailTip.dy * 0.5,
            tailTip.dx, bottom + tailTip.dy)
        ..quadraticBezierTo(tailStart + 1.0, bottom + tailTip.dy * 0.45,
            tailStart, bottom - 1.0)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.tailStart != tailStart ||
      old.tailEnd != tailEnd ||
      old.tailTip != tailTip;
}

/// Bloc « Humeur de Phil' » : sticker d'humeur et jauge des points.
class _MoodBlock extends StatelessWidget {
  const _MoodBlock({
    required this.decor,
    required this.mood,
    required this.points,
    required this.still,
  });

  final HomeDecor decor;
  final PhilMood mood;
  final int points;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final total = kDailyGoalPoints;
    final value = total <= 0 ? 0.0 : (points / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        constraints: const BoxConstraints(minHeight: 72.0),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(20, 30, 20, 0.08),
          borderRadius: BorderRadius.circular(26.0),
        ),
        child: Row(
          children: [
            // Sticker de taille 48, centré en (56, 482) : 40 du bord.
            Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 170),
                child:
                    HomeSticker(mood.sticker, key: ValueKey(mood), size: 48.0),
              ),
            ),
            const SizedBox(width: 11.0),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0.0, 11.0, 18.0, 11.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4.0),
                      child: Text(
                        'Humeur de Phil\'',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: homeV2Text(15.0, FontWeight.w500, decor.text,
                            lineHeight: 19.0),
                      ),
                    ),
                    const SizedBox(height: 5.5),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: value),
                      duration: still
                          ? Duration.zero
                          : _DailyGoalsHomeState._gaugeFill,
                      curve: Curves.easeInOutCubic,
                      builder: (context, v, _) => _Gauge(value: v),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Jauge blanche de 24, remplie de corail (une seule couleur), jamais moins
/// de 9 % de large.
class _Gauge extends StatelessWidget {
  const _Gauge({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
      ),
      padding: const EdgeInsets.all(3.0),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: math.max(0.09, value),
        child: Container(
          height: 18.0,
          decoration: BoxDecoration(
            color: const Color(0xFFFF7D66),
            borderRadius: BorderRadius.circular(9.0),
          ),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.fromLTRB(9.0, 4.0, 9.0, 0.0),
          child: Container(
            height: 3.0,
            decoration: BoxDecoration(
              color: const Color(0xFFFFA594),
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
        ),
      ),
    );
  }
}

/// « Encore 3 missions aujourd'hui ! » et le bouton plus.
class _MissionsTitle extends StatelessWidget {
  const _MissionsTitle({
    required this.decor,
    required this.remaining,
    required this.onMore,
  });

  final HomeDecor decor;
  final int remaining;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final text = switch (remaining) {
      <= 0 => 'Tout est fait pour aujourd’hui !',
      1 => 'Encore 1 mission aujourd’hui !',
      _ => 'Encore $remaining missions aujourd’hui !',
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 34.0),
      child: Row(
        children: [
          const SizedBox(width: 22.0),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0.0, -1.5),
              child: Text(
                text,
                maxLines: 2,
                style: homeV2Text(16.5, FontWeight.w700, decor.text,
                    lineHeight: 22.0),
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          Semantics(
            button: true,
            label: 'Autres exercices',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onMore,
              child: Padding(
                // Zone touchable de 44, bouton rond de 26 à x = 340.
                padding: const EdgeInsets.fromLTRB(9.0, 4.0, 9.0, 4.0),
                child: Container(
                  width: 26.0,
                  height: 26.0,
                  decoration: BoxDecoration(
                    color: decor.plus,
                    shape: BoxShape.circle,
                  ),
                  child: CustomPaint(painter: _PlusPainter(decor.text)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 15.0),
        ],
      ),
    );
  }
}

class _PlusPainter extends CustomPainter {
  const _PlusPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    const half = 6.0;
    canvas.drawLine(c.translate(-half, 0), c.translate(half, 0), paint);
    canvas.drawLine(c.translate(0, -half), c.translate(0, half), paint);
  }

  @override
  bool shouldRepaint(_PlusPainter old) => old.color != color;
}

/// Carte d'une mission : sticker dans un carré incliné, nom, pièces, et le
/// bouton en relief qui indique si elle est faite. Toucher la carte ou le
/// bouton ouvre l'exercice.
class _MissionCard extends StatelessWidget {
  const _MissionCard({
    required this.mission,
    required this.done,
    required this.progress,
    required this.tilt,
    required this.onTap,
  });

  final DailyMission mission;
  final bool done;
  final int progress;

  /// Inclinaison du carré, en degrés (−6 puis +5 en alternance).
  final double tilt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final started = mission.target > 1 && progress > 0 && !done;
    return Semantics(
      button: true,
      label: '${mission.shortTitle}${done ? ', faite' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilHaptics.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 72.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(27.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 11.0),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 48.0,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: tilt * math.pi / 180.0,
                      child: Container(
                        width: 48.0,
                        height: 48.0,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBE3EC),
                          borderRadius: BorderRadius.circular(17.0),
                        ),
                      ),
                    ),
                    HomeSticker(missionSticker(mission),
                        size: missionStickerSize(mission)),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        mission.shortTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: homeV2Text(
                            15.0, FontWeight.w600, const Color(0xFF35312D),
                            lineHeight: 20.0),
                      ),
                      if (started)
                        Text(
                          '$progress sur ${mission.target}',
                          style: homeV2Text(
                              12.0, FontWeight.w500, const Color(0xFF8A8680)),
                        ),
                    ],
                  ),
                ),
              ),
              if (!done) ...[
                const SizedBox(width: 4.0),
                Text(
                  '${mission.points}',
                  style: homeV2Text(
                      15.0, FontWeight.w500, const Color(0xFF6D6A66)),
                ),
                const SizedBox(width: 4.5),
                Image.asset(homeSticker('piece_plate'),
                    width: 21.0, height: 21.0),
              ],
              const SizedBox(width: 8.0),
              _CheckButton(done: done),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton en relief de 43 × 42 : gris quand la mission reste à faire, vert
/// quand elle est faite.
class _CheckButton extends StatelessWidget {
  const _CheckButton({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: SizedBox(
        key: ValueKey(done),
        width: 43.0,
        height: 42.0,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      done ? const Color(0xFF459A5B) : const Color(0xFFD6D5D1),
                  borderRadius: BorderRadius.circular(13.0),
                ),
              ),
            ),
            Positioned(
              left: 0.0,
              right: 0.0,
              top: 0.0,
              height: 37.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color:
                      done ? const Color(0xFF5CB873) : const Color(0xFFF0F0EE),
                  borderRadius: BorderRadius.circular(13.0),
                ),
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(25.0),
                    painter: _CheckPainter(
                        done ? Colors.white : const Color(0xFF4FA865)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Tracée dans un carré de 28, affichée à 25.
    canvas.scale(size.width / 28.0);
    canvas.drawPath(
      Path()
        ..moveTo(6.5, 15.0)
        ..lineTo(11.5, 20.5)
        ..lineTo(21.5, 7.5),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color;
}

/// Pastille « +15 » et sa pièce : elle monte de 16 en grossissant de 0,7
/// à 1 (léger dépassement), reste 1,5 s puis s'efface.
class _GainPill extends StatefulWidget {
  const _GainPill({super.key, required this.amount, required this.still});

  final int amount;
  final bool still;

  @override
  State<_GainPill> createState() => _GainPillState();
}

class _GainPillState extends State<_GainPill>
    with SingleTickerProviderStateMixin {
  static const _rise = Duration(milliseconds: 450);
  static const _stay = Duration(milliseconds: 1500);
  static const _fade = Duration(milliseconds: 300);

  late final _controller =
      AnimationController(vsync: this, duration: _rise + _stay + _fade)
        ..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = (_rise + _stay + _fade).inMilliseconds;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final ms = _controller.value * total;
        final p = (ms / _rise.inMilliseconds).clamp(0.0, 1.0);
        final grow = widget.still ? 1.0 : Curves.easeOutBack.transform(p);
        final out =
            ((ms - (_rise + _stay).inMilliseconds) / _fade.inMilliseconds)
                .clamp(0.0, 1.0);
        return Opacity(
          opacity: (1.0 - out) * (widget.still ? 1.0 : p.clamp(0.0, 1.0)),
          child: Transform.translate(
            offset: Offset(0.0, 16.0 * (1.0 - grow)),
            child: Transform.scale(
              scale: 0.7 + 0.3 * grow,
              child: child,
            ),
          ),
        );
      },
      child: Container(
        height: 36.0,
        padding: const EdgeInsets.only(left: 14.0, right: 9.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('+${widget.amount}',
                style: homeV2Text(17.0, FontWeight.w600, kHomeV2Ink)),
            const SizedBox(width: 6.0),
            Image.asset(homeSticker('piece_plate'), width: 23.0, height: 23.0),
          ],
        ),
      ),
    );
  }
}

/// Apparition douce (première visite) : glisse un peu vers le haut en
/// fondu, sa place est gardée.
class _Appear extends StatelessWidget {
  const _Appear({
    required this.visible,
    required this.child,
    this.delay = Duration.zero,
  });

  final bool visible;
  final Duration delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: visible ? 1.0 : 0.0),
      duration:
          visible ? const Duration(milliseconds: 900) + delay : Duration.zero,
      builder: (context, t, child) {
        final total = 900 + delay.inMilliseconds;
        final local = visible
            ? ((t * total - delay.inMilliseconds) / 900).clamp(0.0, 1.0)
            : 0.0;
        final eased = Curves.easeOutCubic.transform(local);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0.0, 14.0 * (1.0 - eased)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Pluie de la forêt (`pluie.json`) : tuiles de 160 pt répétées, chacune
/// décalée de −24 pt, qui défilent de (−24, 160) en 900 ms. Rien sous le
/// parapluie.
class _Rain extends StatefulWidget {
  const _Rain({required this.k});

  final double k;

  @override
  State<_Rain> createState() => _RainState();
}

class _RainState extends State<_Rain> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();
  List<Offset> _drops = const [];

  @override
  void initState() {
    super.initState();
    unawaited(rootBundle.loadString('assets/jsons/phil_pluie.json').then((s) {
      final json = jsonDecode(s) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _drops = [
          for (final d in json['gouttes'] as List)
            Offset(
                ((d as List)[0] as num).toDouble(), (d[1] as num).toDouble()),
        ];
      });
    }));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RainPainter(_controller, _drops, widget.k),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _RainPainter extends CustomPainter {
  _RainPainter(this.animation, this.drops, this.k) : super(repaint: animation);

  final Animation<double> animation;
  final List<Offset> drops;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(k);
    // Zone de pluie : y de 0 à 452, moins le polygone sec sous le parapluie.
    canvas.clipPath(Path.combine(
      PathOperation.difference,
      Path()..addRect(const Rect.fromLTWH(-50, 0, 500, 452)),
      Path()
        ..moveTo(135, 246)
        ..lineTo(324, 246)
        ..lineTo(332, 438)
        ..lineTo(116, 438)
        ..close(),
    ));
    final paint = Paint()
      ..color = const Color(0xFFEAF6F5).withValues(alpha: 0.6)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final t = animation.value;
    for (var tile = -1; tile <= 3; tile++) {
      final dx = -24.0 * tile - 24.0 * t;
      final dy = 160.0 * tile + 160.0 * t;
      for (final d in drops) {
        final p = Offset(d.dx + dx, d.dy + dy);
        canvas.drawLine(p, p.translate(-3.0, 20.0), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RainPainter old) => old.drops != drops || old.k != k;
}

/// Flamme du camp : boucle de 700 ms, échelle 0,94 × 1,07 au milieu,
/// depuis le bas au centre.
class _Flame extends StatefulWidget {
  const _Flame({required this.still});

  final bool still;

  @override
  State<_Flame> createState() => _FlameState();
}

class _FlameState extends State<_Flame> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    if (!widget.still) _controller.repeat();
  }

  @override
  void didUpdateWidget(_Flame old) {
    super.didUpdateWidget(old);
    if (widget.still) {
      _controller.stop();
      _controller.value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          // 0 → 1 → 0 sur la boucle, en douceur.
          final v = _controller.value;
          final p = v < 0.5 ? v * 2 : (1 - v) * 2;
          final e = p * p * (3 - 2 * p);
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(
                1.0 + (0.94 - 1.0) * e, 1.0 + (1.07 - 1.0) * e, 1.0),
            child: child,
          );
        },
        child: Image.asset('$kHomeV2Dir/decors/flamme.png',
            fit: BoxFit.fill, filterQuality: FilterQuality.medium),
      ),
    );
  }
}

/// Feuille du bouton plus : les exercices de l'app qui ne sont pas au
/// programme du jour. Toucher une ligne ouvre l'exercice, sans pièces.
class _MoreSheet extends StatelessWidget {
  const _MoreSheet({required this.onOpen});

  final ValueChanged<DailyMission> onOpen;

  @override
  Widget build(BuildContext context) {
    final today = DailyMissions.instance.today;
    final others = DailyMission.values.where((m) => !today.contains(m));
    final decor = homeDecor.value;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      decoration: BoxDecoration(
        color: decor.ground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28.0)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10.0),
            Center(
              child: Container(
                width: 44.0,
                height: 5.0,
                decoration: BoxDecoration(
                  color: decor.text.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(3.0),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              child: Text('Autres exercices',
                  style: homeV2Text(18.0, FontWeight.w700, decor.text)),
            ),
            const SizedBox(height: 4.0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              child: Text(
                'Pas au programme du jour : ils ne rapportent pas de pièces.',
                style: homeV2Text(
                    13.5, FontWeight.w500, decor.text.withValues(alpha: 0.85)),
              ),
            ),
            const SizedBox(height: 14.0),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
                children: [
                  for (final (i, mission) in others.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onOpen(mission),
                        child: Container(
                          height: 64.0,
                          padding: const EdgeInsets.symmetric(horizontal: 11.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24.0),
                          ),
                          child: Row(
                            children: [
                              SizedBox.square(
                                dimension: 44.0,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Transform.rotate(
                                      angle: (i.isEven ? -6.0 : 5.0) *
                                          math.pi /
                                          180.0,
                                      child: Container(
                                        width: 42.0,
                                        height: 42.0,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFCBE3EC),
                                          borderRadius:
                                              BorderRadius.circular(15.0),
                                        ),
                                      ),
                                    ),
                                    HomeSticker(missionSticker(mission),
                                        size: 31.0),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12.0),
                              Expanded(
                                child: Text(
                                  mission.shortTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: homeV2Text(15.0, FontWeight.w600,
                                      const Color(0xFF35312D)),
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  color: Color(0xFFB5B2AD)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
