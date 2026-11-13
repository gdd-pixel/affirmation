import 'dart:async';
import 'dart:math' as math;

import '/backend/daily_missions.dart';
import '/backend/user_stats.dart';
import '/components/daily_goals_home.dart' show kHomeGrass, kHomeLandscape;
import '/components/phil_speech.dart';
import '/components/phil_style.dart';
import '/components/sad_phil.dart';
import '/custom_code/phil_haptics.dart';
import '/custom_code/widget_status.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Introduction avant l'onboarding : une courte histoire animée, comme une
/// vidéo, qui plonge dans l'univers de Phil'O. Phil' ne va pas bien, les
/// soucis s'accumulent, puis l'app et ses fonctionnalités principales
/// (missions, affirmations, Je manifeste, widget) le rendent serein, et
/// l'utilisateur est invité à commencer.
///
/// Les scènes s'enchaînent seules (barre de progression en haut, comme une
/// story) ; toucher à droite passe à la suivante, à gauche revient en
/// arrière, un appui long met en pause.
class PhilIntroStory extends StatefulWidget {
  const PhilIntroStory({super.key, required this.onStart});

  /// « Commencer » : l'onboarding prend le relais.
  final VoidCallback onStart;

  @override
  State<PhilIntroStory> createState() => _PhilIntroStoryState();
}

enum _Scene {
  struggle(3800),
  worries(4400),
  serenity(4000),
  missions(5600),
  affirmations(4800),
  categories(5000),
  breathing(6400),
  manifest(5200),
  widget(4600),
  start(0);

  const _Scene(this.ms);

  /// Durée de la scène (la dernière attend « Commencer »).
  final int ms;

  /// Phil' encore abattu : ciel terne.
  bool get gloomy => index <= worries.index;
}

/// Scènes jouées sur ce téléphone : pas de widget sur Android.
final _scenes = [
  for (final scene in _Scene.values)
    if (scene != _Scene.widget || hasHomeWidget) scene,
];

const _happyPhil = 'assets/images/Untitled_design_(58).png';
const _sky = Color(0xFFC5EFFB);
const _goalGreen = Color(0xFFACB965);
const _gauge = Color(0xFFEB4F6C);

/// Largeur de Phil' abattu sur la colline (image 479 × 331).
const _sadWidth = 200.0;
const _sadHeight = _sadWidth * 331.0 / 479.0;

