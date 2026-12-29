// L'onboarding du capybara (`onboarding.js` du prototype) : Phil' reste à
// l'écran d'une étape à l'autre, il pose ses questions dans une bulle et
// change de place et d'humeur selon l'étape.
//
// Ce fichier ne contient que le dessin. Les réponses, l'ordre des étapes,
// le compte, les achats et l'enregistrement restent dans
// `lib/inscription/inscription_widget.dart`.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/backend/notification_settings.dart';
import '/lecture/paysages.dart';
import 'capy_effets.dart';
import 'capy_ui.dart';
import 'phil.dart';
import 'reglages.dart' show CapyCarte, CapyFilet, CapyRang;

/// Fonds des cinq parties de l'onboarding.
const kOnbFonds = [
  Color(0xFF43A566),
  Color(0xFF4A9FC9),
  Color(0xFF8272D6),
  Color(0xFFEF8A5C),
  Color(0xFF3F9F94),
];

const _glisse = Cubic(0.2, 0.85, 0.3, 1.0);
const _place = Cubic(0.3, 1.2, 0.4, 1.0);
const _jardin = 'assets/images/capy/decors/jardin_arriere.webp';

TextStyle _blanc(double taille, FontWeight graisse, [double? interligne]) =>
    capyTexte(taille, graisse, Colors.white, interligne);

/// `*mot*` : en gras.
List<InlineSpan> onbGras(String texte) {
  final morceaux = texte.split('*');
  return [
    for (final (i, m) in morceaux.indexed)
      if (m.isNotEmpty)
        TextSpan(
            text: m,
            style:
                i.isOdd ? const TextStyle(fontWeight: FontWeight.w700) : null),
  ];
}

/// Place de Phil' (252 × 308 à l'échelle 1), dans le repère du prototype.
@immutable
class OnbPose {
  const OnbPose(this.x, this.y, this.s, {this.visible = true});

  /// Petit, en haut à gauche, à côté de sa bulle.
  static const petit = OnbPose(4.0, 72.0, 0.56);

  /// Centré, le haut à [y].
  factory OnbPose.centre(double y, [double s = 1.0]) =>
      OnbPose(195.0 - 126.0 * s, y, s);

  const OnbPose.cache()
      : x = 69.0,
        y = 200.0,
        s = 1.0,
        visible = false;

  final double x, y, s;
  final bool visible;
}

/// Le cadre d'une étape : fond, retour, barre d'avancement, Phil' et le
/// contenu, qui glisse à chaque changement de [cle].
class OnbCadre extends StatelessWidget {
  const OnbCadre({
    super.key,
    required this.cle,
    required this.sens,
    required this.fond,
    required this.avancement,
    required this.onRetour,
    required this.pose,
    required this.phil,
    required this.contenu,
    this.dessus,
  });

  final Object cle;

  /// 1 : on avance (le contenu arrive de la droite), −1 : on recule.
  final int sens;
  final Color fond;
  final double avancement;
  final VoidCallback? onRetour;
  final OnbPose Function(double h) pose;
  final PhilController phil;
  final Widget Function(BuildContext context, double h) contenu;

  /// Par-dessus tout (feuilles).
  final Widget? dessus;

  @override
  Widget build(BuildContext context) {
    final calme = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        color: fond,
        child: Material(
          type: MaterialType.transparency,
          child: CapyCadre(
            builder: (context, m) {
              final h = m.utile;
              final p = pose(h);
              return Stack(
                children: [
                  Positioned(
                    left: 0.0,
                    top: m.haut,
                    width: 390.0,
                    height: h,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: _Entrant(
                            key: ValueKey(cle),
                            sens: sens,
                            child: contenu(context, h),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: Duration(milliseconds: calme ? 0 : 500),
                          curve: _place,
                          left: p.x,
                          top: p.y,
                          width: 252.0 * p.s,
                          height: 308.0 * p.s,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 180),
                              opacity: p.visible ? 1.0 : 0.0,
                              child: Phil(
                                  controller: phil,
                                  humeur: PhilHumeur.content,
                                  label: 'Phil’'),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16.0,
                          top: 20.0,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity: onRetour == null ? 0.0 : 1.0,
                            child: IgnorePointer(
                              ignoring: onRetour == null,
                              child: CapyRelief(
                                onTap: onRetour,
                                label: 'Retour',
                                width: 44.0,
                                height: 44.0,
                                rayon: 16.0,
                                creux: 4.0,
                                alignment: Alignment.center,
                                child: const CapyPicto(CapyTrait.retour),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 74.0,
                          right: 20.0,
                          top: 37.0,
                          height: 11.0,
                          child: Semantics(
                            label: 'Avancement',
                            value: '${(avancement * 100).round()} %',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6.0),
                              child: ColoredBox(
                                color: const Color(0x2E141E1E),
                                child: AnimatedFractionallySizedBox(
                                  duration: const Duration(milliseconds: 500),
                                  curve: _place,
                                  alignment: Alignment.centerLeft,
                                  widthFactor: avancement.clamp(0.0, 1.0),
                                  child: const DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: kCapyJaune,
                                      borderRadius: BorderRadius.all(
                                          Radius.circular(6.0)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (dessus != null)
                    Positioned.fill(child: IgnorePointer(child: dessus)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Arrivée du contenu d'une étape : fondu et glissement de 44 points.
class _Entrant extends StatefulWidget {
  const _Entrant({super.key, required this.sens, required this.child});

  final int sens;
  final Widget child;

  @override
  State<_Entrant> createState() => _EntrantState();
}

class _EntrantState extends State<_Entrant>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 340));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final calme = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _glisse.transform(_c.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(calme ? 0.0 : widget.sens * 44.0 * (1.0 - t), 0.0),
            child: child,
          ),
        );
      },
    );
  }
}

/// Le bouton du bas d'une étape.
Widget onbBas(String texte, VoidCallback? onTap) => Positioned(
      left: 24.0,
      right: 24.0,
      bottom: 34.0,
      child: CapyBouton(texte, onTap: onTap),
    );

/// Titre blanc centré en haut d'un écran à lire. Déjà grand, il ne suit pas
/// le texte agrandi du téléphone : ce qui est posé dessous ne bouge pas, il
/// passerait dessus.
Widget onbTitre(String texte,
        {double top = 86.0, double taille = 27.0, double marge = 24.0}) =>
    Positioned(
      left: marge,
      right: marge,
      top: top,
      child: MediaQuery.withNoTextScaling(
        child: OnbEquilibre(texte,
            style: capyH1.copyWith(
                color: Colors.white, fontSize: taille, letterSpacing: -0.2)),
      ),
    );

/// `text-wrap: balance` : la plus petite largeur qui garde le même nombre
/// de lignes. `*mot*` : en gras.
class OnbEquilibre extends StatelessWidget {
  const OnbEquilibre(this.texte,
      {super.key, required this.style, this.align = TextAlign.center});

  final String texte;
  final TextStyle style;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final echelle = MediaQuery.textScalerOf(context);
    final sens = Directionality.of(context);
    // Pas de coupure après un trait d'union (« aimerais-tu »).
    final span = TextSpan(
        children: onbGras(texte.replaceAll('-', '-\u2060')), style: style);
    return LayoutBuilder(builder: (context, c) {
      final max = c.maxWidth;
      int lignes(double largeur) {
        final p =
            TextPainter(text: span, textDirection: sens, textScaler: echelle)
              ..layout(maxWidth: largeur);
        final n = p.computeLineMetrics().length;
        p.dispose();
        return n;
      }

      final n = lignes(max);
      // Jamais plus étroit que le mot le plus long, qui serait coupé.
      final p =
          TextPainter(text: span, textDirection: sens, textScaler: echelle)
            ..layout();
      final mot = p.minIntrinsicWidth + 1.0;
      p.dispose();
      var bas = math.max(max / 2.0, mot), haut = max;
      if (n > 1 && bas < haut) {
        if (lignes(bas) <= n) {
          haut = bas;
        } else {
          for (var i = 0; i < 9; i++) {
            final m = (bas + haut) / 2.0;
            if (lignes(m) > n) {
              bas = m;
            } else {
              haut = m;
            }
          }
        }
      }
      return Align(
        alignment:
            align == TextAlign.center ? Alignment.center : Alignment.centerLeft,
        heightFactor: 1.0,
        child: SizedBox(
          width: n > 1 ? haut : max,
          child: Text.rich(span, textAlign: align),
        ),
      );
    });
  }
}

/// La bulle de la question, à droite de Phil'.
class OnbBulle extends StatelessWidget {
  const OnbBulle(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Positioned(
        left: 146.0,
        right: 20.0,
        top: 94.0,
        child: Semantics(
          header: true,
          child: CustomPaint(
            painter: const _QueuePainter(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 86.0),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26.0),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A1E1E14), offset: Offset(0.0, 4.0)),
                ],
              ),
              child: OnbEquilibre(
                texte,
                align: TextAlign.left,
                style: capyTexte(18.5, FontWeight.w700, kCapyInk, 23.0 / 18.5),
              ),
            ),
          ),
        ),
      );
}

/// Pointe de la bulle, vers Phil'.
class _QueuePainter extends CustomPainter {
  const _QueuePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(1.0, 34.0)
        ..lineTo(-10.0, 44.0)
        ..lineTo(1.0, 54.0)
        ..close(),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_QueuePainter old) => false;
}

