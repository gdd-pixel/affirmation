import 'dart:math' as math;

import '/components/daily_goals_home.dart' show kHomeGrass, kHomeLandscape;
import '/components/phil_speech.dart';
import '/components/sad_phil.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ciel de l'écran des soucis (même bleu que le haut du paysage) et vert de
/// la dernière colline : fonds du haut et du bas de l'onboarding sur cet
/// écran.
const kWorriesSky = Color(0xFFC5EFFB);
const kWorriesGrass = kHomeGrass;

/// Soucis proposés ([OnboardingStep.worries]).
const kOnboardingWorries = [
  'Stress',
  'Anxiété',
  'Crise d\'angoisse',
  'Manque de confiance en toi',
  'Peur du futur',
  'Insomnie',
  'Pensées qui tournent en boucle',
  'Fatigue mentale',
  'Tristesse',
  'Solitude',
];

/// Hauteur de la crête des collines au-dessus du bas de l'écran.
const kOnboardingHillsCrest = 60.0;

/// Décor des écrans « soucis » et paywall : le ciel, et les collines de
/// l'accueil en bas, un peu plus larges que l'écran, qui se fondent dans le
/// vert du bas (sous le bouton).
class OnboardingHills extends StatelessWidget {
  const OnboardingHills({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final landWidth = width * 1.2;
        final crest = constraints.maxHeight - kOnboardingHillsCrest;
        return Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: kWorriesSky)),
            Positioned(
              top: crest - landWidth * 0.54,
              left: (width - landWidth) / 2,
              width: landWidth,
              height: landWidth,
              child: Image.asset(kHomeLandscape, fit: BoxFit.fill),
            ),
            const Positioned(
              left: 0.0,
              right: 0.0,
              bottom: 0.0,
              height: 36.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00D8D773), kWorriesGrass],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// « Qu'est-ce que tu traverses en ce moment ? » : Phil' abattu sur sa
/// colline, ses soucis flottent au-dessus de lui et l'utilisateur touche
/// ceux qu'il vit aussi. Le gribouillis de Phil' grossit avec eux.
///
/// Après « Continuer » ([responded]), les soucis s'effacent et Phil' répond
/// dans une bulle : « Beaucoup de personnes qui rejoignent l'application
/// sont comme toi ! » ; [onResponseDone] quand il a fini de parler.
class OnboardingWorries extends StatelessWidget {
  const OnboardingWorries({
    super.key,
    required this.selected,
    required this.onToggle,
    required this.responded,
    required this.onResponseDone,
  });

  final List<String> selected;
  final ValueChanged<String> onToggle;
  final bool responded;
  final VoidCallback onResponseDone;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        // Collines en bas, un peu plus larges que l'écran ; Phil' est posé
        // sur la crête de la première.
        final crest = height - kOnboardingHillsCrest;
        const philWidth = 170.0;
        const philHeight = philWidth * 331.0 / 479.0;
        final philTop = crest - philHeight + 8.0;

        return Stack(
          children: [
            const Positioned.fill(child: OnboardingHills()),
            Positioned(
              top: philTop,
              left: (width - philWidth) / 2 - 10.0,
              child: SadPhil(
                width: philWidth,
                // Rassuré, son gribouillis se dégonfle.
                thoughtScale:
                    responded ? 0.8 : 1.0 + 0.12 * math.min(selected.length, 5),
              ),
            ),
            Positioned(
              top: 0.0,
              left: 24.0,
              right: 24.0,
              bottom: height - philTop + 12.0,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(animation),
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                ),
                child: responded
                    // Phil' répond, la bulle pointe vers lui.
                    ? Align(
                        key: const ValueKey('answer'),
                        alignment: Alignment.bottomCenter,
                        child: PhilBubble(
                          tail: AxisDirection.down,
                          child: PhilSpeechText(
                            '*Beaucoup* de personnes qui rejoignent '
                            'l\'application sont comme toi !',
                            delay: const Duration(milliseconds: 450),
                            style: philSpeechStyle(context, fontSize: 20.0),
                            onDone: onResponseDone,
                          ),
                        ),
                      )
                    : KeyedSubtree(
                        key: const ValueKey('question'),
                        child: Column(
                          children: [
                            Text(
                              'Qu\'est-ce que tu traverses en ce moment ?',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: theme.secondary,
                                fontSize: 21.0,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ).animate().fadeIn(duration: 400.ms),
                            const SizedBox(height: 4.0),
                            Text(
                              'Touche tout ce qui te parle',
                              style: GoogleFonts.poppins(
                                color: theme.secondary.withValues(alpha: 0.6),
                                fontSize: 14.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 14.0),
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: width - 48.0,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10.0,
                                      runSpacing: 12.0,
                                      children: [
                                        for (final (i, worry)
                                            in kOnboardingWorries.indexed)
                                          _WorryChip(
                                            label: worry,
                                            selected: selected.contains(worry),
                                            onTap: () => onToggle(worry),
                                          )
                                              // Ils apparaissent un à un, puis flottent.
                                              .animate(
                                                  delay: (150 + i * 110).ms)
                                              .fadeIn(duration: 450.ms)
                                              .blurXY(
                                                  begin: 6.0,
                                                  end: 0.0,
                                                  duration: 450.ms)
                                              .moveY(
                                                  begin: 14.0,
                                                  end: 0.0,
                                                  duration: 500.ms,
                                                  curve: Curves.easeOutCubic)
                                              .then()
                                              .animate(
                                                  onPlay: (c) =>
                                                      c.repeat(reverse: true))
                                              .moveY(
                                                  begin: -2.5,
                                                  end: 2.5,
                                                  duration: (1500 + i * 130).ms,
                                                  curve: Curves.easeInOut),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WorryChip extends StatelessWidget {
  const _WorryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.06 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          decoration: BoxDecoration(
            color:
                selected ? theme.action : Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18.0),
            border: Border.all(
              color: selected ? theme.action : Colors.white,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded,
                    color: Colors.white, size: 18.0),
                const SizedBox(width: 6.0),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: selected ? Colors.white : theme.secondary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
