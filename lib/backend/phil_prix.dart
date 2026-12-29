/// Tous les prix de la boutique de Phil', au même endroit.
///
/// Ce sont les prix proposés par Studio (`phil_app.json`,
/// `phil_boutique.json`) : Antoine ne les a pas encore validés. Pour en
/// changer un, c'est ici, et nulle part ailleurs.
abstract final class PhilPrix {
  /// Vêtements, par emplacement puis par article.
  static const vetements = <String, Map<String, int>>{
    'chapeau': {
      'bandeau': 25, // Bandeau
      'serviette': 30, // Serviette chaude
      'feuille': 35, // Petite feuille
      'fleur': 60, // Couronne de fleurs
      'bonnet': 45, // Bonnet à pompon
      'beret': 55, // Béret
      'paille': 70, // Chapeau de paille
      'casque': 95, // Casque audio
      'nuit': 80, // Bonnet de nuit
      'couronne': 250, // Couronne
    },
    'lunettes': {
      'jaunes': 40, // Lunettes jaunes
      'rondes': 50, // Lunettes rondes
      'soleil': 65, // Lunettes de soleil
      'coeur': 75, // Lunettes cœur
      'masque': 90, // Masque de héros
    },
    'cou': {
      'noeud': 30, // Nœud papillon
      'echarpe': 60, // Écharpe
    },
    'haut': {
      'raye': 120, // Pull rayé
      'mariniere': 110, // Marinière
      'tricot': 130, // Pull tricoté
      'hoodie': 140, // Sweat vert
      'pyjama': 150, // Pyjama étoilé
    },
    'dos': {
      'sac': 100, // Sac à dos
      'cape': 160, // Cape
    },
  };

  /// Une tenue complète coûte la somme de ses vêtements pas encore achetés,
  /// multipliée par ceci (15 % de remise), arrondie à 5 pièces.
  static const facteurTenue = 0.85;

  /// Lieux où Phil' peut emménager (la cabane est offerte).
  static const lieux = <String, int>{
    'cabane': 0, // La cabane
    'jardin': 150, // Le jardin
    'salon': 260, // Le salon
    'plage': 320, // La plage
    'lac': 340, // Le lac
    'bain': 380, // Le bain chaud
    'foret': 300, // La forêt
    'camp': 420, // Le camp
  };

  /// Meubles de la cabane (un achat donne toutes les couleurs).
  static const meubles = <String, int>{
    'litnuit': 220, // Lit étoilé
    'monstera': 110, // Monstera
    'tcoeur': 90, // Tapis fleur
    'guir': 80, // Guirlande
    'coucou': 140, // Coucou
    'litnuage': 320, // Lit nuage
    'biblio': 240, // Bibliothèque
    'tarc': 130, // Tapis anneaux
    'cadre': 70, // Tableau
    'fani': 60, // Fanions
  };

  /// Un jour de repos pour la série.
  static const jourDeRepos = 60;

  static int vetement(String emplacement, String article) =>
      vetements[emplacement]?[article] ?? 0;

  /// Prix d'une tenue complète dont il reste [aAcheter] à acheter.
  static int tenue(Iterable<(String, String)> aAcheter) {
    final somme = aAcheter.fold<int>(0, (s, a) => s + vetement(a.$1, a.$2));
    return (somme * facteurTenue / 5.0).round() * 5;
  }
}
