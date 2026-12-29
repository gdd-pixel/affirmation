import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'capy_sons.dart';

export 'capy_sons.dart';

/// Le kit de l'app capybara : couleurs, boutons en relief, bulles, feuilles
/// du bas, pop-ups. Tout vient de `docs/phil/app/prototype/style.css`, aux
/// mêmes mesures, pour un écran de 390 points de large ([CapyCadre]).

const kCapyInk = Color(0xFF40241C);
const kCapyGris = Color(0xFF7C7067);
const kCapyJaune = Color(0xFFFFCF5C);
const kCapyJauneOmbre = Color(0xFFDFA437);
const kCapyVert = Color(0xFF4FBF78);
const kCapyVertOmbre = Color(0xFF2F8F55);
const kCapyPapier = Color(0xFFFFFAF1);
const kCapyOmbreBlanc = Color(0xFFD9D6CF);
const kCapyVoile = Color(0x801E120C);

/// Courbes du prototype.
const kCapyRebond = Cubic(0.34, 1.56, 0.64, 1.0);
const kCapyGlisse = Cubic(0.2, 0.9, 0.3, 1.0);

String capyImg(String nom) => 'assets/images/capy/$nom.webp';
String capyIcone(String nom) => 'assets/images/capy/icones/$nom.webp';

/// Rubik, la police de toute l'app : la police variable du prototype,
/// embarquée (`assets/fonts/Rubik-VF.ttf`), donc identique et sans réseau.
/// Sans [interligne], la hauteur de ligne est celle de la police (1,185,
/// le « normal » du prototype), et non celle du thème Material.
TextStyle capyTexte(double taille, FontWeight graisse,
        [Color couleur = kCapyInk, double? interligne]) =>
    TextStyle(
      fontFamily: 'RubikCapy',
      fontSize: taille,
      fontWeight: graisse,
      fontVariations: [FontVariation('wght', graisse.value.toDouble())],
      color: couleur,
      height: interligne ?? 1.185,
      letterSpacing: 0.0,
      decoration: TextDecoration.none,
    );

TextStyle get capyH1 => capyTexte(27.0, FontWeight.w700, kCapyInk, 1.24);
TextStyle get capyH2 => capyTexte(20.0, FontWeight.w700, kCapyInk, 1.25);
TextStyle get capyP => capyTexte(15.5, FontWeight.w500, kCapyInk, 1.42);

/// Mesures de l'écran dans le repère du prototype : 390 de large.
@immutable
class CapyMesures {
  const CapyMesures(this.k, this.h, this.haut, this.bas);

  /// Points de l'appareil pour un point du prototype.
  final double k;

  /// Hauteur de l'écran, barre d'état et zone du bas comprises.
  final double h;

  /// Marges de l'appareil (barre d'état, zone du bas).
  final double haut, bas;

  /// Hauteur utile, comparable au « H » du prototype (844 sur sa maquette).
  double get utile => h - haut - bas;

  /// Écran court : le prototype a ses propres réglages sous 760.
  bool get petit => utile < 760.0;
}

/// Dessine son contenu dans un cadre de 390 points de large, agrandi ou
/// réduit à la largeur de l'appareil : comme le prototype, tout garde ses
/// proportions sur un petit ou un grand écran.
class CapyCadre extends StatelessWidget {
  const CapyCadre({super.key, required this.builder});

  final Widget Function(BuildContext context, CapyMesures m) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final media = MediaQuery.of(context);
      final k = c.maxWidth / 390.0;
      final h = c.maxHeight / k;
      final m =
          CapyMesures(k, h, media.padding.top / k, media.padding.bottom / k);
      // Toute la place offerte, même quand le parent laisse le choix de la
      // taille (un fondu entre deux écrans, par exemple) : sinon le cadre
      // resterait à 390 points au milieu d'un écran plus large.
      return SizedBox(
        width: c.maxWidth,
        height: c.maxHeight,
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: 390.0,
            height: h,
            child: MediaQuery(
              data: media.copyWith(
                size: Size(390.0, h),
                padding: media.padding / k,
                viewPadding: media.viewPadding / k,
                viewInsets: media.viewInsets / k,
                // Texte agrandi : jusqu'à +20 %, l'écran est dessiné au point.
                textScaler: media.textScaler.clamp(maxScaleFactor: 1.2),
              ),
              child: Builder(builder: (context) => builder(context, m)),
            ),
          ),
        ),
      );
    });
  }
}

