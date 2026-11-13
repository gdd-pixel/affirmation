import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Phil' abattu (image fixe) et son gribouillis de pensées, animés à part.
const _sadPhil = 'assets/images/mascotte_triste_fixe.png';
const _sadThought = 'assets/images/mascotte_triste_pensee.png';

/// Phil' abattu, à partir d'images fixes : il soupire (se tasse et se
/// relève lentement) pendant que son gribouillis de pensées tourne.
class SadPhil extends StatelessWidget {
  const SadPhil({super.key, required this.width, this.thoughtScale = 1.0});

  final double width;

  /// Taille du gribouillis (1 = normale) : il grossit quand les soucis
  /// s'accumulent.
  final double thoughtScale;

  @override
  Widget build(BuildContext context) {
    // Position du gribouillis dans l'image d'origine (479 × 331).
    final scale = width / 479.0;
    return SizedBox(
      width: width,
      height: 331.0 * scale,
      child: Stack(
        // Le gribouillis peut grossir hors du cadre.
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset(_sadPhil, fit: BoxFit.fill)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleY(
                    begin: 1.0,
                    end: 0.965,
                    duration: 1800.ms,
                    curve: Curves.easeInOut,
                    alignment: Alignment.bottomCenter)
                .scaleX(
                    begin: 1.0,
                    end: 1.012,
                    duration: 1800.ms,
                    curve: Curves.easeInOut,
                    alignment: Alignment.bottomCenter),
          ),
          Positioned(
            left: 359.0 * scale,
            top: -1.0 * scale,
            width: 122.0 * scale,
            height: 128.0 * scale,
            child: AnimatedScale(
              scale: thoughtScale,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutBack,
              alignment: Alignment.bottomLeft,
              child: Image.asset(_sadThought, fit: BoxFit.fill)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .rotate(
                      begin: -0.025,
                      end: 0.025,
                      duration: 900.ms,
                      curve: Curves.easeInOut,
                      alignment: Alignment.bottomCenter)
                  .scaleXY(
                      begin: 0.95,
                      end: 1.05,
                      duration: 1300.ms,
                      curve: Curves.easeInOut,
                      alignment: Alignment.bottomCenter),
            ),
          ),
        ],
      ),
    );
  }
}
