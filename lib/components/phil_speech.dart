import 'dart:async';

import '/custom_code/phil_haptics.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Phil' parle à l'utilisateur : bulles de dialogue de l'onboarding (charte
/// 2026). Le texte s'écrit lettre par lettre avec une petite vibration, comme
/// si la mascotte parlait.
///
/// Dans les textes, les mots entre astérisques sont mis en valeur dans la
/// couleur d'action : `'Je m\'appelle *Phil\'*'`.

/// Mascotte qui prend des notes : en-tête des questions.
const kPhilNotesMascot = 'assets/images/Untitled_design_(64).png';

/// Mascotte en méditation, souriante : écrans où Phil' parle seul.
const kPhilMainMascot = 'assets/images/Untitled_design_(58).png';

/// Phil' qui médite, animé (début de l'onboarding).
const kPhilMeditationAnimation = 'assets/images/mascotte_meditation.webp';

/// Durée d'écriture d'une lettre.
const _letterDuration = Duration(milliseconds: 32);

/// Texte qui s'écrit au fur et à mesure, avec une vibration légère toutes les
/// deux lettres (jamais sur les espaces). [onDone] est appelé une fois tout
/// le texte affiché.
class PhilSpeechText extends StatefulWidget {
  const PhilSpeechText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.center,
    this.delay = Duration.zero,
    this.onDone,
    this.highlightColor,
    this.maxLines,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  /// Couleur des mots entre astérisques (rose de la charte par défaut).
  final Color? highlightColor;

  /// Nombre de lignes maximum (au-delà : « … »).
  final int? maxLines;

  /// Attente avant la première lettre.
  final Duration delay;
  final VoidCallback? onDone;

  @override
  State<PhilSpeechText> createState() => _PhilSpeechTextState();
}

class _Part {
  const _Part(this.text, this.highlighted);

  final String text;
  final bool highlighted;
}

List<_Part> _parse(String text) {
  final parts = <_Part>[];
  final pieces = text.split('*');
  for (var i = 0; i < pieces.length; i++) {
    if (pieces[i].isNotEmpty) {
      parts.add(_Part(pieces[i], i.isOdd));
    }
  }
  return parts;
}

class _PhilSpeechTextState extends State<PhilSpeechText> {
  late List<_Part> _parts;
  late int _length;
  int _shown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(PhilSpeechText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    _parts = _parse(widget.text);
    _length = _parts.fold(0, (sum, part) => sum + part.text.length);
    _shown = 0;
    _timer = Timer(widget.delay, () {
      _timer = Timer.periodic(_letterDuration, (_) => _tick());
    });
  }

  String get _plain => _parts.map((part) => part.text).join();

  void _tick() {
    if (!mounted) {
      return;
    }
    if (_shown >= _length) {
      _timer?.cancel();
      widget.onDone?.call();
      return;
    }
    final letter = _plain[_shown];
    setState(() => _shown++);
    // Une vibration un peu longue toutes les 3 lettres, comme des syllabes.
    if (_shown % 3 == 0 && letter.trim().isNotEmpty) {
      PhilHaptics.talk();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    final action = widget.highlightColor ?? FlutterFlowTheme.of(context).action;
    // Le texte entier est mis en page dès le début (lettres à venir
    // transparentes) : la bulle a tout de suite sa taille finale.
    var remaining = _shown;
    final spans = <TextSpan>[];
    for (final part in _parts) {
      final visible = remaining.clamp(0, part.text.length);
      remaining -= visible;
      final color = part.highlighted ? action : style.color;
      spans
        ..add(TextSpan(
          text: part.text.substring(0, visible),
          style: TextStyle(color: color),
        ))
        ..add(TextSpan(
          text: part.text.substring(visible),
          style: const TextStyle(color: Colors.transparent),
        ));
    }
    return Text.rich(
      TextSpan(children: spans),
      style: style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// Style du texte des bulles.
TextStyle philSpeechStyle(BuildContext context, {double fontSize = 17.0}) =>
    GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.35,
    );

/// Bulle blanche aux coins arrondis, avec une ombre rose sous le bord bas.
class PhilBubble extends StatelessWidget {
  const PhilBubble({
    super.key,
    required this.child,
    this.tail,
    this.shadow = true,
  });

  final Widget child;

  /// Ombre rose sous le bord bas.
  final bool shadow;

  /// Pointe de la bulle : vers la mascotte à gauche ou en bas.
  final AxisDirection? tail;

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: shadow
            ? const [
                BoxShadow(color: Color(0xFFE9A2A6), offset: Offset(4.0, 5.0)),
              ]
            : null,
      ),
      child: child,
    );
    return switch (tail) {
      AxisDirection.left => Stack(
          clipBehavior: Clip.none,
          children: [
            bubble,
            const Positioned(
              left: -9.0,
              top: 24.0,
              child: _Tail(direction: AxisDirection.left),
            ),
          ],
        ),
      AxisDirection.down => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            bubble,
            const _Tail(direction: AxisDirection.down),
          ],
        ),
      _ => bubble,
    };
  }
}

class _Tail extends StatelessWidget {
  const _Tail({required this.direction});

  final AxisDirection direction;

  @override
  Widget build(BuildContext context) {
    final down = direction == AxisDirection.down;
    return CustomPaint(
      size: down ? const Size(22.0, 16.0) : const Size(10.0, 18.0),
      painter: _TailPainter(down: down),
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter({required this.down});

  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    final path = down
        ? (Path()
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height)
          ..close())
        : (Path()
          ..moveTo(size.width, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height / 2)
          ..close());
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => oldDelegate.down != down;
}

/// En-tête des questions : petite mascotte qui prend des notes, et la
/// question dans une bulle à sa droite.
class PhilQuestionHeader extends StatelessWidget {
  const PhilQuestionHeader({
    super.key,
    required this.text,
    this.mascot = kPhilNotesMascot,
    this.padding = const EdgeInsets.fromLTRB(16.0, 4.0, 22.0, 0.0),
  });

  final String text;
  final String mascot;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(mascot, width: 72.0, height: 72.0),
          const SizedBox(width: 12.0),
          Expanded(
            child: PhilBubble(
              tail: AxisDirection.left,
              child: PhilSpeechText(
                text,
                style: philSpeechStyle(context, fontSize: 16.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Écran où Phil' parle seul : la bulle au-dessus de la grande mascotte.
class PhilSpeechScene extends StatelessWidget {
  const PhilSpeechScene({
    super.key,
    required this.text,
    this.mascot = kPhilMainMascot,
    this.mascotSize = 190.0,
    this.onDone,
    this.child,
  });

  final String text;
  final String mascot;
  final double mascotSize;
  final VoidCallback? onDone;

  /// Contenu affiché sous la mascotte.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PhilBubble(
            tail: AxisDirection.down,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              child: PhilSpeechText(
                text,
                key: ValueKey(text),
                style: philSpeechStyle(context, fontSize: 20.0),
                delay: const Duration(milliseconds: 300),
                onDone: onDone,
              ),
            ),
          ),
          const SizedBox(height: 18.0),
          Image.asset(
            mascot,
            width: mascotSize,
            height: mascotSize,
            // Animation (webp) : pas de clignotement d'une phrase à l'autre.
            gaplessPlayback: true,
          ),
          if (child != null) child!,
        ],
      ),
    );
  }
}