/// Une bande de [hauteur] points du prototype, sur toute la largeur.
class CapyEchelle extends StatelessWidget {
  const CapyEchelle({super.key, required this.hauteur, required this.child});

  final double hauteur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final k = media.size.width / 390.0;
    return SizedBox(
      width: media.size.width,
      height: hauteur * k,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: 390.0,
          height: hauteur,
          child: MediaQuery(
            data: media.copyWith(
                textScaler: media.textScaler.clamp(maxScaleFactor: 1.2)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Surface en relief : elle s'enfonce de [creux] points en 80 ms.
class CapyRelief extends StatefulWidget {
  const CapyRelief({
    super.key,
    required this.child,
    required this.onTap,
    this.couleur = Colors.white,
    this.ombre = kCapyOmbreBlanc,
    this.rayon = 30.0,
    this.creux = 5.0,
    this.label,
    this.son = true,
    this.padding,
    this.width,
    this.height,
    this.minHeight,
    this.alignment,
    this.opacite = 1.0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color couleur;
  final Color? ombre;
  final double rayon;
  final double creux;
  final String? label;

  /// Son et vibration du toucher (à couper si l'action a les siens).
  final bool son;
  final EdgeInsetsGeometry? padding;
  final double? width, height, minHeight;
  final AlignmentGeometry? alignment;
  final double opacite;

  @override
  State<CapyRelief> createState() => _CapyReliefState();
}

class _CapyReliefState extends State<CapyRelief> {
  bool _bas = false;
  Timer? _remonte;

  @override
  void dispose() {
    _remonte?.cancel();
    super.dispose();
  }

  void _appuie(bool bas) {
    _remonte?.cancel();
    if (bas) {
      setState(() => _bas = true);
    } else {
      // Un toucher bref laisse le temps de voir le bouton s'enfoncer.
      _remonte = Timer(const Duration(milliseconds: 90), () {
        if (mounted) setState(() => _bas = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final actif = widget.onTap != null;
    final ombre = widget.ombre;
    final dy = _bas && ombre != null ? widget.creux : 0.0;
    return Semantics(
      button: true,
      enabled: actif,
      label: widget.label,
      excludeSemantics: widget.label != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: actif ? (_) => _appuie(true) : null,
        onTapUp: actif ? (_) => _appuie(false) : null,
        onTapCancel: actif ? () => _appuie(false) : null,
        onTap: actif
            ? () {
                if (widget.son) PhilSons.tap();
                widget.onTap!();
              }
            : null,
        child: Opacity(
          opacity: widget.opacite,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            transform: Matrix4.translationValues(0.0, dy, 0.0),
            width: widget.width,
            height: widget.height,
            constraints: widget.minHeight == null
                ? null
                : BoxConstraints(minHeight: widget.minHeight!),
            padding: widget.padding,
            alignment: widget.alignment,
            decoration: BoxDecoration(
              color: widget.couleur,
              borderRadius: BorderRadius.circular(widget.rayon),
              boxShadow: ombre == null
                  ? null
                  : [
                      BoxShadow(
                          color: ombre, offset: Offset(0.0, widget.creux - dy)),
                    ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

enum CapyBoutonStyle { jaune, blanc, vert }

/// Le grand bouton : 342 × 60, arrondi 30, texte 17,5 gras.
class CapyBouton extends StatelessWidget {
  const CapyBouton(
    this.texte, {
    super.key,
    required this.onTap,
    this.style = CapyBoutonStyle.jaune,
    this.width = double.infinity,
    this.height = 60.0,
    this.enfant,
    this.son = true,
  });

  final String texte;
  final VoidCallback? onTap;
  final CapyBoutonStyle style;
  final double? width;
  final double height;

  /// Remplace le texte (prix avec une pièce, par exemple).
  final Widget? enfant;
  final bool son;

  @override
  Widget build(BuildContext context) {
    final actif = onTap != null;
    final (fond, ombre, encre) = switch (style) {
      CapyBoutonStyle.jaune => (kCapyJaune, kCapyJauneOmbre, kCapyInk),
      CapyBoutonStyle.blanc => (Colors.white, kCapyOmbreBlanc, kCapyInk),
      CapyBoutonStyle.vert => (kCapyVert, kCapyVertOmbre, Colors.white),
    };
    return CapyRelief(
      onTap: onTap,
      label: texte,
      son: son,
      width: width,
      height: height,
      alignment: Alignment.center,
      couleur: actif ? fond : Colors.white.withValues(alpha: 0.4),
      ombre: actif ? ombre : null,
      child: enfant ??
          Text(
            texte,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: capyTexte(17.5, FontWeight.w700,
                actif ? encre : kCapyInk.withValues(alpha: 0.5)),
          ),
    );
  }
}

/// Lien souligné sous un bouton.
class CapyLien extends StatelessWidget {
  const CapyLien(this.texte, {super.key, required this.onTap, this.couleur});

  final String texte;
  final VoidCallback? onTap;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    final c = couleur ?? kCapyInk;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                PhilSons.tap();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
          child: Text(
            texte,
            textAlign: TextAlign.center,
            style: capyTexte(15.0, FontWeight.w500, c).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: c,
            ),
          ),
        ),
      ),
    );
  }
}

enum CapyTrait { ferme, retour, suite, coche, plus, pause, joue }

/// Les petits pictogrammes tracés du prototype (`I` dans `core.js`).
class CapyPicto extends StatelessWidget {
  const CapyPicto(this.trait,
      {super.key, this.taille = 24.0, this.couleur = kCapyInk, this.epais});

  final CapyTrait trait;
  final double taille;
  final Color couleur;
  final double? epais;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(taille), painter: _PictoPainter(trait, couleur, epais));
}

class _PictoPainter extends CustomPainter {
  _PictoPainter(this.trait, this.couleur, this.epais);

  final CapyTrait trait;
  final Color couleur;
  final double? epais;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24.0);
    final p = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = epais ??
          switch (trait) {
            CapyTrait.coche || CapyTrait.plus => 3.6,
            CapyTrait.pause => 4.0,
            CapyTrait.joue => 2.5,
            _ => 3.4,
          };
    final path = Path();
    switch (trait) {
      case CapyTrait.ferme:
        path
          ..moveTo(6, 6)
          ..lineTo(18, 18)
          ..moveTo(18, 6)
          ..lineTo(6, 18);
      case CapyTrait.retour:
        path
          ..moveTo(15, 5)
          ..lineTo(8, 12)
          ..lineTo(15, 19);
      case CapyTrait.suite:
        path
          ..moveTo(9, 5)
          ..lineTo(16, 12)
          ..lineTo(9, 19);
      case CapyTrait.coche:
        path
          ..moveTo(5, 12.5)
          ..lineTo(10, 17.5)
          ..lineTo(19, 7);
      case CapyTrait.plus:
        path
          ..moveTo(12, 5)
          ..lineTo(12, 19)
          ..moveTo(5, 12)
          ..lineTo(19, 12);
      case CapyTrait.pause:
        path
          ..moveTo(8, 6)
          ..lineTo(8, 18)
          ..moveTo(16, 6)
          ..lineTo(16, 18);
      case CapyTrait.joue:
        path
          ..moveTo(8, 5.5)
          ..lineTo(18.5, 12)
          ..lineTo(8, 18.5)
          ..close();
        canvas.drawPath(path, Paint()..color = couleur);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_PictoPainter old) =>
      old.trait != trait || old.couleur != couleur || old.epais != epais;
}

/// La flèche grise au bout d'une ligne (`.fl` : 22, opacité 0,45).
class CapySuite extends StatelessWidget {
  const CapySuite({super.key});

  @override
  Widget build(BuildContext context) => const Opacity(
      opacity: 0.45, child: CapyPicto(CapyTrait.suite, taille: 22.0));
}

/// Bouton carré arrondi (fermer, retour) : 48, arrondi 17.
class CapyRond extends StatelessWidget {
  const CapyRond(this.trait,
      {super.key, required this.onTap, required this.label, this.enfant});

  final CapyTrait trait;
  final VoidCallback? onTap;
  final String label;
  final Widget? enfant;

  @override
  Widget build(BuildContext context) => CapyRelief(
        onTap: onTap,
        label: label,
        width: 48.0,
        height: 48.0,
        rayon: 17.0,
        creux: 4.0,
        alignment: Alignment.center,
        child: enfant ?? CapyPicto(trait),
      );
}

/// Carré incliné d'une icône (missions, réglages) : 48, arrondi 15.
class CapyTuile extends StatelessWidget {
  const CapyTuile(this.image,
      {super.key, this.taille = 48.0, this.fond = const Color(0xFFCFE6EE)});

  final String image;
  final double taille;
  final Color fond;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -5.0 * math.pi / 180.0,
        child: Container(
          width: taille,
          height: taille,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: fond, borderRadius: BorderRadius.circular(15.0)),
          child: Image.asset(image,
              width: taille - 4.0,
              height: taille - 4.0,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium),
        ),
      );
}

/// Ligne blanche en relief : icône, texte, puis ce qu'on veut à droite.
class CapyLigne extends StatelessWidget {
  const CapyLigne({
    super.key,
    required this.onTap,
    this.avant,
    required this.titre,
    this.sous,
    this.apres = const [],
    this.minHeight = 66.0,
    this.active = false,
    this.opacite = 1.0,
    this.taille = 15.8,
    this.label,
    this.gap = 12.0,
    this.padding = const EdgeInsets.fromLTRB(11.0, 7.0, 12.0, 9.0),
    this.uneLigne = false,
    this.couleur,
    this.ombre,
    this.creux = 4.0,
    this.couleurSous = kCapyGris,
    this.son = true,
  });

  final VoidCallback? onTap;
  final Widget? avant;
  final String titre;
  final String? sous;
  final List<Widget> apres;
  final double minHeight;
  final bool active;
  final double opacite;
  final double taille;
  final String? label;
  final double gap;
  final EdgeInsets padding;

  /// Titre sur une seule ligne, réduit s'il le faut.
  final bool uneLigne;

  /// Fond et relief d'une ligne de couleur (« Débloque… » en jaune).
  final Color? couleur, ombre;
  final double creux;
  final Color couleurSous;

  /// Son et vibration du toucher (à couper si l'action a les siens).
  final bool son;

  @override
  Widget build(BuildContext context) {
    return CapyRelief(
      onTap: onTap,
      label: label,
      son: son,
      rayon: 25.0,
      creux: creux,
      minHeight: minHeight,
      opacite: opacite,
      couleur: couleur ?? (active ? const Color(0xFFFFF1C9) : Colors.white),
      ombre:
          ombre ?? (active ? const Color(0xFFE6B84F) : const Color(0xFFD5D2CA)),
      padding: padding,
      child: Row(
        children: [
          if (avant != null) ...[avant!, SizedBox(width: gap)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (uneLigne)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(titre,
                        maxLines: 1,
                        style:
                            capyTexte(taille, FontWeight.w600, kCapyInk, 1.2)),
                  )
                else
                  Text(titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: capyTexte(taille, FontWeight.w600, kCapyInk, 1.2)),
                if (sous != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2.0),
                    child: Text(sous!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            capyTexte(13.0, FontWeight.w500, couleurSous, 1.2)),
                  ),
              ],
            ),
          ),
          for (final w in apres) ...[SizedBox(width: gap), w],
        ],
      ),
    );
  }
}

enum CapyQueue { bas, gauche, haut, aucune }

/// Bulle blanche de Phil' : arrondi 20, texte 15,5 demi-gras, pointe de 10.
class CapyBulle extends StatelessWidget {
  const CapyBulle(
    this.texte, {
    super.key,
    this.maxWidth = 270.0,
    this.queue = CapyQueue.bas,
    this.taille = 15.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 17.0, vertical: 11.0),
    this.sous,
  });

  final String texte;
  final double maxWidth;
  final CapyQueue queue;
  final double taille;
  final EdgeInsets padding;

  /// Petite ligne grise sous le texte (« Touche pour continuer »).
  final String? sous;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: CustomPaint(
        painter: _BullePainter(queue),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  texte,
                  textAlign: TextAlign.center,
                  textWidthBasis: TextWidthBasis.longestLine,
                  style: capyTexte(taille, FontWeight.w600, kCapyInk, 1.3),
                ),
                if (sous != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 5.0),
                    child: Text(sous!,
                        textAlign: TextAlign.center,
                        style: capyTexte(12.5, FontWeight.w500, kCapyGris)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BullePainter extends CustomPainter {
  _BullePainter(this.queue);

  final CapyQueue queue;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(20.0));
    canvas.drawRRect(r.shift(const Offset(0.0, 4.0)),
        Paint()..color = const Color(0x1A281E14));
    final blanc = Paint()..color = Colors.white;
    canvas.drawRRect(r, blanc);
    final p = Path();
    switch (queue) {
      case CapyQueue.bas:
        final x = size.width / 2.0;
        p
          ..moveTo(x - 10.0, size.height - 1.0)
          ..lineTo(x + 10.0, size.height - 1.0)
          ..lineTo(x, size.height + 9.0)
          ..close();
      case CapyQueue.haut:
        final x = size.width / 2.0;
        p
          ..moveTo(x - 10.0, 1.0)
          ..lineTo(x + 10.0, 1.0)
          ..lineTo(x, -9.0)
          ..close();
      case CapyQueue.gauche:
        final y = size.height / 2.0;
        p
          ..moveTo(1.0, y - 9.0)
          ..lineTo(1.0, y + 9.0)
          ..lineTo(-9.0, y)
          ..close();
      case CapyQueue.aucune:
        return;
    }
    canvas.drawPath(p, blanc);
  }

  @override
  bool shouldRepaint(_BullePainter old) => old.queue != queue;
}

enum CapyEntreeStyle { pop, monte, fondu }

/// Arrivée d'un élément : `pop` (rebond), `monte` (22 points) ou `fondu`.
/// Avec « Réduire les animations » : un simple fondu.
class CapyEntree extends StatefulWidget {
  const CapyEntree({
    super.key,
    required this.child,
    this.style = CapyEntreeStyle.monte,
    this.delai = Duration.zero,
    this.alignment = Alignment.center,
  });

  const CapyEntree.pop({
    super.key,
    required this.child,
    this.delai = Duration.zero,
    this.alignment = Alignment.center,
  }) : style = CapyEntreeStyle.pop;

  final Widget child;
  final CapyEntreeStyle style;
  final Duration delai;
  final Alignment alignment;

  @override
  State<CapyEntree> createState() => _CapyEntreeState();
}

class _CapyEntreeState extends State<CapyEntree>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(
        milliseconds: switch (widget.style) {
      CapyEntreeStyle.pop => 420,
      CapyEntreeStyle.monte => 500,
      CapyEntreeStyle.fondu => 350,
    }),
  );
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (widget.delai == Duration.zero) {
      _c.forward();
    } else {
      _t = Timer(widget.delai, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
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
        final t = _c.value;
        if (calme || widget.style == CapyEntreeStyle.fondu) {
          return Opacity(opacity: t, child: child);
        }
        if (widget.style == CapyEntreeStyle.pop) {
          return Opacity(
            opacity: (t / 0.6).clamp(0.0, 1.0),
            child: Transform.scale(
              scale: 0.6 + 0.4 * kCapyRebond.transform(t),
              alignment: widget.alignment,
              child: child,
            ),
          );
        }
        final e = kCapyGlisse.transform(t);
        return Opacity(
          opacity: e.clamp(0.0, 1.0),
          child: Transform.translate(
              offset: Offset(0.0, 22.0 * (1.0 - e)), child: child),
        );
      },
    );
  }
}

