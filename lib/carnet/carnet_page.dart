import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_elements.dart';
import 'carnet_model.dart';
import 'carnet_seal.dart';
import 'carnet_theme.dart';

/// Mise en page d'une page du carnet, en unités de page (340 × 640).
/// Mesures prises sur les captures 03, 05 et 06 (page posée à x = 22,
/// y = 84 de l'écran de 390 × 844).
abstract final class CarnetMetrics {
  static const left = 26.0;
  static const textRight = 290.0; // largeur utile du texte
  static const dateBaseline = 35.0;
  static const titleBaseline = 72.5;
  static const titleSize = 33.0;
  static const textSize = 26.0;
  static const minTextSize = 20.0;
  static const lineHeight = 33.0;
  static const textFirstBaseline = 123.0;
  static const feelingBaseline = 441.4;
  static const stepBaseline = 519.4;
  static const answerGap = 30.0;
  static const numberBaseline = 620.5;

  /// Bas de la zone du texte principal.
  static double textBottom(CarnetKind kind) =>
      kind == CarnetKind.manifestation ? feelingBaseline - 22.0 : 590.0;

  /// Haut de la zone du texte principal (page libre : sans titre).
  static double textTop(CarnetKind kind) => kind == CarnetKind.libre
      ? dateBaseline + 12.0
      : textFirstBaseline - _handAscent(textSize);

  static double _handAscent(double size) =>
      CarnetFont.hand.ascent /
      (CarnetFont.hand.ascent + CarnetFont.hand.descent) *
      lineHeight *
      size /
      textSize;
}

/// Taille du texte manuscrit pour qu'il tienne dans sa zone : de 26 à 20.
/// Au-delà, il continue sur une page suivante.
double fitHandSize(String text, double width, double height) {
  for (var size = CarnetMetrics.textSize;
      size >= CarnetMetrics.minTextSize;
      size -= 1.0) {
    final tp = TextPainter(
      text: TextSpan(
          text: text.isEmpty ? ' ' : text,
          style: CarnetFonts.hand(size, Colors.black,
              height: CarnetMetrics.lineHeight *
                  size /
                  CarnetMetrics.textSize /
                  size)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    if (tp.height <= height) return size;
  }
  return CarnetMetrics.minTextSize;
}

/// Coupe un texte trop long en morceaux qui tiennent chacun dans [height]
/// (page suivante en lecture).
List<String> splitHandText(
    String text, double width, double firstHeight, double nextHeight) {
  final style = CarnetFonts.hand(CarnetMetrics.minTextSize, Colors.black,
      height: CarnetMetrics.lineHeight *
          CarnetMetrics.minTextSize /
          CarnetMetrics.textSize /
          CarnetMetrics.minTextSize);
  final parts = <String>[];
  var rest = text;
  var height = firstHeight;
  while (rest.isNotEmpty) {
    final tp = TextPainter(
      text: TextSpan(text: rest, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    if (tp.height <= height) {
      parts.add(rest);
      break;
    }
    final pos = tp.getPositionForOffset(Offset(width, height - 2)).offset;
    var cut = math.max(1, pos);
    final space = rest.lastIndexOf(RegExp(r'\s'), cut);
    if (space > cut ~/ 2) cut = space;
    parts.add(rest.substring(0, cut).trimRight());
    rest = rest.substring(cut).trimLeft();
    height = nextHeight;
  }
  return parts.isEmpty ? [''] : parts;
}

/// Pas de mot seul sur la dernière ligne (comme les captures : « de plantes. »,
/// « samedi matin. ») : on lie les deux derniers mots par une espace insécable.
String noOrphan(String text, TextStyle style, double width) {
  final last = text.lastIndexOf(' ');
  if (last <= 0 || text.contains('\n', last)) return text;
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  final lines = tp.computeLineMetrics().length;
  if (lines < 2) return text;
  final lastLine = tp.getLineBoundary(TextPosition(offset: text.length - 1));
  if (text.substring(lastLine.start).trim().contains(' ')) return text;
  final joined = '${text.substring(0, last)}\u00A0${text.substring(last + 1)}';
  final check = TextPainter(
    text: TextSpan(text: joined, style: style),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  return check.computeLineMetrics().length == lines ? joined : text;
}

/// Papier de la page : uni, points ou lignes.
class PaperPainter extends CustomPainter {
  const PaperPainter(this.paper, this.color, this.dots);

  final CarnetPaper paper;
  final Color color;
  final Color dots;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final p = Paint()..color = dots;
    switch (paper.id) {
      case 'points':
        final step = paper.step == 0 ? 18.0 : paper.step;
        for (var y = step; y < size.height; y += step) {
          for (var x = step; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), paper.radius, p);
          }
        }
      case 'lignes':
        final step = paper.step == 0 ? 33.0 : paper.step;
        p.strokeWidth = 0.6;
        // Alignées sur les lignes du texte manuscrit.
        for (var y = CarnetMetrics.textFirstBaseline + 4;
            y < size.height - 30;
            y += step) {
          canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), p);
        }
    }
  }

  @override
  bool shouldRepaint(PaperPainter old) =>
      old.paper.id != paper.id || old.color != color || old.dots != dots;
}

