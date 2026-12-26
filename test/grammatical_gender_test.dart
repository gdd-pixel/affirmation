import 'package:flutter_test/flutter_test.dart';
import 'package:phil_o/backend/grammatical_gender.dart';

void main() {
  const f = GrammaticalGender.feminine;
  const m = GrammaticalGender.masculine;

  final cases = {
    'Prêt.e pour ton évolution ?': (
      'Prête pour ton évolution ?',
      'Prêt pour ton évolution ?'
    ),
    'Je mérite d\'être aimé.e': (
      'Je mérite d\'être aimée',
      'Je mérite d\'être aimé'
    ),
    'Tu es plus fort·e que tu ne le crois': (
      'Tu es plus forte que tu ne le crois',
      'Tu es plus fort que tu ne le crois'
    ),
    'Es tu sûr(e) ?': ('Es tu sûre ?', 'Es tu sûr ?'),
    'Me sentir moins inquiet(e)': (
      'Me sentir moins inquiète',
      'Me sentir moins inquiet'
    ),
    'Je suis fier·e de moi': ('Je suis fière de moi', 'Je suis fier de moi'),
    'Je suis heureux·se': ('Je suis heureuse', 'Je suis heureux'),
    'Je suis créateur·rice de ma vie': (
      'Je suis créatrice de ma vie',
      'Je suis créateur de ma vie'
    ),
    'Je suis actif·ve': ('Je suis active', 'Je suis actif'),
    'Une bon·ne amie': ('Une bonne amie', 'Une bon amie'),
    'Nous sommes aimé·e·s': ('Nous sommes aimées', 'Nous sommes aimés'),
    'Ouvert.e aux rencontres': (
      'Ouverte aux rencontres',
      'Ouvert aux rencontres'
    ),
    'Je suis prêt. Et toi ?': (
      'Je suis prêt. Et toi ?',
      'Je suis prêt. Et toi ?'
    ),
    'Bienvenue sur phil.o': ('Bienvenue sur phil.o', 'Bienvenue sur phil.o'),
  };

  cases.forEach((input, expected) {
    test(input, () {
      expect(resolveInclusiveWriting(input, f), expected.$1);
      expect(resolveInclusiveWriting(input, m), expected.$2);
    });
  });
}