/// Feuille du bas ou pop-up : voile sombre, contenu dans le cadre de 390.
class _CapyCouche<T> extends PopupRoute<T> {
  _CapyCouche({
    required this.contenu,
    required this.feuille,
    this.fermable = true,
    this.voile = kCapyVoile,
  });

  final WidgetBuilder contenu;
  final bool feuille;
  final bool fermable;
  final Color voile;

  @override
  Color? get barrierColor => voile;
  @override
  bool get barrierDismissible => fermable;
  @override
  String? get barrierLabel => 'Fermer';
  @override
  Duration get transitionDuration =>
      Duration(milliseconds: feuille ? 420 : 400);
  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: feuille ? 240 : 180);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return CapyCadre(
      builder: (context, m) {
        final clavier = MediaQuery.viewInsetsOf(context).bottom;
        final child = Builder(builder: contenu);
        if (!feuille) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
                24.0, m.haut + 12.0, 24.0, math.max(m.bas, clavier) + 12.0),
            child: Center(
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32.0),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22.0, 26.0, 22.0, 26.0),
                  child: child,
                ),
              ),
            ),
          );
        }
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: (m.h - clavier) * 0.92),
            child: Padding(
              padding: EdgeInsets.only(bottom: clavier),
              child: Material(
                color: kCapyPapier,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(34.0)),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: 390.0,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                        24.0, 16.0, 24.0, 28.0 + (clavier > 0 ? 0.0 : m.bas)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 44.0,
                            height: 5.0,
                            margin: const EdgeInsets.only(bottom: 14.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCD3C4),
                              borderRadius: BorderRadius.circular(3.0),
                            ),
                          ),
                        ),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    if (feuille) {
      return SlideTransition(
        position: Tween(begin: const Offset(0.0, 1.05), end: Offset.zero)
            .animate(CurvedAnimation(
                parent: animation,
                curve: kCapyGlisse,
                reverseCurve: Curves.easeOut)),
        child: child,
      );
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final sort = animation.status == AnimationStatus.reverse;
        final t = animation.value;
        return Opacity(
          opacity: sort ? t : (t / 0.6).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: sort ? 0.9 + 0.1 * t : 0.6 + 0.4 * kCapyRebond.transform(t),
            child: child,
          ),
        );
      },
    );
  }
}

