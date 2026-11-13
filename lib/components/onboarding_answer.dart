import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Écart entre deux réponses de l'onboarding.
const kOnboardingAnswerGap = 14.0;

/// Case de réponse de l'onboarding : simple case blanche à fin contour rose,
/// remplie de rose une fois choisie. Toutes les questions utilisent la même
/// case (même largeur, hauteur et texte).
class OnboardingAnswerBox extends StatelessWidget {
  const OnboardingAnswerBox({
    super.key,
    required this.label,
    required this.selected,
    this.chip = false,
  });

  final String label;
  final bool selected;

  /// Petite case d'une grille à choix multiples (sujets), avec « + » ou
  /// coche devant le texte.
  final bool chip;

  /// Largeur des réponses en liste.
  static double widthOf(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * 0.84).clamp(0.0, 380.0);

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final textColor = selected ? Colors.white : theme.secondary;
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.poppins(
        color: textColor,
        fontSize: chip ? 13.5 : 16.0,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: chip ? double.infinity : widthOf(context),
      constraints: BoxConstraints(minHeight: chip ? 48.0 : 58.0),
      padding: EdgeInsets.symmetric(
        horizontal: chip ? 12.0 : 20.0,
        vertical: chip ? 6.0 : 10.0,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? theme.action : Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(
          color: selected ? theme.action : kPhilSoftPink,
          width: 1.5,
        ),
      ),
      child: chip
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? Icons.check_rounded : Icons.add_rounded,
                  color: selected ? Colors.white : theme.action,
                  size: 18.0,
                ),
                const SizedBox(width: 6.0),
                Flexible(child: text),
              ],
            )
          : text,
    );
  }
}