/// Une page dessinée (lecture, vignette, page tournée). Le texte
/// manuscrit s'adapte de 26 à 20 ; [part] > 0 : suite d'un texte long.
class CarnetPageCanvas extends StatelessWidget {
  const CarnetPageCanvas({
    super.key,
    required this.page,
    required this.look,
    required this.number,
    this.part = 0,
    this.overlay,
    this.elements,
    this.drawSeal = true,
  });

  final CarnetPage page;
  final CarnetLook look;
  final int number;
  final int part;

  /// Au-dessus du texte (éléments en cours de déplacement, sceau).
  final Widget? overlay;

  /// Éléments collés, dessinés par le parent (sinon rien).
  final Widget? elements;

  /// Faux pendant la chute du sceau (le carnet le dessine en animation).
  final bool drawSeal;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final kind = page.kind;
    final toile = look.carnet.toile;
    final width = CarnetMetrics.textRight;
    final top = part > 0
        ? CarnetMetrics.textTop(CarnetKind.libre) + 10
        : CarnetMetrics.textTop(kind);
    final bottom = part > 0 ? 590.0 : CarnetMetrics.textBottom(kind);
    final hasTitle = page.title.isNotEmpty && part == 0;
    final titleOffset = hasTitle ? 30.0 : 0.0;
    final parts = splitHandText(page.text, width, bottom - top - titleOffset,
        590.0 - (CarnetMetrics.textTop(CarnetKind.libre) + 10));
    final text = part < parts.length ? parts[part] : '';
    final size = fitHandSize(text, width, bottom - top - titleOffset);
    return SizedBox(
      width: kPageWidth,
      height: kPageHeight,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: PaperPainter(c.paper(page.paper), c.page, c.points),
            ),
          ),
          if (part == 0 && page.createdAt != null)
            Positioned(
              left: CarnetMetrics.left,
              top: CarnetFont.hand.top(CarnetMetrics.dateBaseline, 18.0),
              child: Text(carnetDate(page.createdAt!),
                  style: CarnetFonts.hand(18.0, c.texteSecondaire)),
            ),
          if (part == 0 && kind != CarnetKind.libre)
            Positioned(
              left: CarnetMetrics.left,
              right: 30.0,
              top: CarnetFont.newsreader
                  .top(CarnetMetrics.titleBaseline, CarnetMetrics.titleSize),
              child: Text(kind.title,
                  maxLines: 1,
                  style: CarnetFonts.printed(CarnetMetrics.titleSize, toile)),
            ),
          if (hasTitle)
            Positioned(
              left: CarnetMetrics.left,
              right: 30.0,
              top: top - 4,
              child: Text(page.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CarnetFonts.printed(19.0, c.texteImprime)),
            ),
          Positioned(
            left: CarnetMetrics.left,
            width: width,
            top: top + titleOffset,
            child: Builder(builder: (context) {
              final style = CarnetFonts.hand(size, c.encre,
                  height: CarnetMetrics.lineHeight / CarnetMetrics.textSize);
              return Text(noOrphan(text, style, width), style: style);
            }),
          ),
          if (part == 0 && kind == CarnetKind.manifestation) ...[
            _Question('Quand j’y pense, je me sens',
                CarnetMetrics.feelingBaseline, c.texteSecondaire),
            _Answer(
                page.feeling,
                CarnetMetrics.feelingBaseline + CarnetMetrics.answerGap,
                c.encre,
                lines: 1),
            _Question(
                'Mon petit pas', CarnetMetrics.stepBaseline, c.texteSecondaire),
            _Answer(page.step,
                CarnetMetrics.stepBaseline + CarnetMetrics.answerGap, c.encre,
                lines: 2),
          ],
          // Éléments posés : par-dessus le texte, comme dans un vrai carnet.
          if (part == 0)
            Positioned.fill(
              child: elements ??
                  CarnetElementsLayer(elements: page.elements, look: look),
            ),
          // Sceau d'un rêve arrivé (fiche : posé à (214, 372)).
          if (part == 0 && page.arrivedAt != null && drawSeal)
            Positioned(
              left: CarnetSeal.pageLeft,
              top: CarnetSeal.pageTop,
              child: Transform.rotate(
                angle: CarnetSeal.pageAngle,
                child: CarnetSeal(look: look, size: CarnetSeal.pageSize),
              ),
            ),
          if (overlay != null) Positioned.fill(child: overlay!),
          Positioned(
            left: 0.0,
            right: 0.0,
            top: CarnetFont.newsreader.top(CarnetMetrics.numberBaseline, 13.0),
            child: Text('$number',
                textAlign: TextAlign.center,
                style: CarnetFonts.printed(13.0, c.texteSecondaire,
                    weight: FontWeight.w400)),
          ),
        ],
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.text, this.baseline, this.color);

  final String text;
  final double baseline;
  final Color color;

  @override
  Widget build(BuildContext context) => Positioned(
        left: CarnetMetrics.left,
        top: CarnetFont.newsreader.top(baseline, 14.0),
        child:
            Text(text, style: CarnetFonts.printed(14.0, color, italic: true)),
      );
}

class _Answer extends StatelessWidget {
  const _Answer(this.text, this.baseline, this.color, {required this.lines});

  final String text;
  final double baseline;
  final Color color;
  final int lines;

  @override
  Widget build(BuildContext context) => Positioned(
        left: CarnetMetrics.left,
        width: CarnetMetrics.textRight,
        top: CarnetFont.hand
            .top(baseline, 24.0, height: CarnetMetrics.lineHeight / 24.0),
        child: Builder(builder: (context) {
          final style = CarnetFonts.hand(24.0, color,
              height: CarnetMetrics.lineHeight / 24.0);
          return Text(
            noOrphan(text, style, CarnetMetrics.textRight),
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: style,
          );
        }),
      );
}

/// Nombre de pages de lecture pour un écrit (texte long : pages suivantes).
int pageParts(CarnetPage page) {
  final kind = page.kind;
  final top = CarnetMetrics.textTop(kind);
  final bottom = CarnetMetrics.textBottom(kind);
  final titleOffset = page.title.isNotEmpty ? 30.0 : 0.0;
  return splitHandText(
          page.text,
          CarnetMetrics.textRight,
          bottom - top - titleOffset,
          590.0 - (CarnetMetrics.textTop(CarnetKind.libre) + 10))
      .length;
}