/// Feuille du bas (papier crème, arrondi 34, poignée). Le contenu ferme
/// avec `Navigator.pop(context, valeur)`.
Future<T?> showCapyFeuille<T>(BuildContext context,
    {required WidgetBuilder builder, bool fermable = true}) {
  PhilSons.joue('pop', 0.3);
  return Navigator.of(context, rootNavigator: true).push<T>(
      _CapyCouche<T>(contenu: builder, feuille: true, fermable: fermable));
}

/// Pop-up centrée (blanche, arrondi 32), avec rebond.
Future<T?> showCapyBoite<T>(BuildContext context,
    {required WidgetBuilder builder, bool fermable = true}) {
  PhilSons.joue('pop', 0.35);
  return Navigator.of(context, rootNavigator: true).push<T>(
      _CapyCouche<T>(contenu: builder, feuille: false, fermable: fermable));
}

/// Question à deux réponses. Renvoie vrai pour [oui].
Future<bool> capyDemande(
  BuildContext context, {
  required String titre,
  required String texte,
  required String oui,
  required String non,
  CapyBoutonStyle style = CapyBoutonStyle.jaune,
  String? image,
}) async =>
    await capyQuestion(context,
        titre: titre,
        texte: texte,
        oui: oui,
        non: non,
        style: style,
        image: image) ??
    false;