class _PhilIntroStoryState extends State<PhilIntroStory>
    with TickerProviderStateMixin {
  var _scene = _Scene.struggle;
  bool _leaving = false;

  /// Scène où l'utilisateur a touché « Passer » (suivi : user_stats.dart).
  String? _skippedAt;

  /// Avancement de la scène en cours (barre du haut).
  late final _clock = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _next();
      }
    });

  /// Nuages qui dérivent, en continu.
  late final _drift =
      AnimationController(vsync: this, duration: const Duration(seconds: 70))
        ..repeat();

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void dispose() {
    _clock.dispose();
    _drift.dispose();
    super.dispose();
  }

  void _play() {
    if (_scene == _Scene.start) {
      _clock.value = 1.0;
      PhilHaptics.mediumImpact();
      return;
    }
    _clock
      ..duration = Duration(milliseconds: _scene.ms)
      ..forward(from: 0.0);
  }

  void _go(_Scene scene) {
    if (scene == _scene || _leaving) {
      return;
    }
    setState(() => _scene = scene);
    _play();
  }

  /// Rang de la scène en cours dans [_scenes].
  int get _position => _scenes.indexOf(_scene);

  void _next() {
    if (_scene != _Scene.start) {
      _go(_scenes[_position + 1]);
    }
  }

  void _previous() {
    if (_scene == _Scene.start) {
      return;
    }
    if (_position == 0) {
      // Rejoue la première scène.
      setState(() {});
      _clock.forward(from: 0.0);
      return;
    }
    _go(_scenes[_position - 1]);
  }

  Future<void> _start() async {
    if (_leaving) {
      return;
    }
    PhilHaptics.heavyImpact();
    setState(() => _leaving = true);
    unawaited(
        UserStats.introStory(skipped: _skippedAt != null, scene: _skippedAt));
    await Future.delayed(const Duration(milliseconds: 450));
    if (mounted) {
      widget.onStart();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    // Paysage en bas de l'écran, un peu plus large que lui pour remonter les
    // collines ; Phil' est posé sur la crête de la première.
    final landWidth = size.width * 1.2;
    final landTop = size.height - landWidth;
    final crest = landTop + landWidth * 0.54;
    final onStage = _scene.index <= _Scene.worries.index;
    final atEnd = _scene == _Scene.start;

    return Scaffold(
      backgroundColor: _sky,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          if (atEnd) {
            return;
          }
          details.localPosition.dx < size.width / 3 ? _previous() : _next();
        },
        onLongPressStart: (_) => _clock.stop(),
        onLongPressEnd: (_) {
          if (!atEnd) {
            _clock.forward();
          }
        },
        child: Stack(
          children: [
            // Ciel : même bleu que le haut du paysage, sans raccord visible.
            const Positioned.fill(child: ColoredBox(color: _sky)),
            // Le soleil se lève quand Phil'O arrive.
            Positioned(
              top: top + 36.0,
              right: -6.0,
              child: _Sun(visible: !_scene.gloomy),
            ),
            // Nuages.
            AnimatedBuilder(
              animation: _drift,
              builder: (context, _) => Stack(
                children: [
                  for (final cloud in _clouds)
                    Positioned(
                      top: top + size.height * cloud.y,
                      left: cloud.x(_drift.value, size.width),
                      child: Opacity(
                        opacity: cloud.opacity,
                        child: CustomPaint(
                          size: Size(cloud.width, cloud.width * 0.55),
                          painter: _CloudPainter(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Collines.
            Positioned(
              top: landTop,
              left: (size.width - landWidth) / 2,
              width: landWidth,
              height: landWidth,
              child: Image.asset(kHomeLandscape, fit: BoxFit.fill),
            ),
            // Phil' abattu sur la colline : il se cache derrière quand
            // l'app prend le relais.
            // Ses pattes débordent un peu sur la colline.
            Positioned(
              top: crest - _sadHeight - 40.0,
              height: _sadHeight + 50.0,
              left: (size.width - _sadWidth) / 2 + 12.0,
              width: _sadWidth,
              child: ClipRect(
                child: AnimatedSlide(
                  offset: Offset(0.0, onStage ? 0.0 : 1.0),
                  duration: const Duration(milliseconds: 650),
                  curve: onStage ? Curves.easeOutBack : Curves.easeInCubic,
                  child: const Align(
                    alignment: Alignment.bottomCenter,
                    child: SadPhil(width: _sadWidth),
                  ),
                ),
              ),
            ),
            // Voile gris : l'humeur de Phil' au début de l'histoire.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _scene.gloomy ? 0.22 : 0.0,
                  duration: const Duration(milliseconds: 1400),
                  curve: Curves.easeInOut,
                  child: const ColoredBox(color: Color(0xFF6D7C93)),
                ),
              ),
            ),
            // Contenu de la scène.
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 550),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.94, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_scene),
                  child: _sceneContent(
                    top: top + 64.0,
                    bottom: bottom,
                    crest: crest,
                  ),
                ),
              ),
            ),
            // Barre de progression et « Passer ».
            Positioned(
              top: top + 10.0,
              left: 20.0,
              right: 12.0,
              child: AnimatedOpacity(
                opacity: atEnd ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 300),
                child: IgnorePointer(
                  ignoring: atEnd,
                  child: Row(
                    children: [
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _clock,
                          builder: (context, _) => _StoryProgress(
                            count: _scenes.length - 1,
                            current: _position,
                            progress: _clock.value,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          PhilHaptics.selectionClick();
                          _skippedAt ??= _scene.name;
                          _go(_Scene.start);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: theme.secondary,
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                        ),
                        child: Text(
                          'Passer',
                          style: GoogleFonts.poppins(
                            color: theme.secondary.withValues(alpha: 0.7),
                            fontSize: 14.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Fondu vers l'onboarding.
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_leaving,
                child: AnimatedOpacity(
                  opacity: _leaving ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 420),
                  child: ColoredBox(color: theme.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sceneContent({
    required double top,
    required double bottom,
    required double crest,
  }) {
    return switch (_scene) {
      _Scene.struggle => _StruggleScene(philTop: crest - _sadHeight),
      _Scene.worries => _WorriesScene(top: top, bottom: crest - _sadHeight),
      _Scene.serenity => _PhoneScene(
          top: top,
          title: 'Retrouve la sérénité avec *Phil\'O*',
          child: const _PhoneFan(),
        ),
      _Scene.missions => _PhoneScene(
          top: top,
          title:
              'Des missions pour rendre Phil\' plus serein, et *toi aussi* !',
          child: const _MissionsPhone(),
        ),
      _Scene.affirmations => _PhoneScene(
          top: top,
          title: 'Remplis ton quotidien d\'*affirmations positives*',
          child: const _FeedPhone(),
        ),
      _Scene.categories => _PhoneScene(
          top: top,
          title: 'Choisis tes *catégories* selon ton humeur du moment',
          child: const _CategoriesPhone(),
        ),
      _Scene.breathing => _PhoneScene(
          top: top,
          title: 'Respire avec Phil\' pour *apaiser ton esprit*',
          child: const _BreathingPhone(),
        ),
      _Scene.manifest => _PhoneScene(
          top: top,
          title:
              'Apprends à *manifester* tes envies et garde-les dans ton journal',
          child: const _ManifestPhone(),
        ),
      _Scene.widget => _PhoneScene(
          top: top,
          title: 'Phil\' t\'accompagne *jusque sur ton écran d\'accueil*',
          child: const _WidgetPhone(),
        ),
      _Scene.start => _StartScene(
          crest: crest,
          bottom: bottom,
          onStart: _start,
        ),
    };
  }
}

/// Barre segmentée façon story : une part par scène.
class _StoryProgress extends StatelessWidget {
  const _StoryProgress({
    required this.count,
    required this.current,
    required this.progress,
  });

  final int count;
  final int current;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Container(
              height: 4.0,
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(4.0),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: i < current
                    ? 1.0
                    : i == current
                        ? progress
                        : 0.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.action,
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Titre d'une scène : Phil' le « dit », lettre par lettre.
class _SceneTitle extends StatelessWidget {
  const _SceneTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return PhilSpeechText(
      text,
      delay: const Duration(milliseconds: 350),
      style: GoogleFonts.poppins(
        color: FlutterFlowTheme.of(context).secondary,
        fontSize: 23.0,
        fontWeight: FontWeight.w800,
        height: 1.25,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Scènes

/// « Pas simple en ce moment… » : Phil' abattu le dit dans une bulle.
class _StruggleScene extends StatelessWidget {
  const _StruggleScene({required this.philTop});

  /// Haut de Phil' sur la colline.
  final double philTop;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 40.0,
          right: 40.0,
          bottom: MediaQuery.sizeOf(context).height - philTop + 8.0,
          child: Center(
            child: PhilBubble(
              tail: AxisDirection.down,
              child: PhilSpeechText(
                'Pas simple en ce moment…',
                delay: const Duration(milliseconds: 700),
                style: philSpeechStyle(context, fontSize: 20.0),
              ),
            ),
          ).animate().fadeIn(delay: 250.ms, duration: 400.ms).scaleXY(
              begin: 0.6,
              end: 1.0,
              delay: 250.ms,
              duration: 450.ms,
              curve: Curves.easeOutBack,
              alignment: Alignment.bottomCenter),
        ),
      ],
    );
  }
}

/// Les soucis qui tournent dans la tête de Phil' apparaissent un à un et
/// flottent au-dessus de lui.
class _WorriesScene extends StatelessWidget {
  const _WorriesScene({required this.top, required this.bottom});

  final double top;
  final double bottom;

  static const _words = [
    ('Crise d\'angoisse', Alignment(0.5, -1.0), 19.0),
    ('Manque de confiance en toi', Alignment(-0.6, -0.62), 18.0),
    ('Anxiété', Alignment(0.75, -0.26), 21.0),
    ('Stress', Alignment(-0.7, 0.06), 20.0),
    ('Peur du futur', Alignment(0.4, 0.36), 18.0),
    ('Pensées qui tournent en boucle', Alignment(-0.2, 0.68), 16.0),
    ('Fatigue mentale', Alignment(0.55, 1.0), 17.0),
  ];

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    return Stack(
      children: [
        Positioned(
          top: top + 6.0,
          bottom: MediaQuery.sizeOf(context).height - bottom + 24.0,
          left: 22.0,
          right: 22.0,
          child: Stack(
            children: [
              for (final (i, (word, alignment, size)) in _words.indexed)
                Align(
                  alignment: alignment,
                  child: Text(
                    word,
                    style: GoogleFonts.poppins(
                      color: ink.withValues(alpha: 0.55 + (i % 3) * 0.17),
                      fontSize: size,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                      .animate(
                          onPlay: (c) => c.repeat(reverse: true),
                          delay: (i * 430 + 900).ms)
                      .moveY(
                          begin: -5.0,
                          end: 5.0,
                          duration: (1600 + i * 170).ms,
                          curve: Curves.easeInOut)
                      .animate(delay: (i * 430 + 200).ms)
                      .fadeIn(duration: 600.ms)
                      .blurXY(begin: 8.0, end: 0.0, duration: 600.ms)
                      .moveY(
                          begin: 18.0,
                          end: 0.0,
                          duration: 700.ms,
                          curve: Curves.easeOutCubic),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Scène avec un titre en haut et un téléphone (ou plusieurs) dessous.
class _PhoneScene extends StatelessWidget {
  const _PhoneScene({
    required this.top,
    required this.title,
    required this.child,
  });

  final double top;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: SizedBox(
              height: 92.0,
              child: Center(child: _SceneTitle(title)),
            ),
          ),
          const SizedBox(height: 18.0),
          SizedBox(height: math.min(height * 0.56, 520.0), child: child),
        ],
      ),
    );
  }
}

/// « Retrouve la sérénité » : trois écrans de l'app arrivent en éventail.
class _PhoneFan extends StatefulWidget {
  const _PhoneFan();

  @override
  State<_PhoneFan> createState() => _PhoneFanState();
}

class _PhoneFanState extends State<_PhoneFan> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 900), PhilHaptics.lightImpact);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth * 0.42, 190.0);
        Widget phone(Widget screen, double angle, double dx, int order,
                double scale) =>
            Transform.translate(
              offset: Offset(dx * width, 0.0),
              child: Transform.rotate(
                angle: angle,
                child: Transform.scale(
                  scale: scale,
                  child: _MiniPhone(width: width, child: screen),
                ),
              ),
            )
                .animate(delay: (300 + order * 160).ms)
                .fadeIn(duration: 300.ms)
                .moveY(
                    begin: constraints.maxHeight,
                    end: 0.0,
                    duration: 800.ms,
                    curve: Curves.easeOutBack)
                .then()
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(
                    begin: 0.0,
                    end: -6.0,
                    duration: (1800 + order * 300).ms,
                    curve: Curves.easeInOut);
        return Stack(
          alignment: Alignment.center,
          children: [
            phone(const _FeedScreen(index: 0), -0.2, -0.62, 0, 0.9),
            phone(const _WidgetScreen(), 0.2, 0.62, 1, 0.9),
            phone(const _HomeScreen(progress: 0.2), 0.0, 0.0, 2, 1.0),
          ],
        );
      },
    );
  }
}

/// Missions : elles se cochent une à une, la jauge se remplit et Phil'
/// retrouve le sourire.
class _MissionsPhone extends StatefulWidget {
  const _MissionsPhone();

  @override
  State<_MissionsPhone> createState() => _MissionsPhoneState();
}

class _MissionsPhoneState extends State<_MissionsPhone>
    with SingleTickerProviderStateMixin {
  static const _fill = Duration(milliseconds: 2600);
  late final _progress = AnimationController(vsync: this, duration: _fill);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      PhilHaptics.progress(duration: _fill);
      _progress.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PhoneEntrance(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) => _HomeScreen(progress: _progress.value),
      ),
    );
  }
}

/// Affirmations : le fil défile, une affirmation est likée.
class _FeedPhone extends StatefulWidget {
  const _FeedPhone();

  @override
  State<_FeedPhone> createState() => _FeedPhoneState();
}

class _FeedPhoneState extends State<_FeedPhone> {
  int _index = 0;
  bool _liked = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _timers
      ..add(Timer(const Duration(milliseconds: 1500), () {
        setState(() => _index = 1);
      }))
      ..add(Timer(const Duration(milliseconds: 2600), () {
        PhilHaptics.lightImpact();
        setState(() => _liked = true);
      }))
      ..add(Timer(const Duration(milliseconds: 3700), () {
        setState(() {
          _index = 2;
          _liked = false;
        });
      }));
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PhoneEntrance(
      child: _FeedScreen(index: _index, liked: _liked),
    );
  }
}

/// Catégories : selon l'humeur, quelques catégories se cochent.
class _CategoriesPhone extends StatefulWidget {
  const _CategoriesPhone();

  @override
  State<_CategoriesPhone> createState() => _CategoriesPhoneState();
}

class _CategoriesPhoneState extends State<_CategoriesPhone> {
  final _selected = <int>{};
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    for (final (card, ms) in const [(0, 1400), (3, 2300), (1, 3200)]) {
      _timers.add(Timer(Duration(milliseconds: ms), () {
        PhilHaptics.selectionClick();
        setState(() => _selected.add(card));
      }));
    }
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PhoneEntrance(child: _CategoriesScreen(selected: _selected));
  }
}

/// Respiration : le cercle se gonfle à l'inspiration puis se vide.
class _BreathingPhone extends StatefulWidget {
  const _BreathingPhone();

  @override
  State<_BreathingPhone> createState() => _BreathingPhoneState();
}

class _BreathingPhoneState extends State<_BreathingPhone>
    with SingleTickerProviderStateMixin {
  static const _inhale = Duration(milliseconds: 2600);
  late final _breath = AnimationController(vsync: this, duration: _inhale);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 900), () async {
      PhilHaptics.progress(duration: _inhale);
      await _breath.forward();
      if (mounted) {
        await _breath.reverse();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PhoneEntrance(
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, _) => _BreathingScreen(
          breath: Curves.easeInOut.transform(_breath.value),
          inhaling: _breath.status != AnimationStatus.reverse,
        ),
      ),
    );
  }
}

