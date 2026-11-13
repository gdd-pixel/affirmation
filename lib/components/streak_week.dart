import '/backend/streak.dart';
import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Les 7 jours de la semaine en cours (lundi à dimanche) : coche pour chaque
/// jour où l'utilisateur est venu, aujourd'hui entouré, jours à venir vides.
class StreakWeek extends StatefulWidget {
  const StreakWeek({super.key});

  @override
  State<StreakWeek> createState() => _StreakWeekState();
}

class _StreakWeekState extends State<StreakWeek> {
  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  Set<String> _days = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final days = await visitedDaysThisWeek();
    if (mounted) {
      setState(() => _days = days);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: now.weekday - 1));

    return LayoutBuilder(builder: (context, constraints) {
      // 7 pastilles qui tiennent dans la largeur disponible.
      final size = ((constraints.maxWidth - 6 * 4.0) / 7).clamp(18.0, 32.0);
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 7; i++)
            Builder(builder: (context) {
              final day = monday.add(Duration(days: i));
              final visited = _days.contains(streakDayKey(day));
              final isToday = day == today;
              final future = day.isAfter(today);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _letters[i],
                    style: GoogleFonts.poppins(
                      color: isToday ? theme.secondary : kPhilSubtitle,
                      fontSize: 11.0,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: visited
                          ? theme.action
                          : future
                              ? Colors.transparent
                              : kPhilSoftPink.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                      border: isToday
                          ? Border.all(color: theme.action, width: 2.0)
                          : future
                              ? Border.all(color: kPhilSoftPink, width: 1.5)
                              : null,
                    ),
                    child: visited
                        ? Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: size * 0.6,
                          )
                        : null,
                  ),
                ],
              );
            }),
        ],
      );
    });
  }
}