/// Une question : la bulle, une ligne d'aide, puis les réponses qui
/// défilent sous Phil'.
class OnbQuestion extends StatelessWidget {
  const OnbQuestion({
    super.key,
    required this.titre,
    this.sous,
    required this.corps,
    this.bouton,
    this.onBouton,
    this.avecBouton = false,
  });

  final String titre;
  final String? sous;
  final Widget corps;

  /// Bouton du bas (réponses multiples, prénom…). Sans lui, la réponse
  /// fait avancer toute seule.
  final String? bouton;
  final VoidCallback? onBouton;
  final bool avecBouton;

  @override
  Widget build(BuildContext context) {
    Widget liste = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20.0, 0.0, 20.0, avecBouton ? 136.0 : 40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sous != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(6.0, 0.0, 6.0, 13.0),
              child: Text(sous!, style: _blanc(15.0, FontWeight.w500, 1.42)),
            ),
          corps,
        ],
      ),
    );
    if (avecBouton) {
      // Les réponses s'effacent derrière le bouton.
      liste = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => ui.Gradient.linear(
          Offset(0.0, r.height - 132.0),
          Offset(0.0, r.height - 98.0),
          const [Colors.black, Colors.transparent],
        ),
        child: liste,
      );
    }
    return Stack(
      children: [
        OnbBulle(titre),
        Positioned(
          left: 0.0,
          right: 0.0,
          top: sous != null ? 250.0 : 262.0,
          bottom: 0.0,
          child: liste,
        ),
        if (avecBouton) onbBas(bouton ?? 'Continuer', onBouton),
      ],
    );
  }
}

/// Une réponse : son texte, et une image (visage) si elle en a une.
typedef OnbChoix = ({String texte, String? image});

/// Les réponses d'une question, l'une sous l'autre.
class OnbOptions extends StatelessWidget {
  const OnbOptions({
    super.key,
    required this.choix,
    required this.choisis,
    required this.plusieurs,
    required this.onTap,
  });

  final List<OnbChoix> choix;
  final Set<int> choisis;
  final bool plusieurs;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final (k, c) in choix.indexed) ...[
            if (k > 0) const SizedBox(height: 11.0),
            CapyEntree(
              delai: Duration(milliseconds: 50 + k * 45),
              child: CapyLigne(
                onTap: () {
                  PhilSons.joue('coche', 0.35);
                  PhilSons.vib(const [8]);
                  onTap(k);
                },
                son: false,
                active: choisis.contains(k),
                minHeight: 62.0,
                padding: EdgeInsets.fromLTRB(
                    c.image != null ? 11.0 : 20.0, 7.0, 12.0, 9.0),
                avant:
                    c.image == null ? null : CapyTuile(c.image!, taille: 46.0),
                titre: c.texte,
                apres: [
                  _Coche(choisis.contains(k), rayon: plusieurs ? 10.0 : 14.0),
                ],
              ),
            ),
          ],
        ],
      );
}

class _Coche extends StatelessWidget {
  const _Coche(this.oui, {required this.rayon});

  final bool oui;
  final double rayon;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 28.0,
        height: 28.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: oui ? kCapyVert : const Color(0xFFF1EDE4),
          borderRadius: BorderRadius.circular(rayon),
        ),
        child: oui
            ? const CapyPicto(CapyTrait.coche,
                taille: 18.0, couleur: Colors.white, epais: 4.0)
            : null,
      );
}

