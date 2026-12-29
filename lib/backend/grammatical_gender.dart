import '/auth/firebase_auth/auth_util.dart';

/// Accords des textes de l'app selon la réponse « Quel est ton genre ? » de
/// l'onboarding, enregistrée dans `users.genre` (`femme`, `homme`, `autre`).
///
/// Les textes (de l'app comme les affirmations de la base) peuvent contenir
/// des marques d'écriture inclusive — « prêt·e », « aimé.e », « sûr(e) »,
/// « heureux·se » — que [accord] remplace par la forme féminine ou masculine.
/// Sans réponse, ou avec « Autre », les accords sont au féminin.
enum GrammaticalGender { feminine, masculine }

/// Valeurs de `users.genre`.
const kGenderFemale = 'femme';
const kGenderMale = 'homme';
const kGenderOther = 'autre';

/// Réponse choisie pendant l'onboarding, avant qu'elle soit relue depuis le
/// compte.
String? _onboardingGender;

/// À appeler dès que l'utilisateur répond à la question du genre.
void setOnboardingGender(String? genre) => _onboardingGender = genre;

/// Réponse à « Quel est ton genre ? » (`femme`, `homme`, `autre`), ou null.
String? get userGenre {
  final genre = _onboardingGender ?? currentUserDocument?.snapshotData['genre'];
  return genre is String ? genre : null;
}

GrammaticalGender get userGrammaticalGender {
  final genre = userGenre;
  return genre == kGenderMale
      ? GrammaticalGender.masculine
      : GrammaticalGender.feminine;
}

/// [text] accordé selon le genre de l'utilisateur.
String accord(String text) =>
    resolveInclusiveWriting(text, userGrammaticalGender);

final _inclusive = RegExp(
  r'([A-Za-zÀ-ÖØ-öø-ÿ]+)'
  r'(?:[.·•](e|se|ve|ne|le|te|rice|euse)(?:[.·•]?(s))?|\((e)\)|\((e)s\))'
  r'(?![A-Za-zÀ-ÖØ-öø-ÿ])',
);

/// Formes féminines irrégulières en « -e ».
const _irregularFeminine = {
  'inquiet': 'inquiète',
  'complet': 'complète',
  'discret': 'discrète',
  'secret': 'secrète',
};

/// Remplace les marques d'écriture inclusive de [text] par la forme du
/// [gender] demandé : « Prêt·e » → « Prête » / « Prêt ».
String resolveInclusiveWriting(String text, GrammaticalGender gender) =>
    text.replaceAllMapped(_inclusive, (m) {
      final base = m.group(1)!;
      final suffix = m.group(2) ?? 'e';
      final plural = m.group(3) != null || m.group(5) != null;
      final word = gender == GrammaticalGender.masculine
          ? base
          : _feminine(base, suffix);
      return plural && !word.endsWith('s') && !word.endsWith('x')
          ? '${word}s'
          : word;
    });

String _feminine(String base, String suffix) {
  final lower = base.toLowerCase();
  switch (suffix) {
    case 'e':
      if (_irregularFeminine.containsKey(lower)) {
        return _matchCase(base, _irregularFeminine[lower]!);
      }
      // fier -> fière, premier -> première.
      if (lower.endsWith('er')) {
        return '${base.substring(0, base.length - 2)}ère';
      }
      return '${base}e';
    case 'se':
      // heureux -> heureuse.
      return lower.endsWith('x')
          ? '${base.substring(0, base.length - 1)}se'
          : '${base}se';
    case 've':
      // actif -> active.
      return lower.endsWith('f')
          ? '${base.substring(0, base.length - 1)}ve'
          : '${base}ve';
    case 'rice':
    case 'euse':
      // créateur -> créatrice, rêveur -> rêveuse.
      return lower.endsWith('eur')
          ? '${base.substring(0, base.length - 3)}$suffix'
          : '$base$suffix';
    default:
      // bon·ne -> bonne, cruel·le -> cruelle, muet·te -> muette.
      return '$base$suffix';
  }
}

String _matchCase(String original, String replacement) =>
    original[0] == original[0].toUpperCase()
        ? replacement[0].toUpperCase() + replacement.substring(1)
        : replacement;
