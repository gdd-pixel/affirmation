import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';

/// Pourquoi les affirmations, pendant l'onboarding : Phil' dans un cercle
/// qui se remplit, suivi d'une phrase courte. Pas de chiffre : aucun ne
/// serait sourcé (règle Apple et règle de l'app : pas de statistiques
/// inventées).
class StudyStatWidget extends StatelessWidget {
  const StudyStatWidget({super.key});

  /// Le cercle se remplit en 3 s.
  static const _fillDuration = Duration(milliseconds: 3000);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    // Graphique et mots en gras : couleur de l'app.
    final strong = theme.action;
    final muted = theme.secondary.withValues(alpha: 0.75);

    TextStyle textStyle(Color color, FontWeight weight) => GoogleFonts.poppins(
          color: color,
          fontSize: 18.0,
          fontWeight: weight,
          height: 1.55,
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(30.0, 27.0, 30.0, 0.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text(
            'Pourquoi les affirmations ?',
            textAlign: TextAlign.center,
            style: textStyle(muted, FontWeight.w400),
          ),
          const SizedBox(height: 56.0),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: _fillDuration,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => CircularPercentIndicator(
              percent: value,
              radius: 91.0,
              lineWidth: 11.0,
              circularStrokeCap: CircularStrokeCap.round,
              progressColor: strong,
              backgroundColor: kPhilSoftPink,
              center: Image.asset(
                'assets/images/Untitled_design_(63).png',
                width: 130.0,
                height: 130.0,
              ),
            ),
          ),
          const SizedBox(height: 55.0),
          Text.rich(
            TextSpan(
              style: textStyle(muted, FontWeight.w400),
              children: [
                const TextSpan(
                  text: 'Les lire et les répéter chaque jour aide à\n',
                ),
                TextSpan(
                  text: 'apaiser le stress\n',
                  style: textStyle(strong, FontWeight.w700),
                ),
                const TextSpan(text: 'et à '),
                TextSpan(
                  text: 'reprendre confiance',
                  style: textStyle(strong, FontWeight.w700),
                ),
                const TextSpan(text: ' en soi.'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
