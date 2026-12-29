import 'dart:math' as math;
import 'dart:ui' as ui;

import '/backend/user_stats.dart';
import '/components/capy/capy_tenue.dart';
import '/components/capy/capy_ui.dart';
import '/components/capy/phil.dart';
import '/components/capy/reglages.dart';
import '/components/phil_style.dart';
import '/custom_code/phil_haptics.dart';
import '/custom_code/widget_status.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:google_fonts/google_fonts.dart';

/// Écran « Installe le widget » : un téléphone animé montre en boucle les
/// 4 étapes d'installation du widget, sur l'écran verrouillé de l'iPhone ou
/// sur l'écran d'accueil d'Android ([_AndroidTutorialPhone]), où un bouton
/// peut aussi l'ajouter directement. Affiché par la page Widgets tant que le
/// widget n'est pas installé ; il se ferme tout seul dès que le widget est
/// détecté.
class WidgetTutorialWidget extends StatefulWidget {
  const WidgetTutorialWidget({super.key});

  static String routeName = 'widgetTutorial';
  static String routePath = '/widgetTutorial';

  @override
  State<WidgetTutorialWidget> createState() => _WidgetTutorialWidgetState();
}

const _iosCaptions = [
  'Allume l\'écran sans le déverrouiller',
  'Appuie longuement sur l\'écran',
  'Touche « Personnaliser » puis la zone sous l\'heure',
  'Ajoute Phil\'O et valide',
];

const _androidCaptions = [
  'Appuie longuement sur l\'icône Phil\'O',
  'Touche « Widgets »',
  'Choisis où afficher le widget',
];

/// Étapes du téléphone.
List<String> get _captions => isAndroid ? _androidCaptions : _iosCaptions;

/// Durée de chaque étape de l'animation.
const _stepSeconds = 4.0;

