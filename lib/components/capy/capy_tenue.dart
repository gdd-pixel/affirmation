import '/backend/phil_shop.dart';
import 'phil.dart';

/// Ce que Phil' porte, d'après la boutique.
///
/// Les vêtements achetés avec l'ourson (emplacements `tete`, `visage`,
/// `cou`, `corps`, avec une couleur) gardent leur équivalent capybara :
/// rien n'est perdu à la mise à jour. La salopette et le ciré n'existent
/// plus : ils deviennent la marinière et le sweat vert, en attendant la
/// décision d'Antoine (journal, « Pour Antoine »).
const kAnciensVetements = <String, (String, String)>{
  'bonnet': ('chapeau', 'bonnet'),
  'paille': ('chapeau', 'paille'),
  'fleur': ('chapeau', 'fleur'),
  'cour': ('chapeau', 'couronne'),
  'rondes': ('lunettes', 'rondes'),
  'soleil': ('lunettes', 'soleil'),
  'papi': ('cou', 'noeud'),
  'echar': ('cou', 'echarpe'),
  'pull': ('haut', 'raye'),
  'salo': ('haut', 'mariniere'),
  'cire': ('haut', 'hoodie'),
  'cape': ('dos', 'cape'),
};

/// Emplacement et article capybara d'un vêtement porté ou possédé
/// (« article:couleur » de l'ancienne boutique, ou « emplacement:article »).
(String, String)? articleCapy(String cle) {
  final morceaux = cle.split(':');
  final premier = morceaux.first;
  if (kPhilTenues.containsKey(premier) && morceaux.length > 1) {
    final article = morceaux[1];
    return kPhilTenues[premier]!.contains(article) ? (premier, article) : null;
  }
  return kAnciensVetements[premier];
}

PhilTenue tenueDe(Map<String, String> porte) {
  var t = PhilTenue.rien;
  for (final valeur in porte.values) {
    final a = articleCapy(valeur);
    if (a != null) t = t.avec(a.$1, a.$2);
  }
  return t;
}

/// La tenue actuelle de Phil'.
PhilTenue get tenueDePhil => tenueDe(PhilShop.instance.state.worn);

/// Un article du capybara est-il à l'utilisateur ?
bool possedeArticle(String emplacement, String article) =>
    PhilShop.instance.state.owned
        .any((cle) => articleCapy(cle) == (emplacement, article));

/// Donne un article (cadeau d'un palier), sans le lui mettre.
Future<void> offreArticle(String emplacement, String article) async {
  if (possedeArticle(emplacement, article)) return;
  await PhilShop.instance.setCapy(owned: {'$emplacement:$article'});
}

/// Phil' met un article : il remplace ce qu'il portait au même endroit
/// (ancien vêtement de l'ourson compris).
Future<void> porteArticle(String emplacement, String article) async {
  final porte = {
    for (final e in PhilShop.instance.state.worn.entries)
      if (articleCapy(e.value)?.$1 != emplacement) e.key: e.value,
    emplacement: '$emplacement:$article',
  };
  await PhilShop.instance.setCapy(worn: porte);
}
