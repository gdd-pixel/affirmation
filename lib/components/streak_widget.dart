import '/components/phil_style.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'streak_model.dart';
export 'streak_model.dart';

/// Create a component : Create a minimalist mobile onboarding screen for a
/// positive affirmations app.
///
/// Style: soft, calm, premium, neutral feminine. Beige/taupe background, warm
/// brown text, lots of white space, rounded corners, subtle shadows.
///
/// Layout (vertical, centered):
///
/// Top:
/// – Thin line-art plant illustration (dark brown)
/// – Small minimal star detail
/// – Number “1” above illustration in elegant serif font
///
/// Title (centered, large serif):
/// “Develop a sustainable daily affirmation routine”
/// Generous line height and side margins.
///
/// Progress card:
/// – Light beige rounded card with soft shadow
/// – Row: Mon Tue Wed Thu Fri Sat Sun
/// – Circles below each day
/// – Monday circle filled dusty pink with white check
/// – Caption: “Build a streak, one day at a time”
///
/// Bottom:
/// – Full-width pill button
/// – Dark brown background
/// – White text: “Continue”
/// – Subtle press scale effect
///
/// Mobile-first, clean hierarchy, soft spacing (8pt system).
class StreakWidget extends StatefulWidget {
  const StreakWidget({super.key});

  @override
  State<StreakWidget> createState() => _StreakWidgetState();
}

class _StreakWidgetState extends State<StreakWidget> {
  late StreakModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => StreakModel());
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(32.0, 24.0, 32.0, 24.0),
        child: Container(
          decoration: BoxDecoration(
            color: theme.primary,
            borderRadius: BorderRadius.circular(24.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '1',
                      style: philTitleStyle(context, fontSize: 40.0)
                          .copyWith(color: theme.action),
                    ),
                    Image.network(
                      'https://images.unsplash.com/photo-1726921300194-3affb75bf423?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w0NTYyMDF8MHwxfHJhbmRvbXx8fHx8fHx8fDE3NzE4NjIzNzN8&ixlib=rb-4.1.0&q=80&w=1080',
                      width: 80.0,
                      height: 80.0,
                      fit: BoxFit.contain,
                    ),
                    Icon(
                      Icons.star_border_rounded,
                      color: theme.action,
                      size: 16.0,
                    ),
                  ].divide(const SizedBox(height: 16.0)),
                ),
                Text(
                  'Develop a sustainable daily affirmation routine'
                      .toUpperCase(),
                  textAlign: TextAlign.center,
                  style: philTitleStyle(context, fontSize: 22.0),
                ),
                PhilCard(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i < days.length; i++)
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  days[i],
                                  style: GoogleFonts.poppins(
                                    color: kPhilSubtitle,
                                    fontSize: 11.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8.0),
                                Container(
                                  width: 26.0,
                                  height: 26.0,
                                  decoration: BoxDecoration(
                                    color: i == 0
                                        ? theme.action
                                        : kPhilSoftPink.withValues(alpha: 0.55),
                                    shape: BoxShape.circle,
                                  ),
                                  child: i == 0
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 16.0,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                        ],
                      ),
                      Text(
                        'Build a streak, one day at a time',
                        textAlign: TextAlign.center,
                        style: philSubtitleStyle(fontSize: 13.0),
                      ),
                    ].divide(const SizedBox(height: 16.0)),
                  ),
                ),
                PhilButton(
                  label: 'Continue',
                  height: 56.0,
                  onTap: () {
                    print('Button pressed ...');
                  },
                ),
              ].divide(const SizedBox(height: 32.0)),
            ),
          ),
        ),
      ),
    );
  }
}