/// Le prénom : un grand champ blanc.
class OnbNom extends StatelessWidget {
  const OnbNom({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) => GestureDetector(
        // Toute la carte ouvre le clavier, pas seulement la ligne de texte.
        behavior: HitTestBehavior.opaque,
        onTap: () => focusNode?.requestFocus(),
        child: CapyCarte(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 6.0),
          child: SizedBox(
            height: 58.0,
            child: Center(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                maxLength: 20,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                cursorColor: kCapyInk,
                onChanged: onChanged,
                onSubmitted: (_) => onSubmitted(),
                style: capyTexte(23.0, FontWeight.w700),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  counterText: '',
                  hintText: 'Ton prénom',
                  hintStyle:
                      capyTexte(23.0, FontWeight.w700, const Color(0xFFB9B0A4)),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Les douze signes, dans l'ordre de l'année astrologique. Le numéro est
/// celui que l'app enregistrait déjà.
const kOnbSignes = [
  (4, 'Bélier', '♈'),
  (5, 'Taureau', '♉'),
  (6, 'Gémeaux', '♊'),
  (7, 'Cancer', '♋'),
  (8, 'Lion', '♌'),
  (9, 'Vierge', '♍'),
  (10, 'Balance', '♎'),
  (11, 'Scorpion', '♏'),
  (12, 'Sagittaire', '♐'),
  (1, 'Capricorne', '♑'),
  (2, 'Verseau', '♒'),
  (3, 'Poissons', '♓'),
];

/// Numéro de « Je n'y crois pas ».
const kOnbSansSigne = 13;

class OnbZodiaque extends StatelessWidget {
  const OnbZodiaque({super.key, required this.choisi, required this.onTap});

  final int choisi;
  final ValueChanged<int> onTap;

  void _touche(int n) {
    PhilSons.joue('coche', 0.35);
    PhilSons.vib(const [8]);
    onTap(n);
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var l = 0; l < 4; l++) ...[
            if (l > 0) const SizedBox(height: 10.0),
            Row(
              children: [
                for (var c = 0; c < 3; c++) ...[
                  if (c > 0) const SizedBox(width: 10.0),
                  Expanded(child: _signe(kOnbSignes[l * 3 + c])),
                ],
              ],
            ),
          ],
          const SizedBox(height: 12.0),
          CapyLien('Je n’y crois pas',
              couleur: Colors.white, onTap: () => _touche(kOnbSansSigne)),
        ],
      );

  Widget _signe((int, String, String) s) => Semantics(
        button: true,
        selected: choisi == s.$1,
        label: s.$2,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _touche(s.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 78.0,
            decoration: BoxDecoration(
              color: choisi == s.$1 ? const Color(0xFFFFF1C9) : Colors.white,
              borderRadius: BorderRadius.circular(22.0),
              boxShadow: const [
                BoxShadow(color: Color(0x211E321E), offset: Offset(0.0, 4.0)),
              ],
            ),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Le signe en texte, pas en émoji.
                  Text('${s.$3}\uFE0E',
                      style: const TextStyle(
                          // Polices de symboles du téléphone : sans elles,
                          // le signe sort en émoji.
                          fontFamily: 'Apple Symbols',
                          fontFamilyFallback: [
                            'Noto Sans Symbols 2',
                            'Noto Sans Symbols',
                          ],
                          fontSize: 27.0,
                          fontWeight: FontWeight.w700,
                          height: 32.0 / 27.0,
                          color: Color(0xFF6D62D6))),
                  Text(s.$2, style: capyTexte(14.5, FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Un écran à lire : Phil' en grand, sa parole dans une grande bulle.
class OnbLire extends StatelessWidget {
  const OnbLire({
    super.key,
    required this.h,
    required this.texte,
    this.sous,
    this.bouton = 'Continuer',
    required this.onBouton,
  });

  final double h;
  final String texte;
  final String? sous;
  final String bouton;
  final VoidCallback? onBouton;

  /// Haut de la bulle.
  static double haut(double h) => math.max(88.0, h * 0.13);

  /// Place de Phil' sous la bulle.
  static OnbPose pose(double h, {required bool sous}) {
    final s = ((h - 112.0 - haut(h) - (sous ? 150.0 : 110.0)) / 290.0)
        .clamp(0.6, 1.16);
    return OnbPose.centre(h - 116.0 - 308.0 * s * 0.966, s);
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned(
            left: 37.0,
            top: haut(h),
            width: 316.0,
            child: CapyEntree.pop(
              alignment: Alignment.bottomCenter,
              child: Semantics(
                liveRegion: true,
                child: CustomPaint(
                  painter: const _QueueBasPainter(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22.0, vertical: 20.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28.0),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x1A281E14), offset: Offset(0.0, 4.0)),
                      ],
                    ),
                    child: Column(
                      children: [
                        OnbEquilibre(
                          texte,
                          style: capyTexte(
                              22.0, FontWeight.w600, kCapyInk, 29.0 / 22.0),
                        ),
                        if (sous != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(sous!,
                                textAlign: TextAlign.center,
                                style: capyTexte(15.5, FontWeight.w500,
                                    kCapyGris, 21.0 / 15.5)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          onbBas(bouton, onBouton),
        ],
      );
}

class _QueueBasPainter extends CustomPainter {
  const _QueueBasPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    canvas.drawPath(
      Path()
        ..moveTo(x - 10.0, size.height - 1.0)
        ..lineTo(x, size.height + 9.0)
        ..lineTo(x + 10.0, size.height - 1.0)
        ..close(),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_QueueBasPainter old) => false;
}

/// Les soucis du moment, en pastilles à toucher.
const kOnbSoucis = [
  'Stress',
  'Anxiété',
  'Manque de confiance',
  'Peur du futur',
  'Insomnie',
  'Pensées en boucle',
  'Fatigue mentale',
  'Tristesse',
  'Solitude',
  'Crise d’angoisse',
];

class OnbSoucis extends StatelessWidget {
  const OnbSoucis({
    super.key,
    required this.titre,
    required this.choisis,
    required this.onTap,
    required this.onBouton,
  });

  final String titre;
  final List<String> choisis;
  final ValueChanged<String> onTap;
  final VoidCallback? onBouton;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          OnbBulle(titre),
          Positioned(
            left: 26.0,
            top: 250.0,
            child: Text('Touche tout ce qui te parle.',
                style: _blanc(15.0, FontWeight.w500, 1.42)),
          ),
          Positioned(
            left: 16.0,
            right: 16.0,
            top: 288.0,
            bottom: 110.0,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 11.0,
                runSpacing: 11.0,
                children: [
                  for (final (k, s) in kOnbSoucis.indexed)
                    CapyEntree(
                      delai: Duration(milliseconds: k * 35),
                      child: _pastille(s),
                    ),
                ],
              ),
            ),
          ),
          onbBas('Continuer', onBouton),
        ],
      );

  Widget _pastille(String s) {
    final oui = choisis.contains(s);
    return Semantics(
      button: true,
      selected: oui,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          PhilSons.joue(oui ? 'toucher' : 'coche', 0.32);
          PhilSons.vib(const [8]);
          onTap(s);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 50.0,
          padding: const EdgeInsets.symmetric(horizontal: 19.0),
          decoration: BoxDecoration(
            color: oui ? kCapyJaune : Colors.white,
            borderRadius: BorderRadius.circular(25.0),
            boxShadow: const [
              BoxShadow(color: Color(0x2E14283C), offset: Offset(0.0, 4.0)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Text(s, style: capyTexte(16.0, FontWeight.w600))],
          ),
        ),
      ),
    );
  }
}

/// Ligne blanche à lire (pas un bouton) : une icône et un texte.
class _LigneFixe extends StatelessWidget {
  const _LigneFixe(this.icone, this.texte);

  final String icone;
  final String texte;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 60.0),
        padding: const EdgeInsets.fromLTRB(11.0, 7.0, 12.0, 9.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25.0),
          boxShadow: const [
            BoxShadow(color: Color(0xFFD5D2CA), offset: Offset(0.0, 4.0)),
          ],
        ),
        child: Row(
          children: [
            CapyTuile(capyIcone(icone), taille: 44.0),
            const SizedBox(width: 12.0),
            Expanded(
                child: Text(texte, style: capyTexte(15.8, FontWeight.w600))),
          ],
        ),
      );
}

Widget _lignes(List<(String, String)> lignes) => Column(
      children: [
        for (final (k, l) in lignes.indexed) ...[
          if (k > 0) const SizedBox(height: 10.0),
          CapyEntree(
            delai: Duration(milliseconds: 100 + k * 80),
            child: _LigneFixe(l.$1, l.$2),
          ),
        ],
      ],
    );

/// « Sans Phil'O / Avec Phil'O » : Phil' change d'humeur avec le curseur.
class OnbCompare extends StatefulWidget {
  const OnbCompare({
    super.key,
    required this.h,
    required this.titre,
    required this.onChange,
    required this.onBouton,
  });

  final double h;
  final String titre;
  final ValueChanged<bool> onChange;
  final VoidCallback? onBouton;

  static double _b0(double h) => math.max(h * 0.5 - 236.0, 158.0);

  static OnbPose pose(double h) {
    final s = math.min(0.94, (h - 190.0 - _b0(h) - 72.0) / 300.0);
    return OnbPose.centre(h - 190.0 - 308.0 * s * 0.966, s);
  }

  @override
  State<OnbCompare> createState() => _OnbCompareState();
}

class _OnbCompareState extends State<OnbCompare> {
  bool _avec = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => mounted ? widget.onChange(true) : null);
  }

  void _choisit(bool avec) {
    if (avec == _avec) return;
    PhilSons.joue('onglet', 0.4);
    PhilSons.vib(const [8]);
    setState(() => _avec = avec);
    widget.onChange(avec);
  }

  @override
  Widget build(BuildContext context) {
    final b0 = OnbCompare._b0(widget.h);
    final mots = _avec
        ? const ['Pensées positives', 'Confiance en toi', 'Esprit apaisé']
        : const ['Pensées négatives', 'Doute de soi', 'Stress du quotidien'];
    Widget mot(int k) => CapyEntree.pop(
          key: ValueKey('$_avec$k'),
          delai: Duration(milliseconds: k * 90),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: _avec ? Colors.white : const Color(0xFF5B4FA3),
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Text(mots[k],
                style: capyTexte(
                    14.5, FontWeight.w600, _avec ? kCapyInk : Colors.white)),
          ),
        );
    Widget cote(String texte, bool avec) => Expanded(
          child: Semantics(
            button: true,
            selected: _avec == avec,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _choisit(avec),
              child: Center(
                child: Text(texte,
                    style: capyTexte(16.0, FontWeight.w600,
                        _avec == avec ? kCapyInk : Colors.white)),
              ),
            ),
          ),
        );
    return Stack(
      children: [
        onbTitre(widget.titre, taille: 24.0),
        Positioned(left: 20.0, top: b0 + 56.0, child: mot(0)),
        Positioned(right: 20.0, top: b0 + 56.0, child: mot(1)),
        Positioned(
            left: 0.0, right: 0.0, top: b0, child: Center(child: mot(2))),
        Positioned(
          left: 24.0,
          right: 24.0,
          bottom: 116.0,
          height: 54.0,
          child: Container(
            padding: const EdgeInsets.all(5.0),
            decoration: BoxDecoration(
              color: const Color(0x33141432),
              borderRadius: BorderRadius.circular(22.0),
            ),
            child: Stack(
              children: [
                AnimatedAlign(
                  duration: const Duration(milliseconds: 300),
                  curve: const Cubic(0.34, 1.3, 0.6, 1.0),
                  alignment:
                      _avec ? Alignment.centerRight : Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    child: Container(
                      height: 44.0,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17.0),
                      ),
                    ),
                  ),
                ),
                Row(children: [
                  cote('Sans Phil’O', false),
                  cote('Avec Phil’O', true),
                ]),
              ],
            ),
          ),
        ),
        onbBas('Continuer', widget.onBouton),
      ],
    );
  }
}

/// La courbe du bien-être sur 30 jours, qui se trace à l'arrivée.
class OnbCourbe extends StatefulWidget {
  const OnbCourbe({
    super.key,
    required this.h,
    required this.titre,
    required this.note,
    required this.onBouton,
  });

  final double h;
  final String titre;

  /// La phrase du sondage, telle que l'app la donne.
  final String note;
  final VoidCallback? onBouton;

  /// Sur un écran court, la carte remonte un peu et perd sa marge du bas :
  /// la phrase du sondage reste au-dessus du bouton.
  static double _y(double h) =>
      math.max(150.0, h * 0.5 - 120.0) - (h < 760.0 ? 12.0 : 0.0);

  static OnbPose pose(double h) => OnbPose(262.0, _y(h) - 102.0, 0.42);

  @override
  State<OnbCourbe> createState() => _OnbCourbeState();
}

