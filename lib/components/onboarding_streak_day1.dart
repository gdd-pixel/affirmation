import 'dart:math' as math;

import '/components/phil_speech.dart';
import '/custom_code/phil_haptics.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// « Jour 1, ton évolution commence aujourd'hui »
/// ([OnboardingStep.streakDay1]) : Phil' sur fond de rayons, la série à 1 et
/// les 7 prochains jours, aujourd'hui coché.
class OnboardingStreakDay1 extends StatefulWidget {
  const OnboardingStreakDay1({super.key});

  @override
  State<OnboardingStreakDay1> createState() => _OnboardingStreakDay1State();
}

class _OnboardingStreakDay1State extends State<OnboardingStreakDay1> {
  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  void initState() {
    super.initState();
    // Quand le « 1 » apparaît : la vibration de fête, puis un petit choc
    // quand aujourd'hui se coche.
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        PhilHaptics.celebrate();
      }
    });
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (mounted) {
        PhilHaptics.mediumImpact();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Les rayons sont dessinés derrière tout l'écran, sur toute sa largeur :
    // une copie invisible de la mise en page les place exactement derrière
    // Phil'.
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: _layout(context, raysWidth: constraints.maxWidth),
            ),
          ),
          _layout(context),
        ],
      ),
    );
  }

  /// Mise en page de l'écran. Avec [raysWidth], seuls les rayons sont
  /// visibles (le reste garde sa place sans être affiché).
  Widget _layout(BuildContext context, {double? raysWidth}) {
    final theme = FlutterFlowTheme.of(context);
    final today = DateTime.now().weekday - 1;
    final rays = raysWidth != null;
    Widget hide(Widget child) => rays
        ? Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: child,
          )
        : child;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          hide(Text(
            'Jour 1, ton évolution\ncommence aujourd\'hui',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: theme.action,
              fontSize: 22.0,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ).animate().fadeIn(duration: 500.ms)),
          const SizedBox(height: 8.0),
          SizedBox(
            height: 320.0,
            child: rays
                ? OverflowBox(
                    minWidth: raysWidth,
                    maxWidth: raysWidth,
                    minHeight: 640.0,
                    maxHeight: 640.0,
                    child: _rays(theme.action),
                  )
                : Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Halo lumineux qui pulse derrière Phil'.
                      Container(
                        width: 250.0,
                        height: 250.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white,
                              Colors.white.withValues(alpha: 0.85),
                              theme.action.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      )
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scaleXY(
                              begin: 0.85,
                              end: 1.12,
                              duration: 1400.ms,
                              curve: Curves.easeInOut)
                          .fade(begin: 0.75, end: 1.0, duration: 1400.ms),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(kPhilMainMascot,
                                  width: 150.0, height: 150.0)
                              .animate()
                              .scaleXY(
                                begin: 0.6,
                                end: 1.0,
                                duration: 600.ms,
                                curve: Curves.easeOutBack,
                              ),
                          Text(
                            '1',
                            style: GoogleFonts.poppins(
                              color: theme.action,
                              fontSize: 64.0,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ).animate().fadeIn(delay: 400.ms).scaleXY(
                                begin: 1.6,
                                end: 1.0,
                                delay: 400.ms,
                                curve: Curves.easeOutBack,
                              ),
                          Text(
                            'JOUR DE SÉRIE',
                            style: GoogleFonts.poppins(
                              color: theme.action,
                              fontSize: 24.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ).animate().fadeIn(delay: 600.ms),
                        ],
                      ),
                    ],
                  ),
          ),
          hide(Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12.0),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14.0, vertical: 12.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFF57A8B),
                  borderRadius: BorderRadius.circular(18.0),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _letters[(today + i) % 7],
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5.0),
                          if (i == 0)
                            Container(
                              width: 28.0,
                              height: 28.0,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2.5),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 18.0,
                              ),
                            ).animate().scaleXY(
                                  begin: 0.0,
                                  end: 1.0,
                                  delay: 900.ms,
                                  curve: Curves.easeOutBack,
                                )
                          else
                            Container(
                              width: 28.0,
                              height: 28.0,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFB4515E),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14.0),
              Text(
                'Ouvre l\'app et rends visite à Phil\' tous les jours pour '
                'garder ta série de bien-être mental !',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: theme.action,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          )),
        ],
      ),
    );
  }

  /// Grands rayons roses qui tournent, s'estompent vers le haut et le bas,
  /// et respirent ; ils touchent les bords de l'écran.
  Widget _rays(Color color) => ClipRect(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const RadialGradient(
            radius: 0.8,
            colors: [Colors.white, Colors.transparent],
            stops: [0.35, 1.0],
          ).createShader(rect),
          child: _Sunburst(color: color)
              .animate(onPlay: (c) => c.repeat())
              .rotate(duration: 24.seconds),
        ),
      )
          .animate()
          .fadeIn(duration: 700.ms)
          .scaleXY(
              begin: 0.3, end: 1.0, duration: 900.ms, curve: Curves.easeOutBack)
          .then()
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
              begin: 1.0,
              end: 1.08,
              duration: 1800.ms,
              curve: Curves.easeInOut);
}

/// Rayons clairs derrière Phil'.
class _Sunburst extends StatelessWidget {
  const _Sunburst({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SunburstPainter(color));
}

class _SunburstPainter extends CustomPainter {
  _SunburstPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.longestSide;
    final paint = Paint()..color = color.withValues(alpha: 0.22);
    const rays = 16;
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays;
      const half = math.pi / rays / 2;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(center.dx + radius * math.cos(a - half),
              center.dy + radius * math.sin(a - half))
          ..lineTo(center.dx + radius * math.cos(a + half),
              center.dy + radius * math.sin(a + half))
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SunburstPainter oldDelegate) =>
      oldDelegate.color != color;
}