class _WidgetTutorialWidgetState extends State<WidgetTutorialWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(
        milliseconds: (_stepSeconds * _captions.length * 1000).round()),
  )..repeat();

  /// Android : le lanceur sait ajouter le widget lui-même.
  bool _canPin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'widget_tutorial'});
    UserStats.increment('widget.tutorialViews');
    if (isAndroid) {
      HomeWidget.isRequestPinWidgetSupported().then((supported) {
        if (mounted && supported == true) {
          setState(() => _canPin = true);
        }
      }, onError: (_) {});
    }
  }

  /// Fenêtre d'Android « Ajouter à l'écran d'accueil ». Le widget ajouté,
  /// on revient sur l'app et l'écran se ferme ([_checkInstalled]).
  Future<void> _pinWidget() async {
    PhilHaptics.mediumImpact();
    UserStats.increment('widget.pinTaps');
    await requestAndroidWidgetPin();
    // Certains lanceurs ajoutent le widget sans quitter l'app.
    await Future.delayed(const Duration(seconds: 2));
    await _checkInstalled();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Retour depuis l'écran verrouillé : le widget vient peut-être d'être
    // ajouté.
    if (state == AppLifecycleState.resumed) {
      _checkInstalled();
    }
  }

  /// Ferme l'écran dès que le widget est installé.
  Future<void> _checkInstalled() async {
    final installed = await isAffirmationWidgetInstalled();
    if (installed == true && mounted) {
      await Navigator.of(context).maybePop();
    }
  }

  /// Écran du capybara (`ECRANS.tutow` du prototype) : une étape à la fois,
  /// iPhone ou Android. L'ancien téléphone animé est gardé plus bas, plus
  /// affiché.
  static const _capy = true;

  static const _etapesIos = [
    ('Verrouille ton écran, puis rallume\u2011le', 'verrou'),
    ('Appuie longtemps sur l’écran', 'appui'),
    ('Touche « Personnaliser », puis la zone sous l’heure', 'perso'),
    ('Choisis Phil’O, et c’est tout !', 'fin'),
  ];
  static const _etapesAndroid = [
    ('Appuie longtemps sur l’icône Phil’O', 'icone'),
    ('Touche « Widgets »', 'menu'),
    ('Pose le widget où tu veux', 'fin2'),
  ];

  bool _ios = !isAndroid;
  int _etape = 0;
  final _phil = PhilController();

  void _va(int etape, {bool? ios}) {
    setState(() {
      _ios = ios ?? _ios;
      _etape = etape;
    });
    final etapes = _ios ? _etapesIos : _etapesAndroid;
    if (etapes[_etape].$2.startsWith('fin')) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) _phil.geste('joie');
      });
    }
  }

  Future<void> _fini() async {
    await isAffirmationWidgetInstalled();
    if (mounted) await Navigator.of(context).maybePop();
  }

  Widget _buildCapy(BuildContext context) {
    final etapes = _ios ? _etapesIos : _etapesAndroid;
    final n = etapes.length;
    final i = _etape.clamp(0, n - 1);
    final (texte, cle) = etapes[i];
    final fin = cle.startsWith('fin');
    return CapyPage(
      titre: 'Installe le widget',
      fond: kReglagesBleuVert,
      enfants: [
        Container(
          margin: const EdgeInsets.fromLTRB(60.0, 0.0, 60.0, 16.0),
          padding: const EdgeInsets.all(4.0),
          decoration: BoxDecoration(
            color: const Color(0x33142826),
            borderRadius: BorderRadius.circular(18.0),
          ),
          child: Row(
            children: [
              for (final (nom, ios) in const [
                ('iPhone', true),
                ('Android', false)
              ])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: ios == _ios,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        PhilSons.tap();
                        _va(0, ios: ios);
                      },
                      child: Container(
                        height: 38.0,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ios == _ios ? Colors.white : null,
                          borderRadius: BorderRadius.circular(14.0),
                        ),
                        child: Text(nom,
                            style: capyTexte(15.0, FontWeight.w600,
                                ios == _ios ? kCapyInk : Colors.white)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Builder(builder: (context) {
          final media = MediaQuery.of(context);
          final utile =
              media.size.height - media.padding.top - media.padding.bottom;
          final h = math.min(400.0, utile - 388.0).clamp(180.0, 400.0);
          return SizedBox(
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: SizedBox(
                    width: h * 220.0 / 400.0,
                    height: h,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        painter: _TelCapyPainter(
                          cle,
                          // Secondes écoulées (la boucle dure plus d'un
                          // geste du doigt : pas de saut visible).
                          _controller.value *
                              _controller.duration!.inMilliseconds /
                              1000.0,
                        ),
                      ),
                    ),
                  ),
                ),
                if (fin)
                  Positioned(
                    right: 4.0,
                    bottom: -14.0,
                    width: 120.0,
                    height: 147.0,
                    child: Phil(
                      controller: _phil,
                      humeur: PhilHumeur.joyeux,
                      tenue: tenueDePhil,
                    ),
                  ),
              ],
            ),
          );
        }),
        Container(
          margin: const EdgeInsets.fromLTRB(14.0, 18.0, 14.0, 0.0),
          constraints: const BoxConstraints(minHeight: 52.0),
          alignment: Alignment.topCenter,
          child: CapyEntree(
            key: ValueKey('$_ios$i'),
            style: CapyEntreeStyle.monte,
            child: Text(
              texte,
              textAlign: TextAlign.center,
              style: capyH2.copyWith(color: Colors.white, height: 1.3),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 14.0, bottom: 18.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var k = 0; k < n; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: k == i ? 24.0 : 9.0,
                  height: 9.0,
                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: k == i ? 1.0 : 0.4),
                    borderRadius: BorderRadius.circular(5.0),
                  ),
                ),
            ],
          ),
        ),
        CapyBouton(
          i < n - 1 ? 'Étape suivante' : 'C’est installé',
          onTap: i < n - 1 ? () => _va(i + 1) : _fini,
        ),
        if (!_ios && _canPin) ...[
          const SizedBox(height: 12.0),
          CapyBouton('Ajouter le widget pour moi',
              style: CapyBoutonStyle.blanc, onTap: _pinWidget),
        ],
        if (i > 0)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: CapyLien('Étape d’avant',
                  couleur: Colors.white, onTap: () => _va(i - 1)),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_capy) return _buildCapy(context);
    final theme = FlutterFlowTheme.of(context);

    return Scaffold(
      backgroundColor: theme.primary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.safePop(),
                  child: Text(
                    'Plus tard',
                    style: GoogleFonts.poppins(
                      color: kPhilSubtitle,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Text(
                'Installe le widget'.toUpperCase(),
                textAlign: TextAlign.center,
                style: philTitleStyle(context),
              ),
              const SizedBox(height: 8.0),
              Text(
                isAndroid
                    ? 'Ajoute-le sur ton écran d\'accueil'
                    : 'Verrouille ton écran et suis ces étapes',
                textAlign: TextAlign.center,
                style: philSubtitleStyle(fontSize: 13.0),
              ),
              const SizedBox(height: 20.0),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = math.min(constraints.maxWidth * 0.62,
                        constraints.maxHeight / 2.05);
                    return Center(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => isAndroid
                            ? _AndroidTutorialPhone(
                                width: width,
                                time: _controller.value * _captions.length,
                              )
                            : _TutorialPhone(
                                width: width,
                                time: _controller.value * _captions.length,
                              ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18.0),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final step = (_controller.value * _captions.length)
                      .floor()
                      .clamp(0, _captions.length - 1);
                  return Column(
                    children: [
                      SizedBox(
                        height: 52.0,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Row(
                            key: ValueKey(step),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Numéro de l'étape.
                              Container(
                                width: 26.0,
                                height: 26.0,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: theme.action,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${step + 1}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10.0),
                              Flexible(
                                child: Text(
                                  _captions[step],
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    color: theme.secondary,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      _StepDots(count: _captions.length, current: step),
                    ],
                  );
                },
              ),
              if (_canPin) ...[
                const SizedBox(height: 18.0),
                PhilButton(
                  label: 'Ajouter le widget',
                  onTap: _pinWidget,
                ),
                const SizedBox(height: 16.0),
              ] else
                const SizedBox(height: 32.0),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final color = FlutterFlowTheme.of(context).action;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3.0),
            width: i == current ? 18.0 : 6.0,
            height: 6.0,
            decoration: BoxDecoration(
              color: color.withValues(alpha: i == current ? 1.0 : 0.25),
              borderRadius: BorderRadius.circular(100.0),
            ),
          ),
      ],
    );
  }
}

