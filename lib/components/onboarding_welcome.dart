import '/backend/grammatical_gender.dart';
import 'dart:async';
import 'dart:math' as math;

import '/components/app_themes.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Premier écran de l'onboarding : un carrousel de 3 slides qui montrent
/// l'app en action (fil d'affirmations, widget de l'écran verrouillé,
/// mascotte qui reprend confiance). Les slides défilent toutes seules et
/// l'utilisateur peut aussi les faire glisser.
class OnboardingWelcome extends StatefulWidget {
  const OnboardingWelcome({super.key});

  @override
  State<OnboardingWelcome> createState() => _OnboardingWelcomeState();
}

class _Slide {
  const _Slide(this.title, this.subtitle, this.demo);

  final String title;
  final String subtitle;
  final Widget demo;
}

const _slides = [
  _Slide(
    'Des mots qui te font du bien chaque jour',
    'Des affirmations positives choisies pour toi, à faire défiler '
        'quand tu en as besoin',
    _FeedDemo(),
  ),
  _Slide(
    'Sur ton écran, sans même ouvrir l\'app',
    'Ton widget et tes notifications t\'accompagnent tout au long '
        'de la journée',
    _LockScreenDemo(),
  ),
  _Slide(
    'Reprends confiance en toi',
    'Jour après jour, les bons mots changent ta façon de penser',
    _MascotDemo(),
  ),
];

/// Durée d'affichage d'une slide avant de passer à la suivante.
const _slideDuration = Duration(milliseconds: 4500);

class _OnboardingWelcomeState extends State<OnboardingWelcome> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Relance le défilement automatique (aussi après un glissement manuel).
  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_slideDuration, (_) {
      if (!_controller.hasClients) {
        return;
      }
      _controller.animateToPage(
        (_page + 1) % _slides.length,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final slide = _slides[index];
              return Listener(
                // Un glissement manuel remet le compteur à zéro.
                onPointerDown: (_) => _restartTimer(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 16.0),
                      Expanded(child: Center(child: slide.demo)),
                      const SizedBox(height: 22.0),
                      Text(
                        slide.title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: theme.secondary,
                          fontSize: 22.0,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        slide.subtitle,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: theme.secondaryText,
                          fontSize: 14.0,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3.0),
                width: i == _page ? 18.0 : 6.0,
                height: 6.0,
                decoration: BoxDecoration(
                  color: theme.secondary
                      .withValues(alpha: i == _page ? 1.0 : 0.25),
                  borderRadius: BorderRadius.circular(100.0),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14.0),
        Padding(
          padding: const EdgeInsets.fromLTRB(30.0, 0.0, 30.0, 16.0),
          child: Text(
            'En continuant, tu acceptes nos conditions d\'utilisation et de '
            'confidentialité',
            textAlign: TextAlign.center,
            style: GoogleFonts.raleway(
              color: const Color(0xFFAFADAD),
              fontSize: 11.0,
            ),
          ),
        ),
      ],
    );
  }
}

/// Avancement (0 à 1, adouci) entre les instants [from] et [to].
double _ramp(double seconds, double from, double to) => Curves.easeInOut
    .transform(((seconds - from) / (to - from)).clamp(0.0, 1.0));

/// Animation en boucle de durée [seconds] ; [builder] reçoit le temps
/// écoulé dans la boucle.
class _Loop extends StatefulWidget {
  const _Loop({required this.seconds, required this.builder});

  final double seconds;
  final Widget Function(BuildContext context, double time) builder;

  @override
  State<_Loop> createState() => _LoopState();
}

class _LoopState extends State<_Loop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) =>
            widget.builder(context, _controller.value * widget.seconds),
      );
}

// ---------------------------------------------------------------------------
// Slide 1 : le fil d'affirmations.
// ---------------------------------------------------------------------------

const _feedAffirmations = [
  'Je suis capable de grandes choses',
  'Je m\'autorise à avancer à mon rythme',
  'Aujourd\'hui, je choisis la confiance',
  'Chaque jour, je deviens une meilleure version de moi',
];

/// Temps passé sur chaque affirmation, dont [_feedSwipe] de glissement.
const _feedStep = 1.8;
const _feedSwipe = 0.45;

class _FeedDemo extends StatelessWidget {
  const _FeedDemo();

