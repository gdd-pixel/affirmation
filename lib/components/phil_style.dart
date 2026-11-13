import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Style commun des pages (charte 2026, maquette « Catégories ») : fond rose
/// très pâle, titres en majuscules très gras, cartes blanches avec une ombre
/// rose pleine décalée, boutons d'action roses.
///
/// Couleurs de base : `FlutterFlowTheme.primary` (fond), `.secondary` (texte),
/// `.action` (boutons, mots mis en valeur).

/// Ombre pleine des cartes.
const kPhilCardShadow = Color(0xFFE9A2A6);

/// Contour des cartes sans ombre.
const kPhilCardBorder = Color(0xFFF1E4E4);

/// Sous-titres et textes secondaires.
const kPhilSubtitle = Color(0xFF685D5D);

/// Icônes et libellés inactifs (barre de navigation).
const kPhilInactive = Color(0xFF948B8E);

/// Fond rose clair des bandeaux et des boutons secondaires.
const kPhilSoftPink = Color(0xFFFFD3D9);

/// Ombre sous les boutons d'action.
const kPhilActionShadow = Color(0xFFD92A55);

/// Forme des boutons d'action, la même que les réponses de l'onboarding
/// (`OnboardingAnswerBox`) : coins arrondis, hauteur confortable, sans relief.
const kPhilButtonRadius = 18.0;
const kPhilButtonHeight = 58.0;

/// Ombre des cartes blanches : rose pleine en bas à droite, avec un léger
/// halo.
List<BoxShadow> philCardShadow({double offset = 7.0}) => [
      BoxShadow(
        color: kPhilCardShadow.withValues(alpha: 0.35),
        offset: Offset(offset + 2.0, offset + 2.0),
        blurRadius: 6.0,
      ),
      BoxShadow(color: kPhilCardShadow, offset: Offset(offset, offset)),
    ];

/// Décoration d'une carte blanche (ou [color]) au style de l'app.
BoxDecoration philCardDecoration({
  Color color = Colors.white,
  double radius = 22.0,
  double shadowOffset = 7.0,
  Color? borderColor,
}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      // Sans ombre (shadowOffset 0) : fin contour pour détacher la carte du
      // fond.
      border: borderColor != null
          ? Border.all(color: borderColor, width: 2.0)
          : shadowOffset == 0
              ? Border.all(color: kPhilCardBorder)
              : null,
      boxShadow:
          shadowOffset == 0 ? null : philCardShadow(offset: shadowOffset),
    );

/// Titre de page : « CATÉGORIES ».
TextStyle philTitleStyle(BuildContext context, {double fontSize = 21.0}) =>
    GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.15,
    );

/// Sous-titre sous le titre de page.
TextStyle philSubtitleStyle({double fontSize = 14.0}) => GoogleFonts.poppins(
      color: kPhilSubtitle,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1.35,
    );

/// Libellé en majuscules dans une carte (« PEINE DE COEUR »).
TextStyle philCardLabelStyle(BuildContext context, {double fontSize = 12.5}) =>
    GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    );

/// Texte courant.
TextStyle philBodyStyle(BuildContext context,
        {double fontSize = 14.0, FontWeight fontWeight = FontWeight.w500}) =>
    GoogleFonts.poppins(
      color: FlutterFlowTheme.of(context).secondary,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.35,
    );

/// Carte blanche à ombre rose, touchable.
class PhilCard extends StatelessWidget {
  const PhilCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.radius = 22.0,
    this.color = Colors.white,
    this.selected = false,
    this.shadowOffset = 7.0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color color;

  /// Carte cochée : contour rose.
  final bool selected;
  final double shadowOffset;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: padding,
      decoration: philCardDecoration(
        color: color,
        radius: radius,
        shadowOffset: shadowOffset,
        borderColor: selected ? FlutterFlowTheme.of(context).action : null,
      ),
      child: child,
    );
    if (onTap == null) {
      return card;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }
}

/// En-tête de page : bouton retour rond (rose pâle) puis titre en majuscules,
/// et sous-titre facultatif.
class PhilPageHeader extends StatelessWidget {
  const PhilPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.closeIcon = false,
    this.trailing,
  });

  final String title;
  final String? subtitle;

  /// Bouton retour (absent si null).
  final VoidCallback? onBack;

  /// Croix au lieu de la flèche (feuilles qui se ferment).
  final bool closeIcon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (onBack != null) ...[
              PhilBackButton(onTap: onBack!, close: closeIcon),
              const SizedBox(width: 14.0),
            ],
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: philTitleStyle(context),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 12.0),
          Text(subtitle!, style: philSubtitleStyle()),
        ],
      ],
    );
  }
}

/// Bouton retour rond rose pâle, chevron rose (même bouton que l'onboarding).
class PhilBackButton extends StatelessWidget {
  const PhilBackButton({super.key, required this.onTap, this.close = false});

  final VoidCallback onTap;
  final bool close;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        onTap();
      },
      child: Container(
        width: 40.0,
        height: 40.0,
        decoration: const BoxDecoration(
          color: kPhilSoftPink,
          shape: BoxShape.circle,
        ),
        child: Icon(
          close ? Icons.close_rounded : Icons.chevron_left_rounded,
          color: FlutterFlowTheme.of(context).action,
          size: close ? 24.0 : 30.0,
        ),
      ),
    );
  }
}

/// Bouton d'action rose, de la même forme que les réponses de l'onboarding.
class PhilButton extends StatelessWidget {
  const PhilButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.height = kPhilButtonHeight,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? theme.action : theme.actionDisabled,
          borderRadius: BorderRadius.circular(kPhilButtonRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 20.0),
              const SizedBox(width: 8.0),
            ],
            Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fenêtre de confirmation au style du système : alerte iOS (Cupertino) sur
/// iPhone, boîte de dialogue Material ailleurs. Renvoie true si l'utilisateur
/// confirme.
Future<bool?> showPhilConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String cancelLabel = 'Annuler',
  bool destructive = false,
}) {
  if (Theme.of(context).platform == TargetPlatform.iOS) {
    return showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDefaultAction: !destructive,
            isDestructiveAction: destructive,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
  final theme = FlutterFlowTheme.of(context);
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.0)),
      title: Text(title, style: philTitleStyle(context, fontSize: 18.0)),
      content:
          message == null ? null : Text(message, style: philBodyStyle(context)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel, style: philSubtitleStyle()),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            confirmLabel,
            style: philBodyStyle(context, fontWeight: FontWeight.w700)
                .copyWith(color: theme.action),
          ),
        ),
      ],
    ),
  );
}