class _OnbCourbeState extends State<OnbCourbe>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final petit = widget.h < 760.0;
    final y = OnbCourbe._y(widget.h);
    final carte = petit ? 240.0 : 262.0;
    return Stack(
      children: [
        onbTitre(widget.titre, taille: 25.0),
        Positioned(
          left: 20.0,
          right: 20.0,
          top: y + 32.0,
          height: carte,
          child: CapyCarte(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 18.0),
            child: Semantics(
              label: 'Le bien-être monte d’aujourd’hui à 30 jours',
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(
                  size: const Size(318.0, 200.0),
                  painter: _CourbePainter(_c.value * 1.9),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 34.0,
          right: 34.0,
          top: y + 46.0 + carte,
          // Écran court : la place est comptée, la phrase garde sa taille
          // même si le texte du téléphone est agrandi.
          child: Text(widget.note,
              textAlign: TextAlign.center,
              textScaler: petit ? TextScaler.noScaling : null,
              style: _blanc(petit ? 13.0 : 14.0, FontWeight.w500, 1.42)),
        ),
        onbBas('Continuer', widget.onBouton),
      ],
    );
  }
}

class _CourbePainter extends CustomPainter {
  _CourbePainter(this.t);

  /// Secondes écoulées.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 318.0);
    const violet = Color(0xFF6D62D6);
    canvas.drawPath(
      Path()
        ..moveTo(8.0, 24.0)
        ..lineTo(8.0, 168.0)
        ..lineTo(312.0, 168.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFECE5D8),
    );
    final ligne = Path()
      ..moveTo(8.0, 150.0)
      ..cubicTo(70.0, 146.0, 96.0, 128.0, 140.0, 100.0)
      ..cubicTo(184.0, 72.0, 230.0, 40.0, 306.0, 26.0);
    canvas.drawPath(
      Path.from(ligne)
        ..lineTo(306.0, 168.0)
        ..lineTo(8.0, 168.0)
        ..close(),
      Paint()..color = const Color(0xFFE6E0FF),
    );
    final u = Curves.easeInOut.transform(((t - 0.2) / 1.5).clamp(0.0, 1.0));
    final mesure = ligne.computeMetrics().first;
    canvas.drawPath(
      mesure.extractPath(0.0, mesure.length * u),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round
        ..color = violet,
    );
    const points = [
      Offset(8.0, 150.0),
      Offset(140.0, 100.0),
      Offset(306.0, 26.0)
    ];
    for (final (k, p) in points.indexed) {
      final v = ((t - 0.3 - k * 0.5) / 0.3).clamp(0.0, 1.0);
      if (v <= 0.0) continue;
      final r = 9.0 * kCapyRebond.transform(v).clamp(0.0, 1.3);
      canvas.drawCircle(p, r, Paint()..color = Colors.white);
      canvas.drawCircle(
          p,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.0
            ..color = violet);
    }
    void texte(String s, double x, double y, TextAlign a) {
      final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: capyTexte(13.5, FontWeight.w600, const Color(0xFF7C7067))),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final dx = a == TextAlign.center
          ? -tp.width / 2
          : a == TextAlign.end
              ? -tp.width
              : 0.0;
      tp.paint(canvas, Offset(x + dx, y - tp.height + 3.0));
    }

    texte('Aujourd’hui', 2.0, 192.0, TextAlign.start);
    texte('10 jours', 140.0, 192.0, TextAlign.center);
    texte('30 jours', 312.0, 192.0, TextAlign.end);
    texte('Bien-être', 14.0, 18.0, TextAlign.start);
  }

  @override
  bool shouldRepaint(_CourbePainter old) => old.t != t;
}

/// Les dix sujets, avec leur icône.
const kOnbSujets = [
  ('Confiance en soi', 'sujet_confiance'),
  ('Amour de soi', 'sujet_amour'),
  ('Motivation', 'sujet_motivation'),
  ('Objectifs', 'sujet_objectifs'),
  ('Réussite', 'sujet_reussite'),
  ('Relations', 'sujet_relations'),
  ('Positivité', 'sujet_positivite'),
  ('Sérénité', 'sujet_serenite'),
  ('Apaisement', 'sujet_apaisement'),
  ('Ambition', 'sujet_ambition'),
];

class OnbSujets extends StatelessWidget {
  const OnbSujets({super.key, required this.choisis, required this.onTap});

