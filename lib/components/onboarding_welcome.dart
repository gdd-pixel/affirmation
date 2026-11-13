import 'dart:async';

import '/components/phil_speech.dart';
import 'package:flutter/material.dart';

/// Premier écran de l'onboarding : Phil' se présente en trois phrases, qui
/// s'enchaînent toutes seules (un toucher passe à la suivante une fois la
/// phrase écrite). [onFinished] est appelé à la dernière, pour afficher
/// « Continuer ».
class OnboardingWelcome extends StatefulWidget {
  const OnboardingWelcome({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<OnboardingWelcome> createState() => _OnboardingWelcomeState();
}

const _lines = [
  'Je m\'appelle *Phil\'*,\nle boss des affirmations',
  'Prendre soin de *moi* au quotidien, c\'est prendre soin de '
      '*ton bien-être mental*',
  'J\'aimerais apprendre à te connaître… Laisse-moi te poser quelques '
      'questions',
];

/// Pause après une phrase avant la suivante.
const _pause = Duration(milliseconds: 1400);

class _OnboardingWelcomeState extends State<OnboardingWelcome> {
  int _line = 0;
  bool _written = false;
  Timer? _next;

  void _onWritten() {
    _written = true;
    if (_line == _lines.length - 1) {
      widget.onFinished?.call();
      return;
    }
    _next = Timer(_pause, _advance);
  }

  void _advance() {
    _next?.cancel();
    if (!mounted || !_written || _line >= _lines.length - 1) {
      return;
    }
    setState(() {
      _line++;
      _written = false;
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _advance,
      // Une seule scène : la bulle change de texte, Phil' (animé) reste et
      // continue sa méditation sans recommencer à chaque phrase.
      child: PhilSpeechScene(
        text: _lines[_line],
        mascot: kPhilMeditationAnimation,
        mascotSize: 240.0,
        onDone: _onWritten,
      ),
    );
  }
}