/// Avancement (0 à 1, adouci) entre les instants [from] et [to].
double _ramp(double seconds, double from, double to) => Curves.easeInOut
    .transform(((seconds - from) / (to - from)).clamp(0.0, 1.0));

/// Visibilité d'un doigt posé entre [from] et [to], avec fondus.
double _touchOpacity(double seconds, double from, double to) =>
    _ramp(seconds, from, from + 0.15) * (1.0 - _ramp(seconds, to - 0.15, to));

/// iPhone dessiné au trait. [time] va de 0 à 4 : la partie entière est
/// l'étape, la partie décimale l'avancement dans l'étape.
class _TutorialPhone extends StatelessWidget {
  const _TutorialPhone({required this.width, required this.time});

  final double width;
  final double time;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final ink = theme.secondary;
    final w = width;
    final h = w * 2.05;
    final step = time.floor().clamp(0, _captions.length - 1);
    final s = (time - step) * _stepSeconds;

    // Mode « Personnaliser » : l'écran rétrécit.
    final edit = switch (step) {
      1 => _ramp(s, 2.0, 2.6),
      2 => 1.0,
      3 => 1.0 - _ramp(s, 2.1, 2.5),
      _ => 0.0,
    };
    final pill = switch (step) {
      1 => edit,
      2 => 1.0 - _ramp(s, 1.1, 1.4),
      _ => 0.0,
    };
    final dashed = switch (step) {
      2 => _ramp(s, 1.2, 1.5),
      3 => 1.0 - _ramp(s, 1.6, 2.0),
      _ => 0.0,
    };
    final filled = step == 3 ? _ramp(s, 1.6, 2.0) : 0.0;
    final sheet = step == 3 ? _ramp(s, 0.0, 0.5) - _ramp(s, 1.6, 2.1) : 0.0;
    final check = step == 3 ? _ramp(s, 2.3, 2.7) : 0.0;

    // Géométrie (coordonnées du téléphone).
    final margin = w * 0.045;
    final contentHeight = h - 2 * margin;
    final scale = 1.0 - 0.2 * edit;
    final pivotY = margin + contentHeight * 0.2;
    double inContent(double y) => pivotY + (y - pivotY) * scale;
    final zoneTop = h * 0.29;
    final zoneHeight = w * 0.2;
    final pillTop = h * 0.85;
    final pillHeight = w * 0.1;
    final sheetHeight = h * 0.42;
    final tileSize = (w - 2 * margin - w * 0.1 - 3 * w * 0.04) / 4;
    final firstTile = Offset(
      margin + w * 0.05 + tileSize / 2,
      h - margin - sheetHeight + w * 0.3 + tileSize / 2,
    );

    // Doigt : position et visibilité selon l'étape.
    var touch = Offset(w / 2, h * 0.55);
    var touchOpacity = 0.0;
    var touchFrom = 0.0;
    switch (step) {
      case 1:
        touchOpacity = _touchOpacity(s, 0.5, 2.7);
        touchFrom = 0.5;
      case 2:
        if (s < 1.6) {
          touch = Offset(w / 2, pillTop + pillHeight / 2);
          touchOpacity = _touchOpacity(s, 0.4, 1.2);
          touchFrom = 0.4;
        } else {
          touch = Offset(w / 2, inContent(zoneTop + zoneHeight / 2));
          touchOpacity = _touchOpacity(s, 2.0, 2.9);
          touchFrom = 2.0;
        }
      case 3:
        touch = firstTile;
        touchOpacity = _touchOpacity(s, 0.8, 1.6);
        touchFrom = 0.8;
    }
    final pressed = _ramp(s, touchFrom + 0.2, touchFrom + 0.35);