  final Set<int> choisis;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var l = 0; l < 5; l++) ...[
            if (l > 0) const SizedBox(height: 11.0),
            Row(
              children: [
                _sujet(l * 2),
                const SizedBox(width: 11.0),
                _sujet(l * 2 + 1),
              ],
            ),
          ],
        ],
      );

  Widget _sujet(int k) {
    final oui = choisis.contains(k);
    return Expanded(
      child: Semantics(
        button: true,
        selected: oui,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            PhilSons.joue(oui ? 'toucher' : 'coche', 0.32);
            PhilSons.vib(const [8]);
            onTap(k);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 64.0,
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            decoration: BoxDecoration(
              color: oui ? const Color(0xFFFFF1C9) : Colors.white,
              borderRadius: BorderRadius.circular(22.0),
              boxShadow: [
                BoxShadow(
                    color:
                        oui ? const Color(0xFFE6B84F) : const Color(0x211E321E),
                    offset: const Offset(0.0, 4.0)),
              ],
            ),
            child: Row(
              children: [
                Image.asset(capyIcone(kOnbSujets[k].$2),
                    width: 42.0, height: 42.0),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(kOnbSujets[k].$1,
                      style: capyTexte(14.8, FontWeight.w600, kCapyInk, 1.15)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Les paysages, par deux. Une couronne sur ceux de Premium.
class OnbThemes extends StatelessWidget {
  const OnbThemes({super.key, required this.choisi, required this.onTap});

  final String choisi;
  final ValueChanged<Landscape> onTap;

  @override
  Widget build(BuildContext context) {
    final lieux = LandscapeCatalog.loaded?.all ?? const <Landscape>[];
    return Column(
      children: [
        for (var l = 0; l * 2 < lieux.length; l++) ...[
          // 16 points entre deux rangs, dont 4 pour le contour du choix.
          if (l > 0) const SizedBox(height: 12.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _lieu(lieux[l * 2])),
              const SizedBox(width: 12.0),
              Expanded(
                child: l * 2 + 1 < lieux.length
                    ? _lieu(lieux[l * 2 + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _lieu(Landscape lieu) {
    final oui = lieu.id == choisi;
    return Semantics(
      button: true,
      selected: oui,
      label: lieu.nom,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(lieu),
        child: ExcludeSemantics(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4.0, 4.0, 4.0, 8.0),
                child: Container(
                  height: 98.0,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22.0),
                    boxShadow: [
                      BoxShadow(
                          color:
                              oui ? kCapyJauneOmbre : const Color(0x293C1E14),
                          offset: const Offset(0.0, 8.0)),
                      BoxShadow(
                          color: oui ? kCapyJaune : Colors.white,
                          spreadRadius: 4.0),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22.0),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(lieu.day.vignette, fit: BoxFit.cover),
                        if (!lieu.free)
                          Positioned(
                            right: 7.0,
                            top: 7.0,
                            child: Container(
                              width: 26.0,
                              height: 26.0,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10.0),
                              ),
                              child: const CapyCouronne(taille: 17.0),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4.0),
              Text(lieu.nom,
                  textAlign: TextAlign.center,
                  style: _blanc(14.0, FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Combien d'affirmations par jour, et entre quelles heures.
class OnbNotifs extends StatelessWidget {
  const OnbNotifs({
    super.key,
    required this.nombre,
    required this.debut,
    required this.fin,
    required this.onNombre,
    required this.onDebut,
    required this.onFin,
  });

  final int nombre;

  /// En minutes depuis minuit.
  final int debut, fin;
  final ValueChanged<int> onNombre, onDebut, onFin;

  static final _heures = [for (var h = 6; h <= 23; h++) h * 60];

  Future<void> _choisit(BuildContext context, {required bool debut}) async {
    PhilSons.tap();
    final v = await showCapyFeuille<int>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14.0),
            child: Text(debut ? 'Commence à' : 'Se termine à',
                textAlign: TextAlign.center, style: capyH2),
          ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9.0,
            crossAxisSpacing: 9.0,
            childAspectRatio: 78.0 / 48.0,
            children: [
              for (final h in _heures)
                () {
                  final interdit = debut ? h >= fin : h <= this.debut;
                  final choisi = (debut ? this.debut : fin) == h;
                  return Opacity(
                    opacity: interdit ? 0.3 : 1.0,
                    child: Semantics(
                      button: true,
                      enabled: !interdit,
                      selected: choisi,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: interdit
                            ? null
                            : () {
                                PhilSons.tap();
                                Navigator.of(context).pop(h);
                              },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: choisi ? kCapyJaune : Colors.white,
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          child: Text(formatMinutesOfDay(h),
                              style: capyTexte(16.0, FontWeight.w600)),
                        ),
                      ),
                    ),
                  );
                }(),
            ],
          ),
        ],
      ),
    );
    if (v != null) (debut ? onDebut : onFin)(v);
  }

  Widget _pas(bool plus, VoidCallback? onTap) => CapyRelief(
        onTap: onTap ?? () => PhilSons.vib(const [10, 20, 10]),
        son: onTap != null,
        label: plus ? 'Plus' : 'Moins',
        width: 42.0,
        height: 42.0,
        rayon: 15.0,
        creux: 4.0,
        couleur: const Color(0xFFF1EDE4),
        opacite: onTap == null ? 0.45 : 1.0,
        alignment: Alignment.center,
        child: plus
            ? const CapyPicto(CapyTrait.plus, taille: 24.0)
            : Container(
                width: 12.0,
                height: 3.6,
                decoration: BoxDecoration(
                    color: kCapyInk, borderRadius: BorderRadius.circular(2.0)),
              ),
      );

  Widget _heure(String texte, VoidCallback onTap) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 15.0, vertical: 9.0),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EDE4),
              borderRadius: BorderRadius.circular(14.0),
            ),
            child: Text(texte, style: capyTexte(17.0, FontWeight.w700)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CapyCarte(
            padding:
                const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: Text('Combien par jour',
                      style: capyTexte(16.0, FontWeight.w600)),
                ),
                _pas(
                    false,
                    nombre > NotificationSettings.minCount
                        ? () => onNombre(nombre - 1)
                        : null),
                SizedBox(
                  width: 52.0,
                  child: Text('$nombre',
                      textAlign: TextAlign.center,
                      style: capyTexte(22.0, FontWeight.w700)),
                ),
                _pas(
                    true,
                    nombre < NotificationSettings.maxCount
                        ? () => onNombre(nombre + 1)
                        : null),
              ],
            ),
          ),
          const SizedBox(height: 11.0),
          CapyCarte(
            padding:
                const EdgeInsets.symmetric(horizontal: 18.0, vertical: 2.0),
            child: Column(
              children: [
                CapyRang('Commence à',
                    taille: 16.0,
                    apres: _heure(formatMinutesOfDay(debut),
                        () => _choisit(context, debut: true))),
                const CapyFilet(),
                CapyRang('Se termine à',
                    taille: 16.0,
                    apres: _heure(formatMinutesOfDay(fin),
                        () => _choisit(context, debut: false))),
              ],
            ),
          ),
        ],
      );
}

/// Une notification de Phil'O, comme sur l'écran verrouillé.
class _Notification extends StatelessWidget {
  const _Notification(
      {required this.heure, required this.texte, required this.fond});

  final String heure;
  final String texte;
  final Color fond;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        decoration: BoxDecoration(
            color: fond, borderRadius: BorderRadius.circular(24.0)),
        child: Row(
          children: [
            Container(
              width: 46.0,
              height: 46.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: kCapyJaune,
                borderRadius: BorderRadius.circular(13.0),
              ),
              child: Image.asset(capyImg('visage_content'), width: 38.0),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Phil’O',
                            style: capyTexte(13.0, FontWeight.w700)),
                      ),
                      Text(heure,
                          style: capyTexte(13.0, FontWeight.w400, kCapyGris)),
                    ],
                  ),
                  const SizedBox(height: 2.0),
                  Text(texte,
                      style: capyTexte(
                          15.0, FontWeight.w500, kCapyInk, 19.0 / 15.0)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// « Je peux te faire un petit signe ? » : avant la question du téléphone.
class OnbPermis extends StatelessWidget {
  const OnbPermis({
    super.key,
    required this.h,
    required this.titre,
    required this.onOui,
    required this.onNon,
  });

  final double h;
  final String titre;
  final VoidCallback? onOui, onNon;

  /// Le haut de la notification : sous le titre, même sur un écran court.
  static double _carte(double h) => math.max(h * 0.5 - 190.0, 172.0);

  /// Phil' tient entre la notification et les boutons : il rapetisse sur un
  /// écran court, sans jamais se déformer.
  static OnbPose pose(double h) {
    final sol = h - 24.0 - 122.0 - 8.0;
    final e = math.min(0.96, (sol - _carte(h) - 76.0) / 308.0);
    return OnbPose.centre(math.min(h * 0.5 - 60.0, sol - 308.0 * e), e);
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          onbTitre(titre, top: 88.0),
          Positioned(
            left: 20.0,
            right: 20.0,
            top: _carte(h),
            child: CapyEntree.pop(
              delai: const Duration(milliseconds: 350),
              child: _Notification(
                heure: 'maintenant',
                texte: 'Je choisis ce qui me fait du bien.',
                fond: Colors.white.withValues(alpha: 0.95),
              ),
            ),
          ),
          Positioned(
            left: 24.0,
            right: 24.0,
            bottom: 24.0,
            child: Column(
              children: [
                CapyBouton('Oui, avec plaisir', onTap: onOui),
                const SizedBox(height: 10.0),
                CapyLien('Pas maintenant',
                    couleur: Colors.white, onTap: onNon ?? () {}),
              ],
            ),
          ),
        ],
      );
}

/// « Ton premier jour commence aujourd'hui » : la flamme s'allume.
class OnbJour1 extends StatefulWidget {
  const OnbJour1({super.key, required this.h, required this.onBouton});

  final double h;
  final VoidCallback? onBouton;

  @override
  State<OnbJour1> createState() => _OnbJour1State();
}

class _OnbJour1State extends State<OnbJour1> {
  final _flamme = PhilController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _flamme.met('allumee', false);
    _t = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _flamme.met('allumee', true);
      _flamme.geste('allume');
      PhilSons.joue('mission', 0.45);
      PhilSons.vib(const [20, 40, 60]);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.h;
    final fh = math.min(290.0, h * 0.35);
    final y = h * 0.12;
    return Stack(
      children: [
        Positioned(
          left: 195.0 - fh / 2.6,
          top: y,
          width: fh / 1.3,
          height: fh,
          child: Phil(
            controller: _flamme,
            fichier: 'effets',
            planche: 'Flamme',
            label: 'Flamme',
          ),
        ),
        Positioned(
          left: 0.0,
          right: 0.0,
          top: y + fh,
          child: Text('1',
              textAlign: TextAlign.center,
              style: _blanc(80.0, FontWeight.w700, 1.0)),
        ),
        onbTitre('Ton premier jour\ncommence aujourd’hui',
            top: y + fh + 88.0, taille: 24.0),
        Positioned(
          left: 34.0,
          right: 34.0,
          top: y + fh + 158.0,
          child: Text('Rends visite à Phil’ chaque jour, et ta flamme grandit.',
              textAlign: TextAlign.center,
              style: capyP.copyWith(color: Colors.white)),
        ),
        onbBas('Continuer', widget.onBouton),
      ],
    );
  }
}

/// Humeur de Phil' pour une détermination de 0 à 10.
PhilHumeur onbHumeurJauge(int n) => n < 3
    ? PhilHumeur.triste
    : n < 5
        ? PhilHumeur.ronchon
        : n < 8
            ? PhilHumeur.content
            : n < 10
                ? PhilHumeur.joyeux
                : PhilHumeur.auxAnges;

const _visages = {
  PhilHumeur.triste: 'visage_triste',
  PhilHumeur.ronchon: 'visage_ronchon',
  PhilHumeur.content: 'visage_content',
  PhilHumeur.joyeux: 'visage_joyeux',
  PhilHumeur.auxAnges: 'visage_aux_anges',
};

/// « À quel point es-tu décidé ? » : une jauge de 0 à 10.
class OnbJauge extends StatelessWidget {
  const OnbJauge({
    super.key,
    required this.h,
    required this.titre,
    required this.valeur,
    required this.onChange,
    required this.onBouton,
  });

  final double h;
  final String titre;
  final int valeur;
  final ValueChanged<int> onChange;
  final VoidCallback? onBouton;

  static OnbPose pose(double h) => OnbPose.centre(h * 0.5 - 216.0, 1.08);

  void _vers(double x, double largeur) {
    final n = (x / largeur * 10.0).round().clamp(0, 10);
    if (n == valeur) return;
    PhilSons.vib(const [6]);
    PhilSons.joue('toucher', 0.2, 0.8 + n * 0.06);
    onChange(n);
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          onbTitre(titre),
          Positioned(
            left: 20.0,
            right: 20.0,
            top: h * 0.5 + 126.0,
            child: CapyCarte(
              padding: const EdgeInsets.fromLTRB(22.0, 14.0, 22.0, 20.0),
              child: Column(
                children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '$valeur'),
                      TextSpan(
                          text: ' sur 10',
                          style: capyTexte(19.0, FontWeight.w700, kCapyGris)),
                    ]),
                    style: capyTexte(36.0, FontWeight.w700),
                  ),
                  const SizedBox(height: 6.0),
                  Semantics(
                    slider: true,
                    label: 'Détermination',
                    value: '$valeur sur 10',
                    increasedValue: '${(valeur + 1).clamp(0, 10)} sur 10',
                    decreasedValue: '${(valeur - 1).clamp(0, 10)} sur 10',
                    onIncrease: valeur < 10 ? () => onChange(valeur + 1) : null,
                    onDecrease: valeur > 0 ? () => onChange(valeur - 1) : null,
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final l = c.maxWidth;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragStart: (d) =>
                              _vers(d.localPosition.dx, l),
                          onHorizontalDragUpdate: (d) =>
                              _vers(d.localPosition.dx, l),
                          onTapDown: (d) => _vers(d.localPosition.dx, l),
                          child: SizedBox(
                            height: 40.0,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: 0.0,
                                  right: 0.0,
                                  top: 12.0,
                                  height: 16.0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0E9DC),
                                      borderRadius: BorderRadius.circular(8.0),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0.0,
                                  top: 12.0,
                                  height: 16.0,
                                  width: l * valeur / 10.0,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFB42E),
                                      borderRadius: BorderRadius.circular(8.0),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: l * valeur / 10.0 - 20.0,
                                  top: 0.0,
                                  child: Container(
                                    width: 40.0,
                                    height: 40.0,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                            color: Color(0x4D3C2814),
                                            offset: Offset(0.0, 3.0),
                                            blurRadius: 8.0),
                                      ],
                                    ),
                                    child: Image.asset(
                                        capyImg(
                                            _visages[onbHumeurJauge(valeur)]!),
                                        width: 32.0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          onbBas('Continuer', onBouton),
        ],
      );
}

