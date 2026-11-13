import '/components/phil_style.dart';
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
    this.compact = false,
  });

  final AffirmationSource source;
  final bool selected;
  final VoidCallback onTap;

  /// Version plus resserrée (page Widgets).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return PhilCard(
      onTap: onTap,
      selected: selected,
      radius: 20.0,
      shadowOffset: 5.0,
      padding: EdgeInsets.symmetric(
          horizontal: 14.0, vertical: compact ? 13.0 : 12.0),
      child: Row(
        children: [
          Image.asset(source.image,
              width: compact ? 44.0 : 46.0, height: compact ? 44.0 : 46.0),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source.title.toUpperCase(),
                  style: philCardLabelStyle(context, fontSize: 13.0),
                ),
                const SizedBox(height: 2.0),
                Text(
                  source.subtitle,
                  style: GoogleFonts.poppins(
                    color: kPhilSubtitle,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          // Pastille cochée, comme les cartes des catégories.
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 22.0,
            height: 22.0,
            decoration: BoxDecoration(
              color: selected ? theme.action : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? theme.action : kPhilCardShadow,
                width: 1.5,
              ),
            ),
            child: selected
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 15.0)
                : null,
          ),
        ],
      ),
    );
  }
}
