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
