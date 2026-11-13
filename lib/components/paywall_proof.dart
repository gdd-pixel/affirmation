/// Preuves sociales du paywall de l'onboarding (onboarding_paywall.dart).
///
/// Uniquement des chiffres et des avis RÉELS : la note de la fiche App Store,
/// le nombre d'utilisateurs (console Firebase > Authentication), des avis
/// publiés sur les stores ou reçus avec l'accord de leur auteur. Tant qu'une
/// valeur est `null` (ou la liste vide), sa section n'est pas affichée.
library;

/// Note moyenne sur l'App Store, ex. `4.8`.
const double? kPaywallRating = null;

/// Nombre d'avis derrière cette note, ex. `32`.
const int? kPaywallRatingCount = null;

/// Nombre d'utilisateurs, déjà arrondi vers le bas, ex. `'2 000+'`.
const String? kPaywallUsers = null;

class PaywallTestimonial {
  const PaywallTestimonial(this.author, this.text, {this.stars = 5});

  /// Prénom ou pseudo, tel qu'il apparaît dans l'avis.
  final String author;
  final String text;
  final int stars;
}

/// Avis affichés, dans cet ordre.
const List<PaywallTestimonial> kPaywallTestimonials = [];
