import '/components/phil_style.dart';
import '/custom_code/phil_haptics.dart';
import '/custom_code/widget_status.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Barre de navigation de la page principale : Accueil, Affirmations,
/// Catégories, Je manifeste, Widgets (iPhone seulement, voir
/// [hasHomeWidget]).
class PhilNavBar extends StatelessWidget {
  const PhilNavBar({
    super.key,
    required this.onHome,
    required this.onAffirmations,
    required this.onCategories,
    required this.onManifest,
    required this.onWidgets,
    this.selected,
    this.labelColor,
  });

  /// Couleur des icônes et libellés inactifs (par défaut gris).
  final Color? labelColor;

  /// Onglet affiché (bouton et libellé en rose).
  final PhilNavDestination? selected;

  final VoidCallback onHome;
  final VoidCallback onAffirmations;
  final VoidCallback onCategories;
  final VoidCallback onManifest;
  final VoidCallback onWidgets;

  /// Hauteur des icônes.
  static const double buttonSize = 32.0;

  /// Marge de côté de la barre. La barre est découpée en colonnes de même
  /// largeur (une par onglet) : le bouton profil, en haut, utilise la même
  /// grille pour être aligné sur le dernier onglet.
  static const double horizontalPadding = 4.0;
  static int get columns => hasHomeWidget ? 5 : 4;

  @override
  Widget build(BuildContext context) {
    _NavItem item(
            PhilNavDestination destination, String label, VoidCallback onTap) =>
        _NavItem(
          destination: destination,
          label: label,
          onTap: onTap,
          selected: destination == selected,
          labelColor: labelColor,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final navItem in [
            item(PhilNavDestination.home, 'Accueil', onHome),
            item(PhilNavDestination.affirmations, 'Affirmations',
                onAffirmations),
            item(PhilNavDestination.categories, 'Catégories', onCategories),
            item(PhilNavDestination.manifest, 'Je manifeste', onManifest),
            if (hasHomeWidget)
              item(PhilNavDestination.widgets, 'Widgets', onWidgets),
          ])
            Expanded(child: Center(child: navItem)),
        ],
      ),
    );
  }
}

enum PhilNavDestination { home, affirmations, categories, manifest, widgets }

/// Icône d'un onglet. À plat dans la barre ; [round] la pose dans un bouton
/// rond blanc (introduction de la première visite).
class PhilNavButton extends StatelessWidget {
  const PhilNavButton({
    super.key,
    required this.destination,
    this.size = PhilNavBar.buttonSize,
    this.selected = false,
    this.color,
    this.round = false,
  });

  final PhilNavDestination destination;
  final double size;

  /// Onglet affiché : icône en rose.
  final bool selected;

  /// Couleur de l'icône inactive (par défaut gris).
  final Color? color;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final color = selected
        ? theme.action
        : this.color ?? (round ? theme.secondary : kPhilInactive);
    // Taille de l'icône seule : à plat elle occupe tout le bouton.
    final iconSize = round ? size * 0.62 : size;
    final scale = iconSize / 32.0;
    final Widget icon = switch (destination) {
      PhilNavDestination.home =>
        Icon(Icons.home_rounded, color: color, size: 36.0 * scale),
      PhilNavDestination.affirmations =>
        Transform.scale(scale: scale * 1.2, child: _CardsIcon(color: color)),
      PhilNavDestination.categories =>
        Transform.scale(scale: scale * 1.15, child: _GridIcon(color: color)),
      PhilNavDestination.manifest => CustomPaint(
          size: Size.square(29.0 * scale),
          painter: _ManifestIconPainter(color),
        ),
      PhilNavDestination.widgets =>
        _FlatPhoneIcon(color: color, height: 30.0 * scale),
    };
    final sized = SizedBox.square(
      dimension: iconSize,
      child: Center(child: icon),
    );
    return round ? NavRoundButton(size: size, child: sized) : sized;
  }
}