/// « Je prépare ton plan » : le pourcentage monte, les lignes se cochent.
class OnbPlan extends StatelessWidget {
  const OnbPlan({
    super.key,
    required this.h,
    required this.avancement,
    required this.lignes,
  });

  final double h;

  /// De 0 à 1.
  final double avancement;
  final List<String> lignes;

  static OnbPose pose(double h) => OnbPose.centre(h * 0.5 - 262.0, 0.95);

  /// Nombre de lignes cochées à [avancement].
  static int faites(double avancement, int lignes) =>
      (avancement * lignes).floor().clamp(0, lignes);

  @override
  Widget build(BuildContext context) {
    final pc = (avancement * 100).round();
    final n = faites(avancement, lignes.length);
    return Stack(
      children: [
        Positioned(
          left: 0.0,
          right: 0.0,
          top: h * 0.5 + 30.0,
          child: Text('$pc\u00a0%',
              textAlign: TextAlign.center,
              style: _blanc(44.0, FontWeight.w700, 1.15)),
        ),
        Positioned(
          left: 40.0,
          right: 40.0,
          top: h * 0.5 + 92.0,
          height: 14.0,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7.0),
            child: ColoredBox(
              color: const Color(0x33142828),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: avancement.clamp(0.0, 1.0),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: kCapyJaune,
                    borderRadius: BorderRadius.all(Radius.circular(7.0)),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 40.0,
          right: 30.0,
          top: h * 0.5 + 128.0,
          child: Column(
            children: [
              for (final (k, t) in lignes.indexed) ...[
                if (k > 0) const SizedBox(height: 11.0),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: k < n ? 1.0 : 0.4,
                  child: Row(
                    children: [
                      Container(
                        width: 24.0,
                        height: 24.0,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: k < n
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(9.0),
                        ),
                        child: k < n
                            ? const CapyPicto(CapyTrait.coche,
                                taille: 17.0,
                                couleur: Color(0xFF3F9F94),
                                epais: 4.0)
                            : null,
                      ),
                      const SizedBox(width: 11.0),
                      Expanded(
                          child: Text(t, style: _blanc(15.3, FontWeight.w600))),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// « Ton plan est prêt ! »
class OnbEncourage extends StatelessWidget {
  const OnbEncourage({super.key, required this.onBouton});

  final VoidCallback? onBouton;

  static OnbPose pose(double h) {
    final s = ((h - 566.0) / 290.0).clamp(0.42, 0.92);
    return OnbPose.centre(h - 114.0 - 308.0 * s * 0.966, s);
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          onbTitre('Ton plan est prêt\u00a0!', top: 92.0, taille: 29.0),
          Positioned(
            left: 20.0,
            right: 20.0,
            top: 146.0,
            child: _lignes(const [
              ('mission_likes', 'Aimer 5 affirmations'),
              ('mission_manifestations', 'Écrire ta première page'),
              ('mission_breathing', 'Respirer une minute par jour'),
              ('mission_widget', 'Installer le widget'),
            ]),
          ),
          onbBas('Je passe à l’action', onBouton),
        ],
      );
}

String onbDate(DateTime j) {
  const jours = [
    'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche', //
  ];
  const mois = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', //
    'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];
  return '${jours[j.weekday - 1]} ${j.day == 1 ? '1er' : j.day} '
      '${mois[j.month - 1]}';
}

/// « Tes affirmations, sur ton écran, tous les jours » : un téléphone et
/// trois notifications qui arrivent.
class OnbApercu extends StatefulWidget {
  const OnbApercu({
    super.key,
    required this.h,
    required this.titre,
    required this.onBouton,
  });

  final double h;
  final String titre;
  final VoidCallback? onBouton;

  static OnbPose pose(double h) =>
      OnbPose(256.0, math.min(h - 344.0, 478.0), 0.44);

  @override
  State<OnbApercu> createState() => _OnbApercuState();
}

class _OnbApercuState extends State<OnbApercu> {
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    for (final ms in const [400, 850, 1300]) {
      _timers.add(Timer(Duration(milliseconds: ms), () {
        PhilSons.joue('bulle', 0.25);
        PhilSons.vib(const [8]);
      }));
    }
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const vert = Color(0xFF17452F);
    final fond = LandscapeCatalog.loaded?.byId(kFreeLandscape).day.vignette;
    return Stack(
      children: [
        onbTitre(widget.titre, top: 84.0, taille: 24.0),
        Positioned(
          left: 85.0,
          top: 156.0,
          width: 220.0,
          height: math.min(410.0, widget.h - 306.0),
          child: Container(
            padding: const EdgeInsets.all(9.0),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1D18),
              borderRadius: BorderRadius.circular(42.0),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34.0),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF9FD8EE)),
                  if (fond != null) Image.asset(fond, fit: BoxFit.cover),
                  SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 26.0),
                        Text(onbDate(DateTime.now()),
                            textAlign: TextAlign.center,
                            style: capyTexte(12.5, FontWeight.w600, vert)),
                        Text('9:41',
                            textAlign: TextAlign.center,
                            style: capyTexte(
                                48.0, FontWeight.w700, vert, 52.0 / 48.0)),
                        for (final (k, t) in const [
                          'Je mérite de belles choses.',
                          'Je me parle avec douceur.',
                          'J’avance à mon rythme.',
                        ].indexed)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                                11.0, k == 0 ? 18.0 : 8.0, 11.0, 0.0),
                            child: CapyEntree.pop(
                              delai: Duration(milliseconds: 400 + k * 450),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10.0, vertical: 8.0),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.93),
                                  borderRadius: BorderRadius.circular(17.0),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 26.0,
                                      height: 26.0,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: kCapyJaune,
                                        borderRadius:
                                            BorderRadius.circular(8.0),
                                      ),
                                      child: Image.asset(
                                          capyImg('visage_content'),
                                          width: 21.0),
                                    ),
                                    const SizedBox(width: 8.0),
                                    Expanded(
                                      child: Text(t,
                                          style: capyTexte(12.0,
                                              FontWeight.w500, kCapyInk, 1.25)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        onbBas('Continuer', widget.onBouton),
      ],
    );
  }
}

/// « À partir d'aujourd'hui, je m'engage à » : quatre promesses et une
/// signature au doigt, qui n'est pas gardée.
class OnbPromesse extends StatefulWidget {
  const OnbPromesse({
    super.key,
    required this.titre,
    required this.promesses,
    required this.onSigne,
    required this.onBouton,
  });

  final String titre;
  final List<String> promesses;

  /// La signature est assez longue (une fois).
  final VoidCallback onSigne;
  final VoidCallback? onBouton;

  static const pose = OnbPose(284.0, 58.0, 0.36);

  @override
  State<OnbPromesse> createState() => _OnbPromesseState();
}

class _OnbPromesseState extends State<OnbPromesse> {
  final _traits = <List<Offset>>[];
  double _longueur = 0.0;
  bool _fete = false;

  bool get _signe => _longueur > 60.0;

  void _efface() {
    PhilSons.tap();
    setState(() {
      _traits.clear();
      _longueur = 0.0;
      _fete = false;
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned(
            left: 20.0,
            right: 104.0,
            top: 92.0,
            child: MediaQuery.withNoTextScaling(
              child: OnbEquilibre(widget.titre,
                  align: TextAlign.left,
                  style: capyH1.copyWith(
                      color: Colors.white,
                      fontSize: 22.0,
                      letterSpacing: -0.2)),
            ),
          ),
          Positioned(
            left: 20.0,
            right: 20.0,
            top: 166.0,
            child: Column(
              children: [
                for (final (k, t) in widget.promesses.indexed) ...[
                  if (k > 0) const SizedBox(height: 9.0),
                  CapyEntree(
                    delai: Duration(milliseconds: k * 70),
                    child: Row(
                      children: [
                        Container(
                          width: 27.0,
                          height: 27.0,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          child: const CapyPicto(CapyTrait.coche,
                              taille: 18.0,
                              couleur: Color(0xFF3F9F94),
                              epais: 4.0),
                        ),
                        const SizedBox(width: 11.0),
                        Expanded(
                            child:
                                Text(t, style: _blanc(15.8, FontWeight.w600))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 20.0,
            right: 20.0,
            top: 330.0,
            bottom: 126.0,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300.0),
                child: CapyCarte(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26.0),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned(
                          left: 28.0,
                          right: 28.0,
                          bottom: 42.0,
                          height: 2.0,
                          child: const ColoredBox(color: Color(0xFFECE5D8)),
                        ),
                        if (_traits.isEmpty)
                          Align(
                            alignment: const Alignment(0.0, -0.1),
                            child: Text('Signe avec ton doigt',
                                style: capyTexte(15.5, FontWeight.w500,
                                    const Color(0xFFB9B0A4))),
                          ),
                        Positioned(
                          left: 0.0,
                          right: 0.0,
                          bottom: 13.0,
                          child: Text('Ta signature n’est pas enregistrée',
                              textAlign: TextAlign.center,
                              style: capyTexte(12.0, FontWeight.w500,
                                  const Color(0xFFA79D90))),
                        ),
                        Semantics(
                          label: 'Signe avec ton doigt',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (d) =>
                                setState(() => _traits.add([d.localPosition])),
                            onPanUpdate: (d) => setState(() {
                              final t = _traits.last;
                              _longueur += (d.localPosition - t.last).distance;
                              t.add(d.localPosition);
                            }),
                            onPanEnd: (_) {
                              if (_signe && !_fete) {
                                _fete = true;
                                PhilSons.vib(const [10, 30, 20]);
                                widget.onSigne();
                              }
                            },
                            child:
                                CustomPaint(painter: _TraitsPainter(_traits)),
                          ),
                        ),
                        if (_signe)
                          Positioned(
                            right: 4.0,
                            top: 2.0,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _efface,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14.0, vertical: 10.0),
                                child: Text('Effacer',
                                    style: capyTexte(
                                            13.5, FontWeight.w500, kCapyGris)
                                        .copyWith(
                                            decoration:
                                                TextDecoration.underline)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          onbBas('Je m’engage', _signe ? widget.onBouton : null),
        ],
      );
}

class _TraitsPainter extends CustomPainter {
  _TraitsPainter(this.traits);

  final List<List<Offset>> traits;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF2B45D4);
    for (final t in traits) {
      if (t.length == 1) {
        canvas.drawPoints(ui.PointMode.points, t, p);
        continue;
      }
      final chemin = Path()..moveTo(t.first.dx, t.first.dy);
      for (final o in t.skip(1)) {
        chemin.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(chemin, p);
    }
  }

  @override
  bool shouldRepaint(_TraitsPainter old) => true;
}

/// Place de Phil' au-dessus d'un titre posé au milieu de l'écran, et haut
/// de ce titre (écrans « de bonnes pattes » et « je te préviens »).
({OnbPose pose, double milieu}) onbMilieu(double h) {
  final court = h < 760.0;
  final mi = h * 0.5 - (court ? 96.0 : 0.0);
  final s = court ? 0.56 : 0.9;
  return (pose: OnbPose.centre(mi - 14.0 - 308.0 * s * 0.97, s), milieu: mi);
}

/// « Tu es entre de bonnes pattes »
class OnbPreuve extends StatelessWidget {
  const OnbPreuve(
      {super.key,
      required this.h,
      required this.titre,
      required this.onBouton});

  final double h;
  final String titre;
  final VoidCallback? onBouton;

  @override
  Widget build(BuildContext context) {
    final mi = onbMilieu(h).milieu;
    return Stack(
      children: [
        onbTitre(titre, top: mi - 6.0),
        Positioned(
          left: 20.0,
          right: 20.0,
          top: mi + 74.0,
          child: _lignes(const [
            ('cat_general', 'Des affirmations choisies pour toi'),
            ('mission_practice', 'De petites missions chaque jour'),
            ('mission_likes', 'Phil’ qui grandit avec toi'),
          ]),
        ),
        onbBas('Continuer', onBouton),
      ],
    );
  }
}

/// « J'ai un cadeau pour toi » : on touche le cadeau, il s'ouvre sur
/// l'essai gratuit.
class OnbOffre extends StatefulWidget {
  const OnbOffre({
    super.key,
    required this.h,
    required this.cadeau,
    required this.onOuvert,
    required this.onBouton,
  });

  final double h;

  /// Ce que contient le cadeau (« 7 jours offerts »), d'après le store.
  final String cadeau;

  /// Le cadeau vient de s'ouvrir (feuilles).
  final VoidCallback onOuvert;
  final VoidCallback? onBouton;

  @override
  State<OnbOffre> createState() => _OnbOffreState();
}

class _OnbOffreState extends State<OnbOffre>
    with SingleTickerProviderStateMixin {
  final _cadeau = PhilController();
  late final _flotte = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);
  bool _touche = false;
  bool _ouvert = false;
  Timer? _t;

  void _ouvre() {
    if (_touche) return;
    _touche = true;
    _cadeau.geste('ouvre');
    PhilSons.joue('achat', 0.5);
    PhilSons.vib(const [20, 60, 90]);
    _t = Timer(const Duration(milliseconds: 480), () {
      if (!mounted) return;
      _flotte.stop();
      setState(() => _ouvert = true);
      widget.onOuvert();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _flotte.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.h;
    return Stack(
      children: [
        onbTitre('J’ai un cadeau pour toi', top: h * 0.11, taille: 29.0),
        Positioned(
          left: 65.0,
          top: h * 0.5 - 210.0,
          width: 260.0,
          height: 380.0,
          child: Semantics(
            button: true,
            label: 'Ouvrir le cadeau',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _ouvre,
              child: IgnorePointer(
                child: Phil(
                  controller: _cadeau,
                  fichier: 'effets',
                  planche: 'Cadeau',
                  label: 'Cadeau',
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 24.0,
          right: 24.0,
          top: h * 0.5 + 178.0,
          child: _ouvert
              ? Column(
                  children: [
                    CapyEntree.pop(
                      child: Text(widget.cadeau,
                          textAlign: TextAlign.center,
                          style: _blanc(27.0, FontWeight.w700, 1.2)),
                    ),
                    const SizedBox(height: 4.0),
                    CapyEntree.pop(
                      delai: const Duration(milliseconds: 100),
                      child: Text('Tout Phil’O, sans rien payer aujourd’hui.',
                          textAlign: TextAlign.center,
                          style: _blanc(15.5, FontWeight.w500, 1.42)),
                    ),
                  ],
                )
              : AnimatedBuilder(
                  animation: _flotte,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                        0.0, -6.0 * Curves.easeInOut.transform(_flotte.value)),
                    child: child,
                  ),
                  child: Text('Touche pour l’ouvrir',
                      textAlign: TextAlign.center,
                      style: _blanc(17.0, FontWeight.w600)),
                ),
        ),
        if (_ouvert)
          Positioned(
            left: 24.0,
            right: 24.0,
            bottom: 34.0,
            child: CapyEntree(
              style: CapyEntreeStyle.fondu,
              child: CapyBouton('Continuer', onTap: widget.onBouton),
            ),
          ),
      ],
    );
  }
}

/// « Je te préviens deux jours avant la fin » : les trois dates de l'essai.
class OnbRappel extends StatelessWidget {
  const OnbRappel({
    super.key,
    required this.h,
    required this.jours,
    required this.onBouton,
  });

  final double h;

  /// Durée de l'essai du store, en jours.
  final int jours;
  final VoidCallback? onBouton;

  @override
  Widget build(BuildContext context) {
    final mi = onbMilieu(h).milieu;
    final auj = DateTime.now();
    final etapes = [
      ('mission_likes', 'Aujourd’hui', 'Tout est ouvert, 0\u00a0€'),
      (
        'reglage_notifications',
        onbDate(auj.add(Duration(days: math.max(1, jours - 2)))),
        'Un petit rappel de Phil’',
      ),
      (
        'mission_theme',
        onbDate(auj.add(Duration(days: jours))),
        'L’abonnement commence, sauf si tu annules',
      ),
    ];
    return Stack(
      children: [
        onbTitre('Je te préviens deux jours avant la fin',
            top: mi - 6.0, taille: 24.0),
        Positioned(
          left: 20.0,
          right: 20.0,
          top: mi + 66.0,
          child: CapyCarte(
            padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 4.0),
            child: Stack(
              children: [
                Positioned(
                  left: 18.0,
                  top: 20.0,
                  bottom: 36.0,
                  width: 6.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3.0),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [kCapyJaune, kCapyJaune, Color(0xFFECE5D8)],
                        stops: [0.0, 0.7, 1.0],
                      ),
                    ),
                  ),
                ),
                Column(
                  children: [
                    for (final e in etapes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          children: [
                            Container(
                              width: 42.0,
                              height: 42.0,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1C9),
                                borderRadius: BorderRadius.circular(15.0),
                              ),
                              child: Image.asset(capyIcone(e.$1),
                                  width: 36.0, height: 36.0),
                            ),
                            const SizedBox(width: 14.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.$2,
                                      style: capyTexte(15.5, FontWeight.w700)),
                                  Text(e.$3,
                                      style: capyTexte(14.0, FontWeight.w500,
                                          kCapyGris, 1.3)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        onbBas('Continuer', onBouton),
      ],
    );
  }
}

/// L'accueil : Phil' se présente en quatre pages, puis « Commencer ».
class OnbBienvenue extends StatefulWidget {
  const OnbBienvenue({super.key, required this.onCommencer});

  final VoidCallback? onCommencer;

  @override
  State<OnbBienvenue> createState() => _OnbBienvenueState();
}

class _OnbBienvenueState extends State<OnbBienvenue> {
  static const _pages = [
    (
      'Coucou\u00a0! Moi, c’est Phil’.',
      'Prends soin de Phil’,\nil prendra soin de toi',
      'Quelques minutes par jour pour te sentir mieux, à deux.',
      'coucou',
    ),
    (
      'Lis, et tu grandis.',
      'De belles pensées,\nchaque jour',
      'Des affirmations choisies pour toi, à lire et à garder.',
      'mange',
    ),
    (
      'On respire ensemble\u00a0?',
      'Du calme, quand tu\nen as besoin',
      'Des exercices guidés, au rythme de ma respiration.',
      'caresse',
    ),
    (
      'On fait équipe\u00a0?',
      'Et moi, je grandis\navec toi',
      'Tes missions me rendent heureux, et m’offrent de jolies tenues.',
      'joie',
    ),
  ];

  final _phil = PhilController();
  int _i = 0;
  bool _arret = false;
  Timer? _auto;
  Timer? _geste;
  double _glisse = 0.0;

  @override
  void initState() {
    super.initState();
    _va(0);
    _auto = Timer.periodic(const Duration(milliseconds: 4800), (_) {
      if (mounted && !_arret) _va((_i + 1) % 4);
    });
  }

  void _va(int n) {
    setState(() => _i = n);
    _phil.tenue(n == 3
        ? const PhilTenue(chapeau: 'beret', cou: 'noeud', haut: 'mariniere')
        : PhilTenue.rien);
    _geste?.cancel();
    _geste = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _phil.geste(_pages[n].$4);
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _geste?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const vert = Color(0xFF43A566);
    final page = _pages[_i];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: const Color(0xFFAEE6F7),
        child: CapyCadre(
          builder: (context, m) {
            final h = m.utile;
            final hs = math.min(452.0, h - 360.0);
            final w = math.min(318.0, (hs - 60.0) * 0.8);
            final ph = w * 1.2222;
            return Stack(
              children: [
                Positioned(
                  left: 0.0,
                  top: m.haut + hs - 436.0,
                  width: 390.0,
                  height: 844.0,
                  child: Image.asset(_jardin, fit: BoxFit.fill),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: m.haut + hs + 20.0,
                  bottom: 0.0,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x0043A566), vert, vert],
                        stops: [0.0, 0.14, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 195.0 - w / 2,
                  top: m.haut + hs + 14.0 - ph * 0.966,
                  width: w,
                  height: ph,
                  child: Phil(
                      controller: _phil,
                      humeur: PhilHumeur.content,
                      label: 'Phil’'),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: m.haut + math.max(18.0, hs + 14.0 - ph * 0.90 - 34.0),
                  child: Center(
                    child: CapyEntree.pop(
                      key: ValueKey('b$_i'),
                      alignment: Alignment.bottomCenter,
                      child: CapyBulle(page.$1),
                    ),
                  ),
                ),
                Positioned(
                  left: 24.0,
                  right: 24.0,
                  top: m.haut + hs + 44.0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) => _glisse = 0.0,
                    onHorizontalDragUpdate: (d) => _glisse += d.delta.dx,
                    onHorizontalDragEnd: (_) {
                      if (_glisse.abs() > 40.0) {
                        _arret = true;
                        _va((_i + (_glisse < 0 ? 1 : 3)) % 4);
                      }
                    },
                    child: CapyEntree(
                      key: ValueKey('t$_i'),
                      style: CapyEntreeStyle.fondu,
                      child: Column(
                        children: [
                          Text(page.$2,
                              textAlign: TextAlign.center,
                              style: capyH1.copyWith(
                                  color: Colors.white, letterSpacing: -0.2)),
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(22.0, 9.0, 22.0, 0.0),
                            child: Text(page.$3,
                                textAlign: TextAlign.center,
                                style: capyP.copyWith(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  top: m.haut + h - 140.0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var k = 0; k < 4; k++)
                        Semantics(
                          button: true,
                          label: 'Page ${k + 1}',
                          selected: k == _i,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              PhilSons.tap();
                              _arret = true;
                              _va(k);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4.0, vertical: 10.0),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: k == _i ? 24.0 : 9.0,
                                height: 9.0,
                                decoration: BoxDecoration(
                                  color: Colors.white
                                      .withValues(alpha: k == _i ? 1.0 : 0.45),
                                  borderRadius: BorderRadius.circular(5.0),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 24.0,
                  right: 24.0,
                  bottom: m.bas + 44.0,
                  child: CapyBouton('Commencer', onTap: () {
                    _phil.geste('joie');
                    widget.onCommencer?.call();
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// L'entrée dans l'app : Phil' arrive en marchant dans son jardin et
/// souhaite la bienvenue.
class OnbEntree extends StatefulWidget {
  const OnbEntree({super.key, required this.prenom, required this.onFin});

  final String prenom;
  final VoidCallback onFin;

  @override
  State<OnbEntree> createState() => _OnbEntreeState();
}

class _OnbEntreeState extends State<OnbEntree>
    with SingleTickerProviderStateMixin {
  final _phil = PhilController();
  late final _marche = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));
  bool _arrive = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _marche.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _arrive = true);
      _timers.add(Timer(const Duration(milliseconds: 420), () {
        if (mounted) _phil.geste('coucou');
      }));
      _timers.add(Timer(const Duration(milliseconds: 2700), () {
        if (mounted) widget.onFin();
      }));
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _marche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prenom = widget.prenom.trim();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: const Color(0xFFAEE6F7),
        child: CapyCadre(
          builder: (context, m) {
            final y = m.haut + m.utile - 430.0;
            return Stack(
              children: [
                Positioned(
                  left: 0.0,
                  bottom: 0.0,
                  width: 390.0,
                  height: 844.0,
                  child: Image.asset(_jardin, fit: BoxFit.fill),
                ),
                Positioned(
                  left: 69.0,
                  top: y - 190.0,
                  width: 252.0,
                  height: 308.0,
                  child: AnimatedBuilder(
                    animation: _marche,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(-300.0 * (1.0 - _marche.value), 0.0),
                      child: child,
                    ),
                    child: Phil(
                      controller: _phil,
                      vue: _arrive ? PhilVue.face : PhilVue.cote,
                      humeur: _arrive ? PhilHumeur.content : PhilHumeur.marche,
                      label: 'Phil’',
                    ),
                  ),
                ),
                if (_arrive)
                  Positioned(
                    left: 0.0,
                    right: 0.0,
                    top: y - 212.0,
                    child: Center(
                      child: CapyEntree.pop(
                        delai: const Duration(milliseconds: 400),
                        alignment: Alignment.bottomCenter,
                        child: CapyBulle(
                          'Bienvenue chez moi'
                          '${prenom.isEmpty ? '' : ', $prenom'}\u00a0!',
                          taille: 18.0,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Feuilles par-dessus une étape (plan prêt, cadeau ouvert).
class OnbFeuilles extends StatelessWidget {
  const OnbFeuilles({super.key, required this.cle});

  final GlobalKey<CapyEffetsState> cle;

  @override
  Widget build(BuildContext context) => CapyEffets(key: cle);
}
