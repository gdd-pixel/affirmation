import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Source des affirmations affichées par le widget ou envoyées en
/// notification. `mode` est la valeur enregistrée sur le compte.
class AffirmationSource {
  const AffirmationSource(this.mode, this.title, this.subtitle, this.image);

  final String mode;
  final String title;
  final String subtitle;
  final String image;
}

const kAffirmationSources = [
  AffirmationSource(
    'general',
    'Affirmations générales',
    'Une sélection positive choisie automatiquement',
    'assets/images/Untitled_design_(58).png',
  ),
  AffirmationSource(
    'favorites',
    'Mes favoris',
    'Affiche les affirmations que tu as aimées',
    'assets/images/Untitled_design_(73).png',
  ),
  AffirmationSource(
    'myAffirmations',
    'Mes manifestations',
    'Affiche les affirmations que tu souhaites manifester',
    'assets/images/Untitled_design_-_2026-05-19T152640.565.png',
  ),
];

/// Carte de choix d'une source d'affirmations (bouton radio à droite).
class AffirmationSourceCard extends StatelessWidget {
  const AffirmationSourceCard({
    super.key,
    required this.source,
    required this.selected,
    required this.onTap,
  });

  final AffirmationSource source;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: selected ? theme.secondary : const Color(0xFFE3D6D2),
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Image.asset(source.image, width: 46.0, height: 46.0),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.title,
                    style: GoogleFonts.poppins(
                      color: theme.secondary,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    source.subtitle,
                    style: GoogleFonts.poppins(
                      color: theme.secondaryText,
                      fontSize: 10.0,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: theme.secondary,
              size: 22.0,
            ),
          ],
        ),
      ),
    );
  }
}
