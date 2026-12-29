import '/backend/grammatical_gender.dart';
import '/swipe_page_own/manifest_learn.dart';
import 'package:flutter/material.dart';

import 'carnet_chrome.dart';
import 'carnet_model.dart';
import 'carnet_page.dart';
import 'carnet_theme.dart';

/// Ce que propose la fin d'une leçon (capture 09) : une phrase de la leçon
/// à recopier, et la page du carnet à écrire.
class LessonEnd {
  const LessonEnd(this.button, this.kind, {this.example});

  final String button;
  final CarnetKind kind;

  /// Phrase tirée du texte de la leçon, écrite sur un papier déchiré.
  final String? example;
}

/// Fin de chaque leçon (`kManifestLessons`, mêmes textes).
const kLessonEnds = {
  'affirmations': LessonEnd('Écrire ma phrase', CarnetKind.affirmation,
      example: 'Je suis capable.'),
  'rediger': LessonEnd('Écrire ma phrase', CarnetKind.affirmation,
      example: 'J’apprends chaque jour à avoir confiance en moi.'),
  'manifestation': LessonEnd('Écrire mon rêve', CarnetKind.manifestation),
  'rituel': LessonEnd('Écrire un merci', CarnetKind.gratitude),
};

/// Une page du « Mot de Phil' » : morceau d'une leçon.
class LessonPage {
  const LessonPage({
    required this.lesson,
    required this.index,
    required this.first,
    required this.last,
    required this.blocks,
  });

  final ManifestLesson lesson;

  /// Rang de la leçon (0 à 3).
  final int index;
  final bool first;
  final bool last;

  /// Intertitres et paragraphes : (intertitre ?, texte).
  final List<(bool, String)> blocks;
}

// Mesures (unités de page, capture 09).
const _labelBaseline = 40.0;
const _titleBaseline = 81.0;
const _bodyTop = 140.0;
const _nextTop = 46.0;
const _bodyBottom = 590.0;
const _exampleHeight = 200.0;
const _bodySize = 17.0;
const _bodyLine = 28.0;
const _headSize = 18.0;
const _headLine = 25.0;
const _gap = 22.0;

TextStyle _body(Color c) => CarnetFonts.printed(_bodySize, c,
    weight: FontWeight.w400, height: _bodyLine / _bodySize);
TextStyle _head(Color c) =>
    CarnetFonts.printed(_headSize, c, height: _headLine / _headSize);

double _blockHeight((bool, String) b) {
  final tp = TextPainter(
    text: TextSpan(
        text: b.$2, style: b.$1 ? _head(Colors.black) : _body(Colors.black)),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: CarnetMetrics.textRight);
  return tp.height;
}

/// Toutes les leçons, mises en pages : une leçon commence toujours sur une
/// nouvelle page et continue sur les suivantes si besoin.
List<LessonPage> lessonPages() {
  final pages = <LessonPage>[];
  for (final (i, lesson) in kManifestLessons.indexed) {
    final blocks = <(bool, String)>[
      for (final (head, text) in lesson.sections) ...[
        (true, accord(head)),
        (false, accord(text)),
      ],
    ];
    final end = kLessonEnds[lesson.id];
    var current = <(bool, String)>[];
    var y = _bodyTop;
    var first = true;
    void flush({required bool last}) {
      pages.add(LessonPage(
          lesson: lesson, index: i, first: first, last: last, blocks: current));
      current = [];
      first = false;
      y = _nextTop;
    }

    for (final (j, b) in blocks.indexed) {
      final h = _blockHeight(b) + (b.$1 ? 4.0 : _gap);
      // Un intertitre ne reste jamais seul en bas de page.
      final next = b.$1 && j + 1 < blocks.length
          ? _blockHeight(blocks[j + 1]) + _gap
          : 0.0;
      // Marge de 12 : le rendu peut dépasser un peu la mesure.
      if (current.isNotEmpty && y + h + next > _bodyBottom - 12.0) {
        flush(last: false);
      }
      current.add(b);
      y += h;
    }
    if (end?.example != null && y + _exampleHeight > _bodyBottom) {
      flush(last: false);
    }
    flush(last: true);
  }
  return pages;
}

