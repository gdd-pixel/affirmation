import '/backend/grammatical_gender.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Page « Tu n'es pas seul·e » de l'onboarding
/// ([OnboardingStep.reassurance]) : après les questions sur ce que la
/// personne vit, la rassurer avant de présenter Phil'O.
class OnboardingReassurance extends StatelessWidget {
  const OnboardingReassurance({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/Untitled_design_(73).png',
            width: 140.0,
            height: 140.0,
          )
              .animate()
              .fadeIn(duration: 500.ms)
              .scaleXY(begin: 0.85, end: 1.0, curve: Curves.easeOutBack),
          const SizedBox(height: 28.0),
          Text(
            accord('Tu n\'es pas seul·e'),
            textAlign: TextAlign.center,
            style: GoogleFonts.raleway(
              color: theme.secondary,
              fontSize: 26.0,
              fontWeight: FontWeight.w800,
            ),
          ).animate().fadeIn(delay: 250.ms, duration: 500.ms),
          const SizedBox(height: 16.0),
          Text(
            'Beaucoup de personnes qui commencent Phil\'O ressentent '
            'exactement la même chose que toi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.raleway(
              color: theme.secondary,
              fontSize: 17.0,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ).animate().fadeIn(delay: 600.ms, duration: 500.ms),
          const SizedBox(height: 24.0),
          Container(
            padding: const EdgeInsets.all(18.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Text(
              'Ce que tu vis n\'a rien d\'anormal. Et la bonne nouvelle, '
              'c\'est que ta façon de penser peut changer, un petit pas '
              'après l\'autre.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: theme.secondary,
                fontSize: 14.0,
                height: 1.5,
              ),
            ),
          ).animate().fadeIn(delay: 1000.ms, duration: 500.ms).moveY(
                begin: 12.0,
                end: 0.0,
                delay: 1000.ms,
                curve: Curves.easeOut,
              ),
        ],
      ),
    );
  }
}