    final strokeWidth = w * 0.014;

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Boutons latéraux.
          for (final (left, top, height) in [
            (-strokeWidth * 1.6, h * 0.18, h * 0.05),
            (-strokeWidth * 1.6, h * 0.26, h * 0.08),
            (w + strokeWidth * 0.6, h * 0.24, h * 0.11),
          ])
            Positioned(
              left: left,
              top: top,
              width: strokeWidth,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(strokeWidth),
                ),
              ),
            ),
          // Coque.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.55),
                border: Border.all(color: ink, width: strokeWidth),
                borderRadius: BorderRadius.circular(w * 0.16),
              ),
            ),
          ),
          // Écran verrouillé (rétréci en mode « Personnaliser »).
          Positioned(
            left: margin,
            top: margin,
            right: margin,
            bottom: margin,
            child: Transform.scale(
              scale: scale,
              alignment: const Alignment(0.0, -0.6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: ink.withValues(alpha: 0.5 * edit),
                    width: strokeWidth * 0.7,
                  ),
                  borderRadius: BorderRadius.circular(w * 0.12),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: h * 0.1 - margin,
                      child: Column(
                        children: [
                          Text(
                            'lundi 9 juin',
                            style: GoogleFonts.poppins(
                              color: ink.withValues(alpha: 0.7),
                              fontSize: w * 0.045,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '9:41',
                            style: GoogleFonts.poppins(
                              color: ink,
                              fontSize: w * 0.22,
                              fontWeight: FontWeight.w600,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Zone du widget.
                    Positioned(
                      left: w * 0.08 - margin,
                      right: w * 0.08 - margin,
                      top: zoneTop - margin,
                      height: zoneHeight,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Opacity(
                              opacity: dashed,
                              child: CustomPaint(
                                painter: _DashedRectPainter(
                                  color: ink,
                                  strokeWidth: strokeWidth * 0.6,
                                  radius: w * 0.03,
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Opacity(
                              opacity: filled,
                              child: Padding(
                                padding: EdgeInsets.all(w * 0.025),
                                child: Row(
                                  children: [
                                    for (var i = 0; i < 2; i++) ...[
                                      if (i > 0) SizedBox(width: w * 0.04),
                                      Expanded(
                                        child: _WidgetTile(
                                          width: w,
                                          // Badges « − » du mode
                                          // « Personnaliser ».
                                          editing: edit,
                                        ),
                                      ),
                                    ],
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
            ),
          ),
          // Dynamic Island.
          Positioned(
            top: h * 0.035,
            left: w * 0.35,
            right: w * 0.35,
            height: w * 0.08,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(100.0),
              ),
            ),
          ),
          // Bouton « Personnaliser ».
          Positioned(
            top: pillTop,
            left: 0,
            right: 0,
            height: pillHeight,
            child: Opacity(
              opacity: pill,
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: w * 0.06),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: ink, width: strokeWidth * 0.6),
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                  child: Text(
                    'Personnaliser',
                    style: GoogleFonts.poppins(
                      color: ink,
                      fontSize: w * 0.045,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Galerie de widgets.
          Positioned(
            left: margin,
            right: margin,
            bottom: margin,
            height: sheetHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(w * 0.12),
              ),
              child: Transform.translate(
                offset: Offset(0.0, (1.0 - sheet) * sheetHeight),
                child: _WidgetGallery(width: w, tileSize: tileSize),
              ),
            ),
          ),
          // Validation.
          Positioned(
            left: w / 2 - w * 0.09,
            top: h * 0.5,
            width: w * 0.18,
            height: w * 0.18,
            child: Transform.scale(
              scale: Curves.easeOutBack.transform(check),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.success,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_rounded,
                    color: Colors.white, size: w * 0.12),
              ),
            ),
          ),
          // Doigt.
          Positioned(
            left: touch.dx - w * 0.19,
            top: touch.dy - w * 0.19,
            width: w * 0.38,
            height: w * 0.38,
            child: Opacity(
              opacity: touchOpacity,
              child: _TouchHand(
                size: w * 0.38,
                seconds: s,
                pressed: pressed,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Galerie de widgets d'iOS : recherche « Phil'O » et grille de widgets,
/// Phil'O en premier.
class _WidgetGallery extends StatelessWidget {
  const _WidgetGallery({required this.width, required this.tileSize});

  final double width;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    final w = width;
    return Container(
      padding: EdgeInsets.fromLTRB(w * 0.05, w * 0.03, w * 0.05, 0.0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: ink.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(w * 0.08)),
      ),
      child: Column(
        children: [
          Container(
            width: w * 0.12,
            height: w * 0.015,
            decoration: BoxDecoration(
              color: ink.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(100.0),
            ),
          ),
          SizedBox(height: w * 0.04),
          Container(
            height: w * 0.1,
            padding: EdgeInsets.symmetric(horizontal: w * 0.03),
            decoration: BoxDecoration(
              color: ink.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(w * 0.03),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded,
                    color: ink.withValues(alpha: 0.6), size: w * 0.055),
                SizedBox(width: w * 0.02),
                Text(
                  'Phil\'O',
                  style: GoogleFonts.poppins(
                    color: ink,
                    fontSize: w * 0.045,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: w * 0.1 - w * 0.04 - w * 0.015 + w * 0.03),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: EdgeInsets.only(bottom: w * 0.04),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var col = 0; col < 4; col++)
                    Container(
                      width: tileSize,
                      height: tileSize,
                      decoration: BoxDecoration(
                        color: row == 0 && col == 0
                            ? Colors.white
                            : ink.withValues(alpha: 0.1),
                        border: row == 0 && col == 0
                            ? Border.all(color: ink, width: w * 0.008)
                            : null,
                        borderRadius: BorderRadius.circular(w * 0.03),
                      ),
                      padding: EdgeInsets.all(w * 0.01),
                      child: row == 0 && col == 0
                          ? Image.asset(
                              'assets/images/Untitled_design_(58).png')
                          : null,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Widget Phil'O tel qu'il apparaît sur l'écran verrouillé, avec le badge
/// « − » du mode « Personnaliser » (visible selon [editing], de 0 à 1).
class _WidgetTile extends StatelessWidget {
  const _WidgetTile({required this.width, required this.editing});

  final double width;
  final double editing;

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    final w = width;
    final badge = w * 0.065;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: w * 0.015),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              border: Border.all(color: ink.withValues(alpha: 0.35)),
              borderRadius: BorderRadius.circular(w * 0.035),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Ton affirmation\ns\'affiche ici',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: ink,
                  fontSize: w * 0.034,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: -badge * 0.35,
          top: -badge * 0.35,
          width: badge,
          height: badge,
          child: Opacity(
            opacity: editing,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: ink.withValues(alpha: 0.75),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.remove_rounded,
                  color: Colors.white, size: badge * 0.8),
            ),
          ),
        ),
      ],
    );
  }
}

/// Main qui touche l'écran : des ondes partent du bout du doigt, qui
/// s'enfonce légèrement quand [pressed] vaut 1. Le bout du doigt est au
/// centre de la zone de taille [size].
class _TouchHand extends StatelessWidget {
  const _TouchHand({
    required this.size,
    required this.seconds,
    required this.pressed,
    required this.color,
  });

  final double size;

  /// Temps écoulé, qui anime les ondes.
  final double seconds;
  final double pressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.6;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Deux ondes décalées d'une demi-période.
        for (final offset in [0.0, 0.5])
          Builder(builder: (context) {
            final phase = (seconds * 1.1 + offset) % 1.0;
            final diameter = size * (0.25 + 0.75 * phase);
            return Positioned(
              left: (size - diameter) / 2,
              top: (size - diameter) / 2,
              width: diameter,
              height: diameter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.7 * (1.0 - phase)),
                    width: size * 0.025,
                  ),
                ),
              ),
            );
          }),
        // Point de contact.
        Positioned(
          left: size * 0.4,
          top: size * 0.4,
          width: size * 0.2,
          height: size * 0.2,
          child: Transform.scale(
            scale: 0.8 + 0.4 * pressed,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
        // Main : le bout de l'index (environ 45 % / 22 % de l'icône) est
        // posé au centre.
        Positioned(
          left: size / 2 - iconSize * 0.45,
          top: size / 2 - iconSize * 0.22,
          child: Transform.scale(
            scale: 1.0 - 0.12 * pressed,
            alignment: const Alignment(-0.1, -0.56),
            child: Icon(
              Icons.touch_app_rounded,
              color: color,
              size: iconSize,
              shadows: const [
                Shadow(color: Colors.white, blurRadius: 6.0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final path = Path()
      ..addRRect(
          RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final dash = strokeWidth * 4;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash * 2) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.radius != radius;
}

/// Téléphone Android dessiné au trait, pendant de [_TutorialPhone] : appui
/// long sur l'icône Phil'O, « Widgets » dans son menu, puis le widget
/// (transparent, comme le vrai) glissé à l'endroit voulu. [time] va de 0 à 3.
class _AndroidTutorialPhone extends StatelessWidget {
  const _AndroidTutorialPhone({required this.width, required this.time});

  final double width;
  final double time;

  /// Fond d'écran : le widget transparent s'affiche dessus.
  static const wallpaper = [Color(0xFF8FB8E8), Color(0xFFE7A4C0)];

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final ink = theme.secondary;
    final w = width;
    final h = w * 2.05;
    final step = time.floor().clamp(0, _androidCaptions.length - 1);
    final s = (time - step) * _stepSeconds;
    final strokeWidth = w * 0.014;
    final margin = w * 0.045;

    // Grille d'icônes de l'écran d'accueil : 4 colonnes.
    final gap = w * 0.07;
    final icon = (w - 2 * margin - 5 * gap) / 4;
    Offset cell(int column, int row) => Offset(
          margin + gap + column * (icon + gap),
          h * 0.14 + row * (icon + gap * 1.4),
        );
    // Icône Phil'O et place libre du widget (2 × 2 cases en haut).
    final philCell = cell(1, 4);
    final philCenter = philCell + Offset(icon / 2, icon / 2);
    final widgetSlot = cell(0, 0);
    final widgetSize = Size(icon * 4 + gap * 3, icon * 2 + gap * 1.4);

    // Menu de l'appui long, au-dessus de l'icône.
    final menu = switch (step) {
      0 => _ramp(s, 1.5, 1.8),
      1 => 1.0 - _ramp(s, 1.6, 1.9),
      _ => 0.0,
    };
    final menuItemHeight = h * 0.05;
    final menuTop = philCell.dy - menuItemHeight * 3 - w * 0.06;
    final widgetsItem =
        Offset(w * 0.5, menuTop + w * 0.02 + menuItemHeight / 2);

    // Aperçu du widget, sous le menu, puis glissé jusqu'à sa place.
    final preview = switch (step) {
      1 => _ramp(s, 1.7, 2.2),
      2 => 1.0,
      _ => 0.0,
    };
    final previewCenter = Offset(w / 2, h * 0.55);
    final drag = step == 2 ? _ramp(s, 0.5, 2.0) : 0.0;
    final placed = step == 2 && s >= 2.0;
    final dropCenter =
        widgetSlot + Offset(widgetSize.width / 2, widgetSize.height / 2);
    final dragCenter = Offset.lerp(previewCenter, dropCenter, drag)!;

    // Doigt.
    var touch = philCenter;
    var touchOpacity = 0.0;
    var touchFrom = 0.0;
    switch (step) {
      case 0:
        touchOpacity = _touchOpacity(s, 0.4, 2.4);
        touchFrom = 0.4;
      case 1:
        touch = widgetsItem;
        touchOpacity = _touchOpacity(s, 0.5, 1.5);
        touchFrom = 0.5;
      case 2:
        touch = dragCenter;
        touchOpacity = _touchOpacity(s, 0.1, 2.2);
        touchFrom = 0.1;
    }
    final pressed = _ramp(s, touchFrom + 0.2, touchFrom + 0.35);
    // L'écran s'assombrit pendant l'appui long et le choix de la place.
    final dim = math.max(menu, preview * (1.0 - drag)) * 0.25;

    Widget appIcon() => Container(
          width: icon,
          height: icon,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(icon * 0.3),
          ),
        );

    // Widget transparent : le texte seul, sur le fond d'écran.
    Widget philWidget(double scale) => SizedBox(
          width: widgetSize.width * scale,
          height: widgetSize.height * scale,
          child: Center(
            child: Text(
              'Je mérite de belles choses.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: w * 0.06 * scale,
                fontWeight: FontWeight.w600,
                shadows: const [
                  Shadow(color: Color(0x66000000), blurRadius: 6.0),
                ],
              ),
            ),
          ),
        );

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Boutons latéraux (à droite sur Android).
          for (final (top, height) in [
            (h * 0.2, h * 0.1),
            (h * 0.34, h * 0.06)
          ])
            Positioned(
              left: w + strokeWidth * 0.6,
              top: top,
              width: strokeWidth,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(strokeWidth),
                ),
              ),
            ),
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(w * 0.12),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: wallpaper,
                        ),
                      ),
                    ),
                  ),
                  // Caméra.
                  Positioned(
                    left: w / 2 - w * 0.025,
                    top: margin + w * 0.02,
                    width: w * 0.05,
                    height: w * 0.05,
                    child: DecoratedBox(
                      decoration:
                          BoxDecoration(color: ink, shape: BoxShape.circle),
                    ),
                  ),
                  // Icônes (les deux premières rangées restent libres pour
                  // le widget).
                  for (var row = 2; row < 6; row++)
                    for (var column = 0; column < 4; column++)
                      if (!(row == 4 && column == 1))
                        Positioned(
                          left: cell(column, row).dx,
                          top: cell(column, row).dy,
                          child: appIcon(),
                        ),
                  if (placed)
                    Positioned(
                      left: widgetSlot.dx,
                      top: widgetSlot.dy,
                      child: philWidget(1.0),
                    ),
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: dim),
                    ),
                  ),
                  // Icône Phil'O, qui grossit un peu sous l'appui long.
                  Positioned(
                    left: philCell.dx,
                    top: philCell.dy,
                    child: Transform.scale(
                      scale: 1.0 + 0.1 * menu,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(icon * 0.3),
                        child: Image.asset(
                          'assets/images/app_launcher_icon.png',
                          width: icon,
                          height: icon,
                        ),
                      ),
                    ),
                  ),
                  // Menu de l'icône.
                  Positioned(
                    left: w * 0.18,
                    right: w * 0.18,
                    top: menuTop,
                    child: Opacity(
                      opacity: menu,
                      child: Transform.scale(
                        scale: 0.85 + 0.15 * menu,
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: w * 0.02),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(w * 0.05),
                          ),
                          child: Column(
                            children: [
                              for (final (i, label) in [
                                'Widgets',
                                'Infos sur l\'appli',
                                'Désinstaller',
                              ].indexed)
                                Container(
                                  height: menuItemHeight,
                                  alignment: Alignment.center,
                                  color: i == 0 && step == 1
                                      ? theme.action.withValues(
                                          alpha: 0.15 * _ramp(s, 0.6, 0.8))
                                      : null,
                                  child: Text(
                                    label,
                                    style: GoogleFonts.poppins(
                                      color: i == 0 ? theme.action : ink,
                                      fontSize: w * 0.045,
                                      fontWeight: i == 0
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Aperçu du widget, puis glissé à sa place.
                  if (preview > 0 && !placed)
                    Positioned(
                      left:
                          dragCenter.dx - widgetSize.width * (0.4 + 0.1 * drag),
                      top: dragCenter.dy -
                          widgetSize.height * (0.4 + 0.1 * drag),
                      child: Opacity(
                        opacity: preview,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white
                                  .withValues(alpha: 0.8 * (1.0 - drag)),
                              width: strokeWidth * 0.6,
                            ),
                            borderRadius: BorderRadius.circular(w * 0.05),
                          ),
                          child: philWidget(0.8 + 0.2 * drag),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Coque.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: ink, width: strokeWidth),
                  borderRadius: BorderRadius.circular(w * 0.12),
                ),
              ),
            ),
          ),
          // Doigt.
          Positioned(
            left: touch.dx - w * 0.19,
            top: touch.dy - w * 0.19,
            width: w * 0.38,
            height: w * 0.38,
            child: Opacity(
              opacity: touchOpacity,
              child: _TouchHand(
                size: w * 0.38,
                seconds: s,
                pressed: pressed,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Le téléphone du tutoriel (dessin du prototype, repère 220 × 400) : écran
/// verrouillé de l'iPhone ou écran d'accueil d'Android, selon [cle].
class _TelCapyPainter extends CustomPainter {
  const _TelCapyPainter(this.cle, this.t);

  final String cle;

  /// Temps en secondes, pour le doigt et le bouton qui clignote.
  final double t;

  static const _vertFonce = Color(0xFF17452F);

  void _texte(Canvas canvas, String s, double x, double y, double taille,
      FontWeight graisse, Color couleur,
      {bool centre = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: capyTexte(taille, graisse, couleur)),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    // (x, y) : ligne de base, comme dans un SVG.
    final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.paint(canvas, Offset(centre ? x - tp.width / 2 : x, y - base));
  }

  void _doigt(Canvas canvas, double x, double y) {
    // 0 à 40 % : il appuie ; 40 à 60 % : il reste ; puis il relâche.
    final u = (t % 1.7) / 1.7;
    final k = u < 0.4
        ? 1.0 - 0.2 * (u / 0.4)
        : u < 0.6
            ? 0.8
            : 0.8 + 0.2 * ((u - 0.6) / 0.4);
    canvas.drawCircle(Offset(x, y), 24.0 * k,
        Paint()..color = Colors.white.withValues(alpha: 0.35));
    canvas.drawCircle(Offset(x, y), 13.0 * k,
        Paint()..color = Colors.white.withValues(alpha: 0.85));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 220.0, size.height / 400.0);
    RRect rr(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    final blanc = Paint()..color = Colors.white;

    canvas.drawRRect(
        rr(0, 0, 220, 400, 42), Paint()..color = const Color(0xFF2A1D18));
    final ecran = rr(8, 8, 204, 384, 34);
    canvas.save();
    canvas.clipRRect(ecran);
    canvas.drawRRect(ecran, Paint()..color = const Color(0xFF9FD8EE));
    canvas.drawPath(
        Path()
          ..moveTo(8, 268)
          ..quadraticBezierTo(70, 246, 120, 262)
          ..quadraticBezierTo(170, 278, 212, 250)
          ..lineTo(212, 392)
          ..lineTo(8, 392)
          ..close(),
        Paint()..color = const Color(0xFF7FD08A));
    canvas.drawPath(
        Path()
          ..moveTo(8, 312)
          ..quadraticBezierTo(80, 292, 140, 306)
          ..quadraticBezierTo(200, 320, 212, 298)
          ..lineTo(212, 392)
          ..lineTo(8, 392)
          ..close(),
        Paint()..color = const Color(0xFF43A566));
    canvas.restore();

    if (cle == 'verrou' || cle == 'appui' || cle == 'perso' || cle == 'fin') {
      final j = DateTime.now();
      const jours = [
        'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', //
        'dimanche',
      ];
      const mois = [
        'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', //
        'août', 'septembre', 'octobre', 'novembre', 'décembre',
      ];
      _texte(canvas, '${jours[j.weekday - 1]} ${j.day} ${mois[j.month - 1]}',
          110, 64, 13, FontWeight.w600, _vertFonce,
          centre: true);
      _texte(canvas, '9:41', 110, 116, 52, FontWeight.w700, _vertFonce,
          centre: true);
      switch (cle) {
        case 'verrou':
          final o = 0.625 + 0.375 * math.cos(t / 1.6 * 2 * math.pi);
          canvas.drawRRect(rr(211, 120, 7, 54, 3.5),
              Paint()..color = const Color(0xFFFFCF5C).withValues(alpha: o));
        case 'appui':
          _doigt(canvas, 110, 230);
        case 'perso':
          // Zone sous l'heure, en pointillés.
          final trait = Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0;
          final contour = Path()..addRRect(rr(26, 130, 168, 46, 12));
          for (final m in contour.computeMetrics()) {
            for (var d = 0.0; d < m.length; d += 13.0) {
              canvas.drawPath(
                  m.extractPath(d, math.min(d + 7.0, m.length)), trait);
            }
          }
          canvas.drawRRect(rr(56, 338, 108, 34, 17), blanc);
          _texte(canvas, 'Personnaliser', 110, 360, 13, FontWeight.w600,
              const Color(0xFF40241C),
              centre: true);
          _doigt(canvas, 110, 153);
        case 'fin':
          canvas.drawRRect(rr(26, 130, 168, 46, 14),
              Paint()..color = Colors.white.withValues(alpha: 0.9));
          _texte(canvas, 'Je mérite de', 38, 150, 11.5, FontWeight.w600,
              _vertFonce);
          _texte(canvas, 'belles choses.', 38, 165, 11.5, FontWeight.w600,
              _vertFonce);
      }
      return;
    }

    // Android : l'écran d'accueil et ses icônes.
    if (cle == 'fin2') {
      canvas.drawRRect(rr(24, 52, 172, 86, 20),
          Paint()..color = Colors.white.withValues(alpha: 0.92));
      _texte(canvas, 'Je mérite de', 40, 90, 14, FontWeight.w600, _vertFonce);
      _texte(
          canvas, 'belles choses.', 40, 109, 14, FontWeight.w600, _vertFonce);
    }
    const couleurs = [
      Color(0xFFFF8D7A), Color(0xFFFFD45C), Color(0xFF7F8FDC), //
      Color(0xFF62BF8A), Color(0xFF5FA8F0), Color(0xFFFFCF5C),
      Color(0xFFF58AB8), Color(0xFFA99BF2),
    ];
    for (var n = 0; n < 8; n++) {
      canvas.drawRRect(
          rr(26.0 + (n % 4) * 44.0, 190.0 + (n ~/ 4) * 48.0, 34, 34, 11),
          Paint()..color = couleurs[n]);
    }
    if (cle == 'icone') _doigt(canvas, 87, 255);
    if (cle == 'menu') {
      canvas.drawRRect(rr(52, 124, 138, 104, 18), blanc);
      _texte(canvas, 'Widgets', 70, 154, 13.5, FontWeight.w700,
          const Color(0xFF40241C));
      canvas.drawLine(const Offset(64, 166), const Offset(178, 166),
          Paint()..color = const Color(0xFFEEEEEE));
      _texte(canvas, 'Infos sur l’appli', 70, 188, 13, FontWeight.w400,
          const Color(0xFF7C7067));
      _texte(canvas, 'Désinstaller', 70, 214, 13, FontWeight.w400,
          const Color(0xFF7C7067));
      _doigt(canvas, 150, 149);
    }
  }

  @override
  bool shouldRepaint(_TelCapyPainter old) => old.cle != cle || old.t != t;
}