/// Une page du « Mot de Phil' » (capture 09).
class LessonPageCanvas extends StatelessWidget {
  const LessonPageCanvas({super.key, required this.page, required this.look});

  final LessonPage page;
  final CarnetLook look;

  @override
  Widget build(BuildContext context) {
    final c = look.catalog;
    final toile = look.carnet.toile;
    final end = kLessonEnds[page.lesson.id];
    final example = page.last ? end?.example : null;
    return SizedBox(
      width: kPageWidth,
      height: kPageHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: PaperPainter(c.paper('uni'), c.page, c.points),
            ),
          ),
          if (page.first) ...[
            Positioned(
              left: CarnetMetrics.left,
              top: CarnetFont.newsreader.top(_labelBaseline, 15.0),
              child: Text('Le mot de Phil’',
                  style: CarnetFonts.printed(15.0, c.texteSecondaire,
                      italic: true)),
            ),
            Positioned(
              left: CarnetMetrics.left,
              width: 205.0,
              top:
                  CarnetFont.newsreader.top(_titleBaseline, 30.0, height: 1.12),
              child: Text(accord(page.lesson.title),
                  style: CarnetFonts.printed(30.0, toile, height: 1.12)),
            ),
            Positioned(
              left: 243.0,
              top: 27.0,
              child: Transform.rotate(
                angle: 0.06,
                child: DecoratedBox(
                  decoration: const BoxDecoration(boxShadow: [
                    BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 3,
                        offset: Offset(0, 1))
                  ]),
                  // Un timbre par leçon, comme dans le prototype.
                  child: Image.asset(
                      c
                          .image('timbre_${const [
                            'calme',
                            'amour',
                            'dev',
                            'general'
                          ][page.index % 4]}')
                          .path,
                      width: 70.0,
                      height: 70.0 * 222 / 180),
                ),
              ),
            ),
          ],
          Positioned(
            left: CarnetMetrics.left,
            width: CarnetMetrics.textRight,
            top: page.first ? _bodyTop : _nextTop,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final b in page.blocks)
                  Padding(
                    padding: EdgeInsets.only(bottom: b.$1 ? 4.0 : _gap),
                    child: Text(b.$2,
                        style: b.$1 ? _head(toile) : _body(c.texteImprime)),
                  ),
              ],
            ),
          ),
          if (example != null) ...[
            Positioned(
              left: -1.0,
              top: _bodyBottom - _exampleHeight + 12.0,
              width: 300.0,
              height: 112.0,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(boxShadow: [
                        BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 4,
                            offset: Offset(0, 2))
                      ]),
                      child: TintedImage(c.image('papier_dechire_1').path,
                          color: c.tornPaperColors[1]),
                    ),
                  ),
                  Positioned.fill(
                    left: 23.0,
                    right: 16.0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(example,
                          style: CarnetFonts.hand(24.0, c.encre, height: 1.35)),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: CarnetMetrics.left,
              top: CarnetFont.newsreader.top(_bodyBottom - 35.0, 16.0),
              child: Text('Essaie, une seule phrase suffit.',
                  style: CarnetFonts.printed(16.0, c.texteSecondaire,
                      italic: true)),
            ),
          ],
          Positioned(
            left: 0.0,
            right: 0.0,
            top: CarnetFont.newsreader.top(CarnetMetrics.numberBaseline, 13.0),
            child: Text('${page.index + 1} sur ${kManifestLessons.length}',
                textAlign: TextAlign.center,
                style: CarnetFonts.printed(13.0, c.texteSecondaire,
                    weight: FontWeight.w400)),
          ),
        ],
      ),
    );
  }
}
