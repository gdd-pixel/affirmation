import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Page « Cultive un esprit plus serein en 30 jours » de l'onboarding
/// ([OnboardingStep.progressChart]) : courbe animée du bien-être sur 30 jours,
/// avec et sans Phil'O (illustration), et résultat du sondage interne.
class OnboardingProgressChart extends StatefulWidget {
  const OnboardingProgressChart({super.key});

  @override
  State<OnboardingProgressChart> createState() =>
      _OnboardingProgressChartState();
}

class _OnboardingProgressChartState extends State<OnboardingProgressChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    // Après le glissement de la page.
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24.0, 0.0, 24.0, 8.0),
      child: Column(
        children: [
          Image.asset(
            'assets/images/Untitled_design_(100).png',
            width: 90.0,
            height: 90.0,
          ),
          const SizedBox(height: 12.0),
          Text(
            'Cultive un esprit plus serein en 30 jours',
            textAlign: TextAlign.center,
            style: GoogleFonts.raleway(
              color: theme.secondary,
              fontSize: 20.0,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 24.0),
          SizedBox(
            height: 210.0,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                size: Size.infinite,
                painter: _ProgressChartPainter(
                  progress: Curves.easeInOut.transform(_controller.value),
                  ink: theme.secondary,
                  accent: theme.action,
                  muted: const Color(0xFFD8CBC8),
                  labelStyle: GoogleFonts.poppins(
                    color: theme.secondary,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                  ),
                  axisStyle: GoogleFonts.poppins(
                    color: theme.secondaryText,
                    fontSize: 12.0,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28.0),
          FadeTransition(
            opacity: CurvedAnimation(
              parent: _controller,
              curve: const Interval(0.6, 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plus de 8 utilisateurs sur 10 disent se sentir mieux en '
                  'lisant leurs affirmations chaque jour.*',
                  style: GoogleFonts.raleway(
                    color: theme.secondary,
                    fontSize: 17.0,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10.0),
                Text(
                  '*D\'après un sondage interne réalisé auprès des '
                  'utilisateurs de Phil\'O',
                  style: GoogleFonts.raleway(
                    color: theme.secondaryText,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Jalons de la courbe « avec Phil'O » : (jour, bien-être de 0 à 1).
const _milestones = [(5, 0.3), (14, 0.55), (30, 0.92)];

class _ProgressChartPainter extends CustomPainter {
  const _ProgressChartPainter({
    required this.progress,
    required this.ink,
    required this.accent,
    required this.muted,
    required this.labelStyle,
    required this.axisStyle,
  });

  /// Part du graphique dévoilée, de gauche à droite (0 à 1).
  final double progress;
  final Color ink;

  /// Courbe « avec Phil'O » : couleur de l'app.
  final Color accent;
  final Color muted;
  final TextStyle labelStyle;
  final TextStyle axisStyle;

  static const _days = 30.0;
  static const _left = 26.0;
  static const _bottom = 28.0;
  static const _top = 30.0;
  static const _right = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final chart =
        Rect.fromLTRB(_left, _top, size.width - _right, size.height - _bottom);
    Offset at(double day, double value) => Offset(
          chart.left + chart.width * day / _days,
          chart.bottom - chart.height * value,
        );

    _paintAxes(canvas, size, chart);

    // Courbe « avec » : départ bas puis montée par les jalons.
    final points = [
      at(0, 0.16),
      for (final (d, v) in _milestones) at(d * 1.0, v)
    ];
    final withPath = _smooth(points);
    // Courbe « sans » : ondule sans progresser.
    final withoutPath = _smooth([
      at(0, 0.16),
      at(6, 0.27),
      at(14, 0.12),
      at(22, 0.24),
      at(30, 0.22),
    ]);

    // Dévoilement de gauche à droite.
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(
        0, 0, chart.left + chart.width * progress + 2, size.height));

    final area = Path.from(withPath)
      ..lineTo(chart.right, chart.bottom)
      ..lineTo(chart.left, chart.bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.25),
            accent.withValues(alpha: 0.0)
          ],
        ).createShader(chart),
    );

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.0;
    canvas.drawPath(withoutPath, stroke..color = muted);
    canvas.drawPath(withPath, stroke..color = accent);
    canvas.restore();

    // Jalons : apparaissent quand la courbe les atteint.
    for (var i = 0; i < _milestones.length; i++) {
      final (day, value) = _milestones[i];
      final point = at(day * 1.0, value);
      final reached = ((progress - day / _days) / 0.08 + 1.0).clamp(0.0, 1.0);
      if (reached <= 0) {
        continue;
      }
      final last = i == _milestones.length - 1;

      // Pointillés jusqu'à l'axe.
      final dash = Paint()
        ..color = muted.withValues(alpha: reached)
        ..strokeWidth = 1.5;
      for (var y = point.dy + 10; y < chart.bottom; y += 8) {
        canvas.drawLine(Offset(point.dx, y),
            Offset(point.dx, (y + 4).clamp(0, chart.bottom)), dash);
      }

      if (last) {
        _paintBadge(canvas, point, reached);
      } else {
        canvas.drawCircle(point, 8.0 * reached, Paint()..color = accent);
        canvas.drawCircle(point, 4.0 * reached, Paint()..color = Colors.white);
      }

      final label = TextPainter(
        text: TextSpan(
          text: '$day jours',
          style: labelStyle.copyWith(
              color: labelStyle.color!.withValues(alpha: reached)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final labelX =
          (point.dx - label.width / 2).clamp(0.0, size.width - label.width);
      label.paint(canvas, Offset(labelX, point.dy - (last ? 42 : 32)));
    }
  }

  void _paintAxes(Canvas canvas, Size size, Rect chart) {
    final axis = Paint()
      ..color = ink
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(chart.bottomLeft, Offset(chart.left, _top - 10), axis);
    canvas.drawLine(
        chart.bottomLeft, Offset(size.width - 4, chart.bottom), axis);
    // Flèches.
    final arrow = Paint()..color = ink;
    canvas.drawPath(
      Path()
        ..moveTo(chart.left, _top - 18)
        ..lineTo(chart.left - 6, _top - 8)
        ..lineTo(chart.left + 6, _top - 8)
        ..close(),
      arrow,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width, chart.bottom)
        ..lineTo(size.width - 10, chart.bottom - 6)
        ..lineTo(size.width - 10, chart.bottom + 6)
        ..close(),
      arrow,
    );

    final x = TextPainter(
      text: TextSpan(text: 'Jours', style: axisStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    x.paint(canvas, Offset(size.width - x.width - 4, chart.bottom + 6));

    final y = TextPainter(
      text: TextSpan(text: 'Bien-être', style: axisStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(chart.left - y.height - 6, chart.top + y.width + 10);
    canvas.rotate(-1.5707963);
    y.paint(canvas, Offset.zero);
    canvas.restore();
  }

  /// Badge doré à l'arrivée, avec une coche.
  void _paintBadge(Canvas canvas, Offset center, double scale) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(Curves.easeOutBack.transform(scale));
    final icon = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.verified_rounded.codePoint),
        style: TextStyle(
          fontFamily: Icons.verified_rounded.fontFamily,
          package: Icons.verified_rounded.fontPackage,
          fontSize: 34.0,
          color: const Color(0xFFF2B84B),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.drawCircle(Offset.zero, 10.0, Paint()..color = Colors.white);
    icon.paint(canvas, Offset(-icon.width / 2, -icon.height / 2));
    canvas.restore();
  }

  /// Courbe lisse passant par [points] (x croissants).
  static Path _smooth(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final mid = (b.dx - a.dx) / 2;
      path.cubicTo(a.dx + mid, a.dy, b.dx - mid, b.dy, b.dx, b.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(_ProgressChartPainter old) => old.progress != progress;
}
