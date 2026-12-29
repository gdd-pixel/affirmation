import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import '/backend/grammatical_gender.dart';

/// Données de l'app capybara livrées par Studio : `phil_app.json` (paroles,
/// lieux, articles, paliers, rythmes…) et `phil_decor_vivant.json` (morceaux
/// animés des décors). Lues telles quelles, jamais recopiées dans le code.
abstract final class PhilApp {
  static Map<String, dynamic> j = const {};
  static Map<String, dynamic> vivant = const {};
  static Future<void>? _chargement;

  static Future<void> charge() => _chargement ??= () async {
        try {
          j = jsonDecode(
                  await rootBundle.loadString('assets/jsons/phil_app.json'))
              as Map<String, dynamic>;
        } catch (_) {}
        try {
          vivant = (jsonDecode(await rootBundle
                      .loadString('assets/jsons/phil_decor_vivant.json'))
                  as Map<String, dynamic>)['decors'] as Map<String, dynamic>? ??
              const {};
        } catch (_) {}
      }();

  /// Phrases de Phil' pour une humeur (`triste`, `content`, `nuit`,
  /// `caresse`…).
  static List<String> paroles(String cle) => [
        for (final t in (j['paroles'] as Map?)?[cle] as List? ?? const [])
          t as String,
      ];

  /// Paliers de la série : 3, 7, 14, 30, 60 et 100 jours.
  static List<Palier> get paliers => [
        for (final p in j['paliers'] as List? ?? const [])
          if (p is List && p.length >= 5 && '${p[2]}'.contains(':'))
            Palier(
              (p[0] as num).toInt(),
              '${p[1]}',
              '${p[2]}'.split(':').first,
              '${p[2]}'.split(':').last,
              '${p[3]}',
              (p[4] as num).toInt(),
            ),
      ];
}

/// Un palier de la série : après [jours] jours de suite, un vêtement
/// ([emplacement], [article]) et des [pieces].
class Palier {
  const Palier(this.jours, this.duree, this.emplacement, this.article, this.nom,
      this.pieces);

  final int jours;

  /// « 3 jours », « 1 semaine »…
  final String duree;
  final String emplacement, article;
  final String nom;
  final int pieces;

  /// Vignette de la boutique.
  String get image => 'assets/images/capy/b_${emplacement}_$article.webp';
}

final _hasard = math.Random();

/// Un élément au hasard (chaîne vide si la liste est vide).
String auHasard(List<String> liste) =>
    liste.isEmpty ? '' : liste[_hasard.nextInt(liste.length)];

final _accord = RegExp(r'\{([^|{}]*)\|([^{}]*)\}');
final _avantSigne = RegExp(r' ([?!:;»%€])');

/// Texte du prototype prêt à afficher : `{serein|sereine}` accordé selon le
/// genre (« serein·e » sans réponse ou avec « Peu importe »), espaces
/// insécables avant « ? ! : ; » et dans les guillemets.
String accordCapy(String texte, {String? genre}) {
  final g = genre ?? _genre;
  return texte
      .replaceAllMapped(_accord, (m) {
        final h = m.group(1)!, f = m.group(2)!;
        if (g == kGenderFemale) return f;
        if (g == kGenderMale) return h;
        if (f.startsWith(h)) return '$h·${f.substring(h.length)}';
        var i = 0;
        while (i < h.length && i < f.length && h[i] == f[i]) {
          i++;
        }
        return '$h·${f.substring(i)}';
      })
      .replaceAllMapped(_avantSigne, (m) => '\u00a0${m.group(1)}')
      .replaceAll('« ', '«\u00a0');
}

String? get _genre {
  try {
    return userGenre;
  } catch (_) {
    return null;
  }
}
