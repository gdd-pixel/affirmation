import 'dart:ui' show ImageFilter;

import '/components/daily_goals_home.dart' show kHomeSky;
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ciel de l'entrée dans l'app, après l'onboarding : des nuages cotonneux
/// dérivent sur le bleu de l'accueil. Il sert de fond à « Bienvenue dans
/// Phil'O ! » et aux écrans de l'introduction.
///
/// Avec [descending], on redescend sur terre : les nuages filent vers le
/// haut en grossissant, comme si on les traversait, avant que les collines
/// de l'accueil arrivent par le bas.
class PhilSky extends StatelessWidget {
  const PhilSky({super.key, this.descending = false});

  final bool descending;

  /// Durée de la traversée des nuages.
  static const descent = Duration(milliseconds: 1600);

  /// Nuages : position (fraction de l'écran), largeur, dérive horizontale.
  static const _clouds = [
    (0.52, 0.10, 210.0, -26.0),
    (-0.12, 0.25, 130.0, 22.0),
    (0.76, 0.63, 150.0, -20.0),
    (-0.08, 0.77, 170.0, 24.0),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ColoredBox(
      color: kHomeSky,
      child: Stack(
        children: [
          for (final (i, (x, y, width, drift)) in _clouds.indexed)
            Positioned(
              left: size.width * x,
              top: size.height * y,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: descending ? 1.0 : 0.0),
                duration: descent,
                curve: Curves.easeInCubic,
                builder: (context, t, child) => Transform.translate(
                  // Les nuages du bas partent un peu plus vite.
                  offset: Offset(0.0, -size.height * (1.1 + 0.3 * y) * t),
                  child: Transform.scale(scale: 1.0 + 0.7 * t, child: child),
                ),
                child: _SoftCloud(width: width)
                    .animate()
                    .fadeIn(delay: (100 * i).ms, duration: 900.ms)
                    .moveX(
                        begin: -drift,
                        end: 0.0,
                        duration: 1400.ms,
                        curve: Curves.easeOutCubic)
                    .then()
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveX(
                        begin: 0.0,
                        end: drift,
                        duration: (5000 + 700 * i).ms,
                        curve: Curves.easeInOut),
              ),
            ),
        ],
      ),
    );
  }
}

/// « Bienvenue dans Phil'O ! », au centre du ciel.
class PhilWelcomeTitle extends StatelessWidget {
  const PhilWelcomeTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30.0),
        child: Text(
          'Bienvenue dans Phil\'O !',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: FlutterFlowTheme.of(context).secondary,
            fontSize: 27.0,
            fontWeight: FontWeight.w800,
          ),
        )
            .animate(delay: 350.ms)
            .fadeIn(duration: 600.ms)
            .scaleXY(
                begin: 0.85,
                end: 1.0,
                duration: 700.ms,
                curve: Curves.easeOutBack)
            .blurXY(begin: 6.0, end: 0.0, duration: 600.ms),
      ),
    );
  }
}

/// Nuage blanc aux bords flous, comme du coton.
class _SoftCloud extends StatelessWidget {
  const _SoftCloud({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
      child: CustomPaint(
        size: Size(width, width * 0.55),
        painter: _CloudPainter(),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.95);
    final w = size.width;
    final h = size.height;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(
            w * 0.04, h * 0.5, w * 0.96, h * 0.95, Radius.circular(h * 0.25)),
        paint,
      )
      ..drawCircle(Offset(w * 0.28, h * 0.58), h * 0.3, paint)
      ..drawCircle(Offset(w * 0.5, h * 0.4), h * 0.38, paint)
      ..drawCircle(Offset(w * 0.72, h * 0.55), h * 0.3, paint);
  }

  @override
  bool shouldRepaint(_CloudPainter oldDelegate) => false;
}
