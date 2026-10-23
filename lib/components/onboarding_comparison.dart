import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Page « Avec ou sans Phil'O » de l'onboarding
/// ([OnboardingStep.comparison]) : deux cartes avant / après. Le bouton
/// « Continuer » est celui, commun, de l'onboarding.
const _withoutItems = [
  'Pensées négatives',
  'Doute de soi',
  'Stress du quotidien',
];

const _withItems = [
  'Pensées positives',
  'Confiance en toi',
  'Esprit apaisé',
];

class OnboardingComparison extends StatefulWidget {
  const OnboardingComparison({super.key});

  @override
  State<OnboardingComparison> createState() => _OnboardingComparisonState();
}

class _OnboardingComparisonState extends State<OnboardingComparison>
    with SingleTickerProviderStateMixin {
  /// Entrée des deux cartes, l'une après l'autre.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: curve),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22.0, 8.0, 22.0, 8.0),
      child: Column(
        children: [
          Text(
            'Avec ou sans Phil\'O',
            textAlign: TextAlign.center,
            style: GoogleFonts.raleway(
              color: theme.secondary,
              fontSize: 22.0,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Quelques minutes par jour suffisent pour sentir la différence',
            textAlign: TextAlign.center,
            style: GoogleFonts.raleway(
              color: theme.secondaryText,
              fontSize: 14.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20.0),
          // Cartes avant / après, décalées comme deux marches, centrées
          // dans l'espace libre avec une hauteur limitée.
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              final cardWidth = constraints.maxWidth * 0.52;
              final height = constraints.maxHeight.clamp(0.0, 380.0);
              final lift = height * 0.1;
              return Center(
                child: SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: lift,
                        bottom: 0,
                        width: cardWidth,
                        child: _AnimatedCard(
                          animation: _interval(0.0, 0.6, Curves.easeOut),
                          child: const _ComparisonCard(positive: false),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: lift,
                        width: cardWidth,
                        child: _AnimatedCard(
                          animation: _interval(0.35, 1.0, Curves.easeOutBack),
                          child: const _ComparisonCard(positive: true),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Glisse depuis le bas en apparaissant.
class _AnimatedCard extends StatelessWidget {
  const _AnimatedCard({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Opacity(
          opacity: animation.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0.0, (1.0 - animation.value) * 40.0),
            child: child,
          ),
        ),
        child: child,
      );
}

/// Carte « Sans Phil'O » (grise, mascotte sous la pluie) ou « Avec Phil'O »
/// (chaleureuse, mascotte en super-héros).
class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.positive});

  final bool positive;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final items = positive ? _withItems : _withoutItems;
    final ink = positive ? theme.secondary : const Color(0xFF6F6461);

    return Container(
      padding: const EdgeInsets.fromLTRB(14.0, 16.0, 12.0, 0.0),
      decoration: BoxDecoration(
        color: positive ? Colors.white : const Color(0xFFEDE4E2),
        borderRadius: BorderRadius.circular(24.0),
        border: positive
            ? Border.all(color: theme.secondary.withValues(alpha: 0.15))
            : null,
        boxShadow: positive
            ? const [
                BoxShadow(
                  color: Color(0x1F473026),
                  blurRadius: 16.0,
                  offset: Offset(0.0, 6.0),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            positive ? 'Avec\nPhil\'O' : 'Sans\nPhil\'O',
            style: GoogleFonts.poppins(
              color: ink,
              fontSize: 22.0,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 12.0),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    positive ? Icons.check_rounded : Icons.close_rounded,
                    size: 18.0,
                    color: positive ? theme.success : const Color(0xFF9C8F8B),
                  ),
                  const SizedBox(width: 6.0),
                  Expanded(
                    child: Text(
                      item,
                      style: GoogleFonts.poppins(
                        color: ink,
                        fontSize: 13.0,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Image.asset(
                positive
                    ? 'assets/images/Untitled_design_-_2026-05-19T100230.162.png'
                    : 'assets/images/Untitled_design_(95).png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
