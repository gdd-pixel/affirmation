import 'dart:math' as math;

import '/custom_code/phil_haptics.dart';
import '/backend/daily_missions.dart';
import '/components/feedback_prompt.dart';
import '/components/capy/mission_faite.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// Demande d'affichage de l'onglet Accueil (bouton « Voir mon évolution »),
/// écoutée par la page principale.
final philHomeRequests = ValueNotifier<int>(0);

/// Couleurs du bandeau de chaque mission (fond, texte).
(Color, Color) missionColors(DailyMission mission) => switch (mission) {
      DailyMission.likes ||
      DailyMission.readAffirmations ||
      DailyMission.favorites =>
        (const Color(0xFFFCD9DC), const Color(0xFFFF3D69)),
      DailyMission.widget || DailyMission.theme => (
          const Color(0xFFFAF7C4),
          const Color(0xFFC79A00)
        ),
      DailyMission.manifestations ||
      DailyMission.practice ||
      DailyMission.selfAffirmation =>
        (const Color(0xFFDCE9F8), const Color(0xFF1F4E8C)),
      DailyMission.breathing || DailyMission.lesson => (
          const Color(0xFFEAE3FA),
          const Color(0xFF6B2BA8)
        ),
      DailyMission.gratitude || DailyMission.categories => (
          const Color(0xFFDDF2DF),
          const Color(0xFF2E7D4F)
        ),
    };

/// Mascottes contentes de la pop-up « mission accomplie », tirées au hasard.
const _celebrationMascots = [
  'assets/images/Untitled_design_(63).png',
  'assets/images/Untitled_design_(58).png',
  'assets/images/Untitled_design_-_2026-05-19T100230.162.png',
  'assets/images/Untitled_design_(98).png',
  'assets/images/Untitled_design_(73).png',
  'assets/images/Untitled_design_(82).png',
];

/// Ajoute une action à [mission] et ouvre la pop-up, après [delay], si la
/// mission vient d'être accomplie.
Future<void> recordMission(
  BuildContext context,
  DailyMission mission, {
  Duration delay = Duration.zero,
}) async {
  final completed = await DailyMissions.instance.add(mission);
  if (!completed) {
    return;
  }
  await Future.delayed(delay);
  if (context.mounted) {
    // Écran « Mission accomplie » du capybara, puis la série et le cadeau
    // de la journée complète (l'ancienne pop-up reste plus bas, sans usage).
    await annonceMissions(context);
  }
}

/// Pop-up du bas « + 5 pt » avec confettis et une mascotte au hasard.
Future<void> showMissionCompleteSheet(
    BuildContext context, DailyMission mission) async {
  PhilHaptics.celebrate();
  final seeEvolution = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _MissionCompleteSheet(mission: mission),
  );
  // Première mission : la note du store, seule (jamais avec la pop-up).
  final reviewAsked = await FeedbackPrompt.maybeRequestStoreReview();
  if (seeEvolution == true) {
    philHomeRequests.value++;
  } else if (!reviewAsked && context.mounted) {
    // Bon moment pour « Est-ce que tu aimes Phil'O ? » (s'il est venu).
    await FeedbackPrompt.maybeAsk(context);
  }
}

class _MissionCompleteSheet extends StatelessWidget {
  const _MissionCompleteSheet({required this.mission});

  final DailyMission mission;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final mascot =
        _celebrationMascots[math.Random().nextInt(_celebrationMascots.length)];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(child: IgnorePointer(child: _Confetti())),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 10.0, 24.0, 16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                // Toute la largeur de la pop-up : chaque élément est centré.
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: double.infinity),
                  Container(
                    width: 46.0,
                    height: 5.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D9DE),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  const SizedBox(height: 22.0),
                  Text(
                    '+ ${mission.points} pt',
                    style: GoogleFonts.poppins(
                      color: theme.action,
                      fontSize: 40.0,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ).animate().scaleXY(
                        begin: 0.4,
                        end: 1.0,
                        duration: 500.ms,
                        curve: Curves.easeOutBack,
                      ),
                  const SizedBox(height: 14.0),
                  MissionBanner(mission: mission, compact: true),
                  const SizedBox(height: 12.0),
                  Image.asset(mascot, width: 190.0, height: 190.0)
                      .animate()
                      .fadeIn(delay: 150.ms)
                      .scaleXY(
                        begin: 0.7,
                        end: 1.0,
                        delay: 150.ms,
                        duration: 600.ms,
                        curve: Curves.easeOutBack,
                      ),
                  const SizedBox(height: 8.0),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop(true);
                    },
                    child: Text(
                      'Voir mon évolution',
                      style: GoogleFonts.poppins(
                        color: theme.action,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau de la première mission du jour parmi [missions] qui reste à
/// faire (ex. sur le fil : « Like 5 affirmations » ou « Lire 10
/// affirmations »). Rien si aucune n'est au programme ou toutes sont faites.
class TodayMissionBanner extends StatelessWidget {
  const TodayMissionBanner({
    super.key,
    required this.missions,
    this.padding = EdgeInsets.zero,
  });

  final List<DailyMission> missions;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DailyMissions.instance,
      builder: (context, _) {
        final daily = DailyMissions.instance;
        final mission = missions
            .where((m) => daily.isToday(m) && !daily.isDone(m))
            .firstOrNull;
        if (mission == null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: padding,
          child: MissionBanner(mission: mission, compact: true),
        );
      },
    );
  }
}