/// La même question, en distinguant la pop-up fermée sans répondre (null)
/// de la réponse [non] (faux).
Future<bool?> capyQuestion(
  BuildContext context, {
  required String titre,
  required String texte,
  required String oui,
  required String non,
  CapyBoutonStyle style = CapyBoutonStyle.jaune,

  /// Une image au-dessus du titre (la tête de Phil', par exemple).
  String? image,
}) {
  return showCapyBoite<bool>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (image != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: ExcludeSemantics(
                child: Image.asset(image, width: 96.0, height: 96.0)),
          ),
        Text(titre,
            textAlign: TextAlign.center,
            style: capyTexte(21.0, FontWeight.w700, kCapyInk, 1.25)),
        Padding(
          padding: const EdgeInsets.only(top: 10.0, bottom: 22.0),
          child: Text(texte,
              textAlign: TextAlign.center,
              style: capyP.copyWith(color: kCapyGris)),
        ),
        CapyBouton(oui,
            style: style, onTap: () => Navigator.of(context).pop(true)),
        const SizedBox(height: 14.0),
        CapyLien(non, onTap: () => Navigator.of(context).pop(false)),
      ],
    ),
  );
}

OverlayEntry? _toast;

/// Petit message en haut de l'écran, 2,6 s.
void capyToast(BuildContext context, String texte, {Widget? icone}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _toast?.remove();
  late final OverlayEntry entree;
  entree = OverlayEntry(
    builder: (context) => _Toast(
      texte: texte,
      icone: icone,
      fini: () {
        if (_toast == entree) {
          entree.remove();
          _toast = null;
        }
      },
    ),
  );
  _toast = entree;
  overlay.insert(entree);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.texte, this.icone, required this.fini});

  final String texte;
  final Widget? icone;
  final VoidCallback fini;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..forward().whenComplete(widget.fini);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final k = media.size.width / 390.0;
    return Positioned(
      left: 0.0,
      right: 0.0,
      top: media.padding.top + 20.0 * k,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = _c.value;
            final double dy;
            var o = 1.0;
            if (t < 0.12) {
              dy = -90.0 + 96.0 * Curves.easeOut.transform(t / 0.12);
            } else if (t < 0.18) {
              dy = 6.0 * (1.0 - (t - 0.12) / 0.06);
            } else if (t < 0.86) {
              dy = 0.0;
            } else {
              final u = Curves.easeIn.transform((t - 0.86) / 0.14);
              dy = -90.0 * u;
              o = 1.0 - u;
            }
            return Opacity(
              opacity: o,
              child: Transform.translate(
                  offset: Offset(0.0, dy * k), child: child),
            );
          },
          child: Center(
            child: Transform.scale(
              scale: k,
              alignment: Alignment.topCenter,
              child: Semantics(
                liveRegion: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12.0, 11.0, 18.0, 11.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22.0),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x24281E14), offset: Offset(0.0, 6.0)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icone != null) ...[
                          SizedBox.square(dimension: 30.0, child: widget.icone),
                          const SizedBox(width: 9.0),
                        ] else
                          const SizedBox(width: 6.0),
                        Flexible(
                          child: Text(widget.texte,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: capyTexte(14.5, FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrée d'un écran par la droite (`ent-d`), par le bas (`ent-b`) ou en
/// fondu (`ent-f`), aux durées du prototype.
enum CapyVenue { droite, bas, fondu }

Route<T> capyRoute<T>(WidgetBuilder builder,
    {CapyVenue venue = CapyVenue.droite, bool opaque = true}) {
  return PageRouteBuilder<T>(
    opaque: opaque,
    transitionDuration: Duration(
        milliseconds: switch (venue) {
      CapyVenue.droite => 360,
      CapyVenue.bas => 420,
      CapyVenue.fondu => 300,
    }),
    reverseTransitionDuration: Duration(
        milliseconds: switch (venue) {
      CapyVenue.droite => 340,
      CapyVenue.bas => 300,
      CapyVenue.fondu => 260,
    }),
    pageBuilder: (context, _, __) => builder(context),
    transitionsBuilder: (context, animation, _, child) {
      if (venue == CapyVenue.fondu || MediaQuery.disableAnimationsOf(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      final debut = venue == CapyVenue.droite
          ? const Offset(1.0, 0.0)
          : const Offset(0.0, 1.0);
      return SlideTransition(
        position: Tween(begin: debut, end: Offset.zero).animate(CurvedAnimation(
          parent: animation,
          curve: venue == CapyVenue.droite
              ? const Cubic(0.2, 0.85, 0.3, 1.0)
              : kCapyGlisse,
          reverseCurve: venue == CapyVenue.droite
              ? const Cubic(0.4, 0.1, 0.6, 1.0).flipped
              : Curves.easeIn.flipped,
        )),
        child: child,
      );
    },
  );
}

/// La couronne de Premium (`I.couronne`).
class CapyCouronne extends StatelessWidget {
  const CapyCouronne({super.key, this.taille = 18.0});

  final double taille;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(taille), painter: const _CouronnePainter());
}

class _CouronnePainter extends CustomPainter {
  const _CouronnePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24.0;
    final p = Path()
      ..moveTo(4, 18)
      ..lineTo(3, 7)
      ..lineTo(8.5, 11)
      ..lineTo(12, 5)
      ..lineTo(15.5, 11)
      ..lineTo(21, 7)
      ..lineTo(20, 18)
      ..close();
    canvas
      ..save()
      ..scale(k)
      ..drawPath(p, Paint()..color = const Color(0xFFFFC53D))
      ..drawPath(
          p,
          Paint()
            ..color = const Color(0xFF8A5A12)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeJoin = StrokeJoin.round)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