  @override
  Widget build(BuildContext context) {
    final philTheme = philThemeById('nuagerose');
    return LayoutBuilder(builder: (context, constraints) {
      final height = math.min(constraints.maxHeight, 420.0);
      final width = math.min(height * 0.62, constraints.maxWidth);
      return _Loop(
        seconds: _feedStep * _feedAffirmations.length,
        builder: (context, t) {
          final index = (t / _feedStep).floor() % _feedAffirmations.length;
          final local = t - index * _feedStep;
          final swipe = _ramp(local, _feedStep - _feedSwipe, _feedStep);
          // Le cœur s'allume sur la deuxième affirmation.
          final liked = index == 1 ? _ramp(local, 0.5, 0.75) : 0.0;

          Widget affirmation(int i, double offset, double opacity) =>
              Transform.translate(
                offset: Offset(0.0, offset * height),
                child: Opacity(
                  opacity: opacity,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: width * 0.1),
                      child: Text(
                        _feedAffirmations[i],
                        textAlign: TextAlign.center,
                        style: philTheme.textStyle(width * 0.068),
                      ),
                    ),
                  ),
                ),
              );

          return Container(
            width: width,
            height: height,
            clipBehavior: Clip.antiAlias,
            decoration: philTheme.decoration(
              borderRadius: BorderRadius.circular(width * 0.09),
            ),
            child: Stack(
              children: [
                affirmation(index, -swipe, 1.0 - swipe),
                affirmation(
                    (index + 1) % _feedAffirmations.length, 1.0 - swipe, swipe),
                // Cœur (favori).
                Positioned(
                  right: width * 0.08,
                  bottom: width * 0.08,
                  child: Transform.scale(
                    scale: 1.0 + 0.35 * math.sin(math.pi * liked),
                    child: Icon(
                      liked > 0.5 && index == 1
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: philTheme.textColor,
                      size: width * 0.11,
                    ),
                  ),
                ),
                // Indication du geste : glisser vers le haut.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: width * 0.08,
                  child: Opacity(
                    opacity: 0.8,
                    child: Transform.translate(
                      offset: Offset(
                          0.0, -width * 0.03 * math.sin(t * math.pi * 1.5)),
                      child: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        color: philTheme.textColor,
                        size: width * 0.1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Slide 2 : l'écran verrouillé avec le widget et une notification.
// ---------------------------------------------------------------------------

const _widgetAffirmations = [
  'Je mérite le meilleur',
  'Je crois en moi',
  'Je suis en paix',
];

class _LockScreenDemo extends StatelessWidget {
  const _LockScreenDemo();

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    final wallpaper = philThemeById('nuagerose');
    return LayoutBuilder(builder: (context, constraints) {
      final height = math.min(constraints.maxHeight, 420.0);
      final width = math.min(height * 0.5, constraints.maxWidth);
      final stroke = width * 0.03;
      return _Loop(
        seconds: 4.5,
        builder: (context, t) {
          // Le widget change d'affirmation toutes les 1,5 seconde.
          final index = (t / 1.5).floor() % _widgetAffirmations.length;
          final fade = _ramp(t - index * 1.5, 0.0, 0.3);
          // Une notification monte, reste, puis redescend.
          final notification = _ramp(t, 1.2, 1.6) - _ramp(t, 3.8, 4.2);

          return Container(
            width: width,
            height: height,
            padding: EdgeInsets.all(stroke * 1.4),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: ink, width: stroke),
              borderRadius: BorderRadius.circular(width * 0.17),
            ),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: wallpaper.decoration(
                borderRadius: BorderRadius.circular(width * 0.13),
              ),
              child: Stack(
                children: [
                  // Dynamic Island.
                  Positioned(
                    top: width * 0.04,
                    left: width * 0.32,
                    right: width * 0.32,
                    height: width * 0.08,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                    ),
                  ),
                  Positioned(
                    top: width * 0.2,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        Text(
                          'lundi 9 juin',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: width * 0.055,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '9:41',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: width * 0.26,
                            fontWeight: FontWeight.w600,
                            height: 1.05,
                          ),
                        ),
                        SizedBox(height: width * 0.04),
                        // Widget Phil'O.
                        Container(
                          width: width * 0.72,
                          height: width * 0.2,
                          alignment: Alignment.center,
                          padding:
                              EdgeInsets.symmetric(horizontal: width * 0.04),
                          child: Opacity(
                            opacity: fade,
                            child: Text(
                              _widgetAffirmations[index],
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: width * 0.055,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Notification Phil'O.
                  Positioned(
                    left: width * 0.05,
                    right: width * 0.05,
                    bottom: width * 0.12,
                    child: Opacity(
                      opacity: notification,
                      child: Transform.translate(
                        offset: Offset(0.0, (1.0 - notification) * width * 0.2),
                        child: _NotificationBanner(width: width),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }
}

class _NotificationBanner extends StatelessWidget {
  const _NotificationBanner({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final ink = FlutterFlowTheme.of(context).secondary;
    final w = width;
    return Container(
      padding: EdgeInsets.all(w * 0.035),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(w * 0.06),
      ),
      child: Row(
        children: [
          Container(
            width: w * 0.13,
            height: w * 0.13,
            padding: EdgeInsets.all(w * 0.01),
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).primary,
              borderRadius: BorderRadius.circular(w * 0.03),
            ),
            child: Image.asset('assets/images/Untitled_design_(58).png'),
          ),
          SizedBox(width: w * 0.03),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phil\'O',
                  style: GoogleFonts.poppins(
                    color: ink,
                    fontSize: w * 0.048,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  accord('Tu es plus fort·e que tu ne le crois'),
                  maxLines: 2,
                  style: GoogleFonts.poppins(
                    color: ink,
                    fontSize: w * 0.045,
                    height: 1.25,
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

// ---------------------------------------------------------------------------
// Slide 3 : la mascotte qui reprend confiance.
// ---------------------------------------------------------------------------

class _MascotMood {
  const _MascotMood(this.image, this.bubble);

  final String image;
  final String bubble;
}

const _moods = [
  _MascotMood(
      'assets/images/Untitled_design_(95).png', 'Pas facile aujourd\'hui…'),
  _MascotMood(
    'assets/images/Untitled_design_-_2026-05-19T101556.830.png',
    'Je suis capable',
  ),
  _MascotMood(
    'assets/images/Untitled_design_-_2026-05-19T100230.162.png',
    'Je crois en moi !',
  ),
];

/// Temps passé sur chaque humeur.
const _moodStep = 1.5;

class _MascotDemo extends StatelessWidget {
  const _MascotDemo();

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      final size = math.min(constraints.maxHeight, constraints.maxWidth) * 0.9;
      return _Loop(
        seconds: _moodStep * _moods.length,
        builder: (context, t) {
          final index = (t / _moodStep).floor() % _moods.length;
          final local = t - index * _moodStep;
          final appear = _ramp(local, 0.0, 0.45);
          final mood = _moods[index];
          final proud = index == _moods.length - 1;

          return SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Halo doux derrière la mascotte, plus vif quand elle va
                // mieux.
                Container(
                  width: size * 0.8,
                  height: size * 0.8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        Colors.white.withValues(alpha: 0.35 + 0.25 * index / 2),
                  ),
                ),
                // Étincelles quand elle est fière.
                if (proud)
                  for (var i = 0; i < 6; i++)
                    Builder(builder: (context) {
                      final angle = i * math.pi / 3 + 0.3;
                      final distance = size * (0.3 + 0.14 * appear);
                      return Transform.translate(
                        offset: Offset(math.cos(angle) * distance,
                            math.sin(angle) * distance - size * 0.05),
                        child: Opacity(
                          opacity: appear * (1.0 - _ramp(local, 1.1, 1.45)),
                          child: Icon(
                            i.isEven
                                ? Icons.auto_awesome_rounded
                                : Icons.favorite_rounded,
                            color: i.isEven
                                ? const Color(0xFFF2B84B)
                                : const Color(0xFFE57373),
                            size: size * 0.08,
                          ),
                        ),
                      );
                    }),
                // Mascotte : rebondit à chaque changement d'humeur.
                Transform.translate(
                  offset: Offset(0.0, size * 0.06),
                  child: Transform.scale(
                    scale: 0.85 + 0.15 * Curves.easeOutBack.transform(appear),
                    child: Opacity(
                      opacity: _ramp(local, 0.0, 0.25) *
                          (1.0 - _ramp(local, _moodStep - 0.2, _moodStep)),
                      child: Image.asset(
                        mood.image,
                        width: size * 0.62,
                        height: size * 0.62,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                // Bulle.
                Positioned(
                  top: 0,
                  child: Opacity(
                    opacity: _ramp(local, 0.25, 0.6) *
                        (1.0 - _ramp(local, _moodStep - 0.25, _moodStep)),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: size * 0.06, vertical: size * 0.025),
                      decoration: BoxDecoration(
                        color: proud ? theme.secondary : Colors.white,
                        borderRadius: BorderRadius.circular(100.0),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A473026),
                            blurRadius: 10.0,
                            offset: Offset(0.0, 3.0),
                          ),
                        ],
                      ),
                      child: Text(
                        mood.bubble,
                        style: GoogleFonts.poppins(
                          color: proud ? Colors.white : theme.secondary,
                          fontSize: size * 0.055,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    });
  }
}