/// Bouton rond blanc à ombre rose (bouton profil, introduction).
class NavRoundButton extends StatelessWidget {
  const NavRoundButton({
    super.key,
    required this.size,
    required this.child,
  });

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: philCardShadow(offset: size * 0.07),
      ),
      child: Center(child: child),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.labelColor,
  });

  final PhilNavDestination destination;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        // Léger retour au changement d'onglet (pas sur l'onglet déjà affiché).
        if (!selected) {
          PhilHaptics.selectionClick();
        }
        onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PhilNavButton(
            destination: destination,
            selected: selected,
            color: labelColor,
          ),
          const SizedBox(height: 5.0),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: GoogleFonts.poppins(
                color: selected ? theme.action : labelColor ?? kPhilInactive,
                fontSize: 11.0,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icône « Je manifeste » : carré arrondi ouvert en haut à droite, d'où
/// sort un crayon en diagonale.
class _ManifestIconPainter extends CustomPainter {
  const _ManifestIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.09;

    // Carré : tracé au milieu du trait, ouvert dans le coin haut droit.
    const left = 0.065, top = 0.205, right = 0.795, bottom = 0.905;
    const r = 0.13;
    final square = Path()
      ..moveTo(0.45 * s, top * s)
      ..lineTo((left + r) * s, top * s)
      ..arcToPoint(Offset(left * s, (top + r) * s),
          radius: Radius.circular(r * s), clockwise: false)
      ..lineTo(left * s, (bottom - r) * s)
      ..arcToPoint(Offset((left + r) * s, bottom * s),
          radius: Radius.circular(r * s), clockwise: false)
      ..lineTo((right - r) * s, bottom * s)
      ..arcToPoint(Offset(right * s, (bottom - r) * s),
          radius: Radius.circular(r * s), clockwise: false)
      ..lineTo(right * s, 0.52 * s);
    canvas.drawPath(
      square,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Crayon : repère local avec x le long du crayon (0 = pointe).
    const tip = Offset(0.26, 0.74);
    const end = Offset(0.98, 0.03);
    final axis = (end - tip) * s;
    final length = axis.distance;
    final half = s * 0.095;
    canvas.save();
    canvas.translate(tip.dx * s, tip.dy * s);
    canvas.rotate(axis.direction);

    final fill = Paint()..color = color;
    final white = Paint()..color = Colors.white;
    final cone = length * 0.25;

    // Pointe : triangle marron, bois blanc à l'intérieur, mine marron.
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(cone, -half)
        ..lineTo(cone, half)
        ..close(),
      fill,
    );
    final inset = stroke * 0.55;
    canvas.drawPath(
      Path()
        ..moveTo(length * 0.08, 0)
        ..lineTo(cone - inset * 0.3, -half + inset)
        ..lineTo(cone - inset * 0.3, half - inset)
        ..close(),
      white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(length * 0.08, 0)
        ..lineTo(length * 0.13, -half * 0.22)
        ..lineTo(length * 0.13, half * 0.22)
        ..close(),
      fill,
    );

    // Corps, trait blanc, gomme arrondie.
    canvas.drawRect(
        Rect.fromLTRB(cone - 0.5, -half, length * 0.82, half), fill);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(length * 0.86, -half, length, half),
        topRight: Radius.circular(half * 0.7),
        bottomRight: Radius.circular(half * 0.7),
      ),
      fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ManifestIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Deux cartes d'affirmations superposées, la seconde inclinée.
class _CardsIcon extends StatelessWidget {
  const _CardsIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    // La carte de devant a un liseré blanc qui la détache de l'autre.
    Widget card(Color outline) => Container(
          width: 15.0,
          height: 21.0,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.0),
            border: Border.all(color: outline, width: 1.6),
          ),
        );
    return SizedBox(
      width: 26.0,
      height: 26.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-3.5, 0.0),
            child: Transform.rotate(angle: -0.18, child: card(color)),
          ),
          Transform.translate(
            offset: const Offset(4.0, 1.5),
            child: Transform.rotate(angle: 0.12, child: card(Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// Quatre carrés pleins aux coins arrondis.
class _GridIcon extends StatelessWidget {
  const _GridIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget square() => Container(
          width: 11.0,
          height: 11.0,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.5),
          ),
        );
    Widget row() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [square(), const SizedBox(width: 3.0), square()],
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [row(), const SizedBox(height: 3.0), row()],
    );
  }
}

/// Téléphone en écran verrouillé : « 13:00 » et un widget plein.
class _FlatPhoneIcon extends StatelessWidget {
  const _FlatPhoneIcon({required this.color, required this.height});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final width = height * 0.82;
    final stroke = height * 0.08;
    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.fromLTRB(width * 0.12, height * 0.1, width * 0.12, 0),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: stroke),
        borderRadius: BorderRadius.circular(width * 0.24),
      ),
      child: Column(
        children: [
          Container(
            width: width * 0.22,
            height: stroke * 0.8,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(100.0),
            ),
          ),
          SizedBox(height: height * 0.04),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '13:00',
              style: GoogleFonts.poppins(
                color: color,
                fontSize: height * 0.2,
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
          ),
          SizedBox(height: height * 0.05),
          Container(
            width: double.infinity,
            height: height * 0.2,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(width * 0.06),
            ),
          ),
        ],
      ),
    );
  }
}