/// Bandeau de mission (« Like 5 affirmations 2/5 ») affiché sur l'écran
/// concerné ; se met à jour tout seul. Caché si la mission n'est pas au
/// programme du jour.
class MissionBanner extends StatelessWidget {
  const MissionBanner({
    super.key,
    required this.mission,
    this.compact = false,
    this.hideWhenDone = false,
    this.onTap,
  });

  final DailyMission mission;

  /// Version réduite (pop-up).
  final bool compact;

  /// Disparaît une fois la mission accomplie.
  final bool hideWhenDone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (background, accent) = missionColors(mission);
    return ListenableBuilder(
      listenable: DailyMissions.instance,
      builder: (context, _) {
        final missions = DailyMissions.instance;
        final progress = missions.progress(mission);
        if (!missions.isToday(mission) ||
            (hideWhenDone && missions.isDone(mission))) {
          return const SizedBox.shrink();
        }
        return GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14.0 : 16.0,
              vertical: compact ? 6.0 : 8.0,
            ),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(100.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(mission.icon,
                    width: compact ? 28.0 : 32.0,
                    height: compact ? 28.0 : 32.0),
                const SizedBox(width: 8.0),
                Flexible(
                  child: Text(
                    mission.shortTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF2B292A),
                      fontSize: compact ? 13.0 : 14.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10.0),
                Text(
                  '$progress/${mission.target}',
                  style: GoogleFonts.poppins(
                    color: accent,
                    fontSize: compact ? 15.0 : 17.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (missions.isDone(mission)) ...[
                  const SizedBox(width: 4.0),
                  Icon(Icons.check_rounded, color: accent, size: 18.0),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Confettis qui tombent une fois à l'ouverture de la pop-up.
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..forward();

  late final List<_Piece> _pieces = () {
    final random = math.Random();
    const colors = [
      Color(0xFFFF3D69),
      Color(0xFFD81B60),
      Color(0xFFFFC107),
      Color(0xFF2E9E5B),
      Color(0xFF1E9BD7),
      Color(0xFF7B1FA2),
    ];
    return List.generate(46, (_) {
      return _Piece(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.35,
        speed: 0.7 + random.nextDouble() * 0.6,
        drift: (random.nextDouble() - 0.5) * 0.25,
        spin: (random.nextDouble() - 0.5) * 14.0,
        size: 6.0 + random.nextDouble() * 7.0,
        triangle: random.nextBool(),
        color: colors[random.nextInt(colors.length)],
      );
    });
  }();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _ConfettiPainter(_pieces, _controller),
      );
}

class _Piece {
  const _Piece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.spin,
    required this.size,
    required this.triangle,
    required this.color,
  });

  final double x;
  final double delay;
  final double speed;
  final double drift;
  final double spin;
  final double size;
  final bool triangle;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.animation) : super(repaint: animation);

  final List<_Piece> pieces;
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    for (final piece in pieces) {
      final local = ((t - piece.delay) / (1 - piece.delay)).clamp(0.0, 1.0);
      if (local <= 0.0) {
        continue;
      }
      final y = -20.0 + local * piece.speed * (size.height + 40.0);
      final x = (piece.x + piece.drift * local) * size.width;
      final opacity = local > 0.8 ? (1 - local) / 0.2 : 1.0;
      final paint = Paint()
        ..color = piece.color.withValues(alpha: opacity.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(piece.spin * local);
      final s = piece.size;
      if (piece.triangle) {
        canvas.drawPath(
          Path()
            ..moveTo(0, -s / 2)
            ..lineTo(s / 2, s / 2)
            ..lineTo(-s / 2, s / 2)
            ..close(),
          paint,
        );
      } else {
        canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.6),
            paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => false;
}
