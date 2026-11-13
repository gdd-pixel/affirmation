import '/flutter_flow/flutter_flow_theme.dart';
import '/inscription/onboarding_steps.dart';
import 'package:flutter/material.dart';

/// Hauteur de l'en-tête (la même sur les écrans sans barre).
const _headerHeight = 44.0;

/// Remplissage des barres, comme la jauge « Objectif du jour ».
const _sectionGreen = Color(0xFF9CC14A);
const _track = Color(0xFFECEEE2);

/// Haut des écrans de l'onboarding : bouton retour et la barre de
/// progression de la partie en cours ([OnboardingSection]), qui se remplit
/// au fil de ses étapes. À chaque nouvelle partie, une nouvelle barre
/// arrive, vide. La dernière partie (Engagement) n'a pas de barre.
class OnboardingProgressHeader extends StatelessWidget {
  const OnboardingProgressHeader({
    super.key,
    required this.step,
    this.onBack,
  });

  final OnboardingStep step;

  /// `null` : pas de retour possible depuis cette étape.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final current = onboardingSectionOf(step);
    if (current == null) {
      return const SizedBox(height: _headerHeight);
    }
    final last = current == OnboardingSection.values.last;
    return SizedBox(
      height: _headerHeight,
      child: Row(
        children: [
          AnimatedOpacity(
            opacity: onBack == null ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: GestureDetector(
              onTap: onBack,
              child: Container(
                width: 34.0,
                height: 34.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFD3D9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_left_rounded,
                  color: theme.action,
                  size: 24.0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position:
                      Tween(begin: const Offset(0.15, 0.0), end: Offset.zero)
                          .animate(animation),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, if (current != null) current],
              ),
              child: last
                  ? const SizedBox.shrink()
                  : KeyedSubtree(
                      key: ValueKey(current),
                      child: _SectionBar(
                          value: current.progressAt(step),
                          color: _sectionGreen),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre d'une partie, au dessin de la jauge « Objectif du jour » : rail
/// clair, remplissage arrondi avec un reflet clair sur le dessus. Une
/// nouvelle barre part de zéro.
class _SectionBar extends StatelessWidget {
  const _SectionBar({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16.0,
      decoration: BoxDecoration(
        color: _track,
        borderRadius: BorderRadius.circular(20.0),
      ),
      padding: const EdgeInsets.all(2.0),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: value),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => FractionallySizedBox(
          widthFactor: v,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20.0),
            ),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.fromLTRB(6.0, 2.0, 6.0, 0.0),
            child: Container(
              height: 3.0,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4.0),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