/// Je manifeste : une manifestation s'écrit puis rejoint le journal.
class _ManifestPhone extends StatefulWidget {
  const _ManifestPhone();

  @override
  State<_ManifestPhone> createState() => _ManifestPhoneState();
}

class _ManifestPhoneState extends State<_ManifestPhone> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return _PhoneEntrance(
      child: _ManifestScreen(
        saved: _saved,
        onWritten: () {
          if (mounted) {
            PhilHaptics.lightImpact();
            setState(() => _saved = true);
          }
        },
      ),
    );
  }
}

/// Widget : l'affirmation apparaît sur l'écran d'accueil du téléphone.
class _WidgetPhone extends StatelessWidget {
  const _WidgetPhone();

  @override
  Widget build(BuildContext context) {
    return const _PhoneEntrance(child: _WidgetScreen(animated: true));
  }
}

/// Dernier écran : Phil' serein médite au-dessus de la colline et invite à
/// commencer.
class _StartScene extends StatelessWidget {
  const _StartScene({
    required this.crest,
    required this.bottom,
    required this.onStart,
  });

  final double crest;
  final double bottom;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    const philWidth = 210.0;
    const philHeight = philWidth;
    final philTop = crest - philHeight + 6.0;
    return Stack(
      children: [
        // Petites étoiles autour de Phil'.
        for (final (i, (dx, dy, s)) in const [
          (-130.0, -40.0, 26.0),
          (118.0, -70.0, 22.0),
          (140.0, 40.0, 18.0),
          (-120.0, 70.0, 16.0),
        ].indexed)
          Positioned(
            left: size.width / 2 + dx - s / 2,
            top: philTop + philHeight / 2 + dy - s / 2,
            child: Image.asset('assets/images/deco_etoile.png',
                    width: s, height: s)
                .animate(delay: (500 + i * 150).ms)
                .fadeIn(duration: 400.ms)
                .scaleXY(begin: 0.2, end: 1.0, curve: Curves.easeOutBack)
                .then()
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(
                    begin: 1.0,
                    end: 0.75,
                    duration: (900 + i * 200).ms,
                    curve: Curves.easeInOut),
          ),
        Positioned(
          top: philTop,
          left: (size.width - philWidth) / 2,
          child: Image.asset(_happyPhil, width: philWidth, height: philHeight)
              // Respiration de méditation : il gonfle et se détend.
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(
                  begin: 1.0,
                  end: 1.04,
                  duration: 2000.ms,
                  curve: Curves.easeInOut,
                  alignment: Alignment.bottomCenter)
              .animate()
              .fadeIn(duration: 400.ms)
              .moveY(
                  begin: 120.0,
                  end: 0.0,
                  duration: 800.ms,
                  curve: Curves.easeOutBack)
              .then()
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(
                  begin: 0.0,
                  end: -8.0,
                  duration: 1600.ms,
                  curve: Curves.easeInOut),
        ),
        Positioned(
          left: 34.0,
          right: 34.0,
          bottom: size.height - philTop + 4.0,
          child: Center(
            child: PhilBubble(
              tail: AxisDirection.down,
              child: PhilSpeechText(
                'Et si on avançait *ensemble* ?',
                delay: const Duration(milliseconds: 900),
                style: philSpeechStyle(context, fontSize: 21.0),
              ),
            ),
          ).animate(delay: 600.ms).fadeIn(duration: 350.ms).scaleXY(
              begin: 0.6,
              end: 1.0,
              duration: 450.ms,
              curve: Curves.easeOutBack,
              alignment: Alignment.bottomCenter),
        ),
        Positioned(
          left: 24.0,
          right: 24.0,
          bottom: bottom + 26.0,
          child: Column(
            children: [
              Text(
                'Quelques questions pour créer un espace qui te ressemble.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: FlutterFlowTheme.of(context).secondary,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16.0),
              PhilButton(label: 'Commencer l\'aventure', onTap: onStart),
            ],
          )
              .animate(delay: 1300.ms)
              .fadeIn(duration: 450.ms)
              .moveY(begin: 30.0, end: 0.0, curve: Curves.easeOutCubic),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Téléphones et écrans de l'app (dessinés à la taille d'un vrai écran, puis
// réduits).

/// Taille de référence des écrans dessinés.
const _screenSize = Size(360.0, 740.0);

/// Téléphone qui monte depuis les collines puis flotte doucement.
class _PhoneEntrance extends StatelessWidget {
  const _PhoneEntrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
            constraints.maxWidth * 0.62,
            constraints.maxHeight *
                _screenSize.width /
                _screenSize.height /
                1.02);
        return Center(
          child: _MiniPhone(width: width, child: child)
              .animate()
              .fadeIn(duration: 300.ms)
              .moveY(
                  begin: constraints.maxHeight * 0.7,
                  end: 0.0,
                  duration: 750.ms,
                  curve: Curves.easeOutBack)
              .then()
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .moveY(
                  begin: 0.0,
                  end: -6.0,
                  duration: 2000.ms,
                  curve: Curves.easeInOut),
        );
      },
    );
  }
}

/// Cadre de téléphone blanc arrondi.
class _MiniPhone extends StatelessWidget {
  const _MiniPhone({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = width / _screenSize.width;
    return Container(
      width: width,
      height: width * _screenSize.height / _screenSize.width,
      padding: EdgeInsets.all(14.0 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(56.0 * scale),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5E7A2E).withValues(alpha: 0.22),
            blurRadius: 24.0,
            offset: const Offset(0.0, 10.0),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(44.0 * scale),
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox.fromSize(
            size: Size(_screenSize.width - 28.0, _screenSize.height - 28.0),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Accueil de l'app : Phil' sur sa colline, l'objectif du jour et les
/// missions. [progress] (0 à 1) remplit la jauge et coche les missions.
class _HomeScreen extends StatelessWidget {
  const _HomeScreen({required this.progress});

  final double progress;

  /// Les missions du jour de l'accueil (sans le widget sur Android).
  static final _missions = [
    for (final mission in kDailyMissions)
      (mission.shortTitle, mission.icon, mission.points),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final points = (progress * kDailyGoalPoints).round();
    final done = progress >= 1.0;
    return ColoredBox(
      color: kHomeGrass,
      child: Stack(
        children: [
          Positioned(
            top: 0.0,
            left: 0.0,
            right: 0.0,
            child: Image.asset(kHomeLandscape, fit: BoxFit.fitWidth),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 54.0, 20.0, 0.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  done ? 'Merci, je me sens mieux !' : 'J\'ai besoin de toi…',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: theme.secondary,
                    fontSize: 19.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(
                  height: 150.0,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: CurvedAnimation(
                          parent: animation, curve: Curves.easeOutBack),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: done
                        ? Image.asset(_happyPhil,
                            key: const ValueKey('happy'), height: 150.0)
                        : Align(
                            key: const ValueKey('sad'),
                            alignment: Alignment.bottomCenter,
                            child: Transform.translate(
                              offset: const Offset(30.0, 0.0),
                              child: const SadPhil(width: 150.0),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14.0),
                Container(
                  padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 16.0),
                  decoration: BoxDecoration(
                    color: _goalGreen,
                    borderRadius: BorderRadius.circular(22.0),
                  ),
                  child: Row(
                    children: [
                      Image.asset('assets/images/deco_cible.png',
                          width: 38.0, height: 38.0),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Objectif du jour',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$points / $kDailyGoalPoints pts',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8.0),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10.0),
                              child: SizedBox(
                                height: 12.0,
                                child: Stack(
                                  children: [
                                    const Positioned.fill(
                                      child: ColoredBox(color: Colors.white),
                                    ),
                                    FractionallySizedBox(
                                      widthFactor:
                                          (0.04 + 0.96 * progress).clamp(0, 1),
                                      child: const ColoredBox(color: _gauge),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14.0),
                for (final (i, (title, icon, pts)) in _missions.indexed)
                  _MissionRow(
                    title: title,
                    icon: icon,
                    points: pts,
                    done: progress >= (i + 1) / _missions.length,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({
    required this.title,
    required this.icon,
    required this.points,
    required this.done,
  });

  final String title;
  final String icon;
  final int points;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return AnimatedScale(
      scale: done ? 1.0 : 0.98,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: Row(
          children: [
            Image.asset(icon, width: 34.0, height: 34.0),
            const SizedBox(width: 12.0),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  color: theme.secondary,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  decoration: done ? TextDecoration.lineThrough : null,
                  decorationColor: theme.secondary,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: CurvedAnimation(
                    parent: animation, curve: Curves.easeOutBack),
                child: child,
              ),
              child: done
                  ? Container(
                      key: const ValueKey('done'),
                      width: 30.0,
                      height: 30.0,
                      decoration: BoxDecoration(
                        color: theme.action,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Colors.white, size: 20.0),
                    )
                  : Text(
                      '+ $points pt',
                      key: const ValueKey('todo'),
                      style: GoogleFonts.poppins(
                        color: theme.action,
                        fontSize: 13.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fil d'affirmations plein écran, sur les fonds des thèmes.
class _FeedScreen extends StatelessWidget {
  const _FeedScreen({required this.index, this.liked = false});

  final int index;
  final bool liked;

  static const _cards = [
    ('assets/images/themes/nuagerose.jpg', 'Je mérite la paix et la douceur.'),
    (
      'assets/images/themes/lac.jpg',
      'J\'avance à mon rythme, et c\'est parfait.'
    ),
    ('assets/images/themes/fleur.jpg', 'Je crois en moi et en mes rêves.'),
  ];

  @override
  Widget build(BuildContext context) {
    final (background, text) = _cards[index];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween(begin: const Offset(0.0, 1.0), end: Offset.zero)
            .animate(animation),
        child: child,
      ),
      layoutBuilder: (current, previous) =>
          Stack(children: [...previous, if (current != null) current]),
      child: Stack(
        key: ValueKey(index),
        fit: StackFit.expand,
        children: [
          Image.asset(background, fit: BoxFit.cover, cacheWidth: 500),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: Center(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 27.0,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  shadows: const [
                    Shadow(color: Color(0x55000000), blurRadius: 12.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0.0,
            right: 0.0,
            bottom: 90.0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.ios_share_rounded,
                    color: Colors.white, size: 34.0),
                const SizedBox(width: 50.0),
                AnimatedScale(
                  scale: liked ? 1.25 : 1.0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  child: Icon(
                    liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: liked
                        ? FlutterFlowTheme.of(context).action
                        : Colors.white,
                    size: 38.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Page Catégories : cartes avec mascotte, cochées au toucher.
class _CategoriesScreen extends StatelessWidget {
  const _CategoriesScreen({required this.selected});

  final Set<int> selected;

  static const _cards = [
    ('Trouver le calme', 'assets/images/Untitled_design_(68).png'),
    (
      'Confiance en soi',
      'assets/images/Untitled_design_-_2026-05-19T100230.162.png'
    ),
    ('Attirer l\'amour', 'assets/images/Untitled_design_(98).png'),
    ('Peine de coeur', 'assets/images/Untitled_design_(99).png'),
    (
      'Réussir sa carrière',
      'assets/images/Untitled_design_-_2026-05-19T095313.151.png'
    ),
    ('Coups durs', 'assets/images/Untitled_design_(95).png'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return ColoredBox(
      color: theme.primary,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18.0, 60.0, 18.0, 18.0),
        child: Column(
          children: [
            Text('CATÉGORIES', style: philTitleStyle(context, fontSize: 22.0)),
            const SizedBox(height: 4.0),
            Text(
              'Comment te sens-tu aujourd\'hui ?',
              style: philSubtitleStyle(fontSize: 14.0),
            ),
            const SizedBox(height: 18.0),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 14.0,
                crossAxisSpacing: 14.0,
                childAspectRatio: 0.92,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  for (final (i, (label, image)) in _cards.indexed)
                    AnimatedScale(
                      scale: selected.contains(i) ? 1.04 : 1.0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(
                            color: selected.contains(i)
                                ? theme.action
                                : kPhilCardBorder,
                            width: selected.contains(i) ? 3.0 : 1.0,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              children: [
                                Expanded(child: Image.asset(image)),
                                const SizedBox(height: 4.0),
                                Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: philCardLabelStyle(context,
                                      fontSize: 12.5),
                                ),
                              ],
                            ),
                            if (selected.contains(i))
                              Positioned(
                                top: 0.0,
                                right: 0.0,
                                child: Container(
                                  width: 26.0,
                                  height: 26.0,
                                  decoration: BoxDecoration(
                                    color: theme.action,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check_rounded,
                                      color: Colors.white, size: 18.0),
                                ).animate().scaleXY(
                                    begin: 0.0,
                                    end: 1.0,
                                    duration: 350.ms,
                                    curve: Curves.easeOutBack),
                              ),
                          ],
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

/// Exercice de respiration : fond sombre, cercle qui respire.
class _BreathingScreen extends StatelessWidget {
  const _BreathingScreen({required this.breath, required this.inhaling});

  /// 0 = poumons vides, 1 = pleins.
  final double breath;
  final bool inhaling;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFFDFDED8);
    final size = 130.0 + 130.0 * breath;
    return ColoredBox(
      color: const Color(0xFF47433D),
      child: Column(
        children: [
          const SizedBox(height: 90.0),
          Text(
            'RESPIRATION',
            style: philTitleStyle(context, fontSize: 20.0).copyWith(color: ink),
          ),
          const Spacer(),
          SizedBox(
            width: 280.0,
            height: 280.0,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: size + 20.0,
                  height: size + 20.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ink.withValues(alpha: 0.12),
                  ),
                ),
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: FlutterFlowTheme.of(context).action,
                  ),
                ),
                Image.asset(_happyPhil, width: 70.0 + 40.0 * breath),
              ],
            ),
          ),
          const SizedBox(height: 30.0),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              inhaling ? 'Inspire…' : 'Expire…',
              key: ValueKey(inhaling),
              style: GoogleFonts.poppins(
                color: ink,
                fontSize: 26.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

/// Je manifeste : l'atelier, une intention qui s'écrit, puis « Enregistré
/// dans mon journal ».
class _ManifestScreen extends StatelessWidget {
  const _ManifestScreen({required this.saved, required this.onWritten});

  final bool saved;
  final VoidCallback onWritten;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return ColoredBox(
      color: theme.primary,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20.0, 60.0, 20.0, 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'JE MANIFESTE',
              textAlign: TextAlign.center,
              style: philTitleStyle(context, fontSize: 22.0),
            ),
            const SizedBox(height: 16.0),
            Container(
              padding: const EdgeInsets.all(4.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30.0),
                border: Border.all(color: kPhilCardBorder),
              ),
              child: Row(
                children: [
                  for (final (i, label)
                      in const ['Apprendre', 'Pratiquer', 'Journal'].indexed)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9.0),
                        decoration: BoxDecoration(
                          color: i == 1 ? theme.action : Colors.transparent,
                          borderRadius: BorderRadius.circular(26.0),
                        ),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: i == 1 ? Colors.white : kPhilInactive,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22.0),
            Center(
              child: Image.asset('assets/images/deco_arc_en_ciel.png',
                  width: 70.0, height: 70.0),
            ),
            const SizedBox(height: 10.0),
            Text(
              'MON INTENTION',
              textAlign: TextAlign.center,
              style: philCardLabelStyle(context, fontSize: 13.0)
                  .copyWith(color: theme.action),
            ),
            const SizedBox(height: 12.0),
            Container(
              padding: const EdgeInsets.all(18.0),
              decoration: philCardDecoration(),
              child: PhilSpeechText(
                '« Je choisis d\'avancer vers mon objectif. Chaque jour, je '
                'me sens plus confiant·e et je progresse à mon rythme. »',
                textAlign: TextAlign.start,
                delay: const Duration(milliseconds: 1400),
                onDone: onWritten,
                style: GoogleFonts.poppins(
                  color: theme.secondary,
                  fontSize: 16.0,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 20.0),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: CurvedAnimation(
                    parent: animation, curve: Curves.easeOutBack),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: saved
                  ? Container(
                      key: const ValueKey('saved'),
                      height: 52.0,
                      decoration: BoxDecoration(
                        color: kPhilSoftPink,
                        borderRadius: BorderRadius.circular(30.0),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: theme.action, size: 22.0),
                          const SizedBox(width: 8.0),
                          Text(
                            'Enregistré dans mon journal',
                            style: GoogleFonts.poppins(
                              color: theme.action,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(key: ValueKey('wait'), height: 52.0),
            ),
          ],
        ),
      ),
    );
  }
}

/// Écran d'accueil du téléphone avec le widget Phil'O. Avec [animated], le
/// widget apparaît puis change d'affirmation.
class _WidgetScreen extends StatefulWidget {
  const _WidgetScreen({this.animated = false});

  final bool animated;

  @override
  State<_WidgetScreen> createState() => _WidgetScreenState();
}

class _WidgetScreenState extends State<_WidgetScreen> {
  static const _affirmations = [
    'Je suis capable de grandes choses.',
    'Aujourd\'hui, je choisis la sérénité.',
  ];

  late bool _shown = !widget.animated;
  int _index = 0;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    if (widget.animated) {
      _timers
        ..add(Timer(const Duration(milliseconds: 1300), () {
          PhilHaptics.lightImpact();
          setState(() => _shown = true);
        }))
        ..add(Timer(const Duration(milliseconds: 3300), () {
          setState(() => _index = 1);
        }));
    }
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    // Applications factices de l'écran d'accueil.
    const apps = [
      Color(0xFFFFC7D1),
      Color(0xFFBFE3F7),
      Color(0xFFFFE1A8),
      Color(0xFFC9E7B8),
      Color(0xFFD9CCF5),
      Color(0xFFFFD3B8),
      Color(0xFFB8E8E0),
      Color(0xFFF5C6E6),
    ];
    Widget icon(Color color) => Container(
          width: 62.0,
          height: 62.0,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16.0),
          ),
        );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE4E8), Color(0xFFFFF4EC)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22.0, 40.0, 22.0, 20.0),
        child: Column(
          children: [
            Text(
              '9:41',
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 64.0,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18.0),
            SizedBox(
              height: 170.0,
              child: AnimatedScale(
                scale: _shown ? 1.0 : 0.3,
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: _shown ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18.0, 14.0, 12.0, 14.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26.0),
                      boxShadow: const [
                        BoxShadow(color: kPhilCardShadow, offset: Offset(0, 5)),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PHIL\'O',
                                style:
                                    philCardLabelStyle(context, fontSize: 12.0)
                                        .copyWith(color: theme.action),
                              ),
                              const SizedBox(height: 6.0),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 500),
                                child: Text(
                                  _affirmations[_index],
                                  key: ValueKey(_index),
                                  style: GoogleFonts.poppins(
                                    color: theme.secondary,
                                    fontSize: 19.0,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Image.asset(_happyPhil, width: 96.0, height: 96.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26.0),
            for (var row = 0; row < 2; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 22.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var col = 0; col < 4; col++) icon(apps[row * 4 + col]),
                  ],
                ),
              ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(14.0),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(30.0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (var i = 0; i < 4; i++) icon(apps[7 - i])],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Décor

class _Cloud {
  const _Cloud(this.y, this.width, this.opacity, this.offset, this.laps);

  /// Hauteur (fraction de l'écran).
  final double y;
  final double width;
  final double opacity;

  /// Position de départ (fraction du trajet).
  final double offset;

  /// Traversées de l'écran pendant un tour de l'animation.
  final int laps;

  double x(double t, double screenWidth) {
    final track = screenWidth + width * 2;
    return ((offset + t * laps) % 1.0) * track - width;
  }
}

const _clouds = [
  _Cloud(0.07, 120.0, 0.95, 0.15, 2),
  _Cloud(0.17, 74.0, 0.75, 0.62, 3),
  _Cloud(0.29, 96.0, 0.85, 0.85, 2),
];

class _CloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final w = size.width;
    final h = size.height;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(0, h * 0.5, w, h, Radius.circular(h * 0.25)),
        paint,
      )
      ..drawCircle(Offset(w * 0.28, h * 0.58), h * 0.32, paint)
      ..drawCircle(Offset(w * 0.52, h * 0.42), h * 0.42, paint)
      ..drawCircle(Offset(w * 0.76, h * 0.62), h * 0.3, paint);
  }

  @override
  bool shouldRepaint(_CloudPainter oldDelegate) => false;
}

/// Soleil qui se lève (scènes heureuses) et pulse doucement.
class _Sun extends StatelessWidget {
  const _Sun({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: Offset(0.0, visible ? 0.0 : 0.6),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 1200),
        child: SizedBox(
          width: 120.0,
          height: 120.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xAAFFF3B0), Color(0x00FFF3B0)],
                  ),
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
                  begin: 0.85,
                  end: 1.05,
                  duration: 2200.ms,
                  curve: Curves.easeInOut),
              Container(
                width: 54.0,
                height: 54.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE07A),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
