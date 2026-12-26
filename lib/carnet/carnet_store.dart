import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/schema/users_record.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'carnet_model.dart';
import 'carnet_theme.dart';

/// Lecture et écriture des pages du carnet.
///
/// - Pages : `users/{uid}/myaffirmation`, rien n'est migré ni réécrit.
/// - Compteurs des timbres : `users.carnetStats = {pages, arrived}`, qui ne
///   font que monter (une page supprimée ne retire pas un timbre).
/// - Brouillon et photos : sur le téléphone seulement.
abstract class CarnetStore extends ChangeNotifier {
  static CarnetStore instance = FirestoreCarnetStore();

  /// Toutes les pages, la plus récente en premier.
  Stream<List<CarnetPage>> pages();

  /// Garde une page. Renvoie la page avec son identifiant.
  Future<CarnetPage> save(CarnetPage page);

  Future<void> delete(CarnetPage page);

  /// Pages gardées et rêves arrivés, comptés une seule fois.
  int get pagesKept;
  int get arrivedCount;

  // ---------------------------------------------------------------------
  // Timbres

  /// Timbres possédés : ceux du départ, puis un toutes les 3 pages gardées
  /// et un par rêve arrivé, dans l'ordre de `timbres.a_gagner`.
  List<String> stamps(CarnetCatalog c) {
    final earned =
        (pagesKept ~/ 3 + arrivedCount).clamp(0, c.stampsToEarn.length);
    return [...c.stampsStart, ...c.stampsToEarn.take(earned)];
  }

  /// Timbres encore à gagner.
  List<String> stampsLeft(CarnetCatalog c) =>
      c.stampsToEarn.skip(stamps(c).length - c.stampsStart.length).toList();

  /// Pages à garder avant le prochain timbre.
  int pagesBeforeNextStamp() => 3 - pagesKept % 3;

  // ---------------------------------------------------------------------
  // Brouillon : la page en cours, gardée à chaque changement.

  static const _draftKey = 'carnet_draft';

  Future<void> saveDraft(CarnetPage? page) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (page == null) {
        await prefs.remove(_draftKey);
      } else {
        await prefs.setString(_draftKey, jsonEncode(page.toDraft()));
      }
    } catch (_) {}
  }

  Future<CarnetPage?> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null) return null;
      return CarnetPage.fromDraft(
          (jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }
}

/// Firestore (application).
class FirestoreCarnetStore extends CarnetStore {
  int _pages = 0;
  int _arrived = 0;

  @override
  int get pagesKept => _pages;

  @override
  int get arrivedCount => _arrived;

  CollectionReference<Map<String, dynamic>>? get _collection =>
      currentUserReference?.collection('myaffirmation');

  void onUserDocument(UsersRecord? user) {
    final raw = user?.snapshotData['carnetStats'];
    if (raw is! Map) return;
    final p = (raw['pages'] as num?)?.toInt() ?? 0;
    final a = (raw['arrived'] as num?)?.toInt() ?? 0;
    if (p == _pages && a == _arrived) return;
    _pages = p;
    _arrived = a;
    notifyListeners();
  }

  @override
  Stream<List<CarnetPage>> pages() {
    final c = _collection;
    if (c == null) return Stream.value(const []);
    return c.snapshots().map((s) {
      final list = [
        for (final d in s.docs) CarnetPage.fromData(d.id, d.data()),
      ]..sort((a, b) => (b.createdAt ?? DateTime(3000))
          .compareTo(a.createdAt ?? DateTime(3000)));
      return list;
    });
  }

  @override
  Future<CarnetPage> save(CarnetPage page) async {
    final c = _collection;
    if (c == null) return page;
    final now = DateTime.now();
    final data = {...page.toData(), 'updatedAt': now};
    if (page.arrivedAt != null) data['arrivedAt'] = page.arrivedAt;
    // Aucune attente du serveur : hors ligne, l'écriture est gardée par
    // Firestore et part au retour du réseau.
    if (page.id == null || page.id!.isEmpty) {
      final ref = c.doc();
      final created = page.createdAt ?? now;
      unawaited(ref.set({...data, 'createdAt': created}).catchError((_) {}));
      _pages++;
      _bumpStats({'pages': FieldValue.increment(1)});
      notifyListeners();
      return page.copyWith(id: ref.id, createdAt: created, updatedAt: now);
    }
    if (page.arrivedAt == null) data['arrivedAt'] = FieldValue.delete();
    unawaited(c.doc(page.id).update(data).catchError((_) {}));
    return page.copyWith(updatedAt: now);
  }

  /// Compte le rêve arrivé une seule fois par page.
  Future<void> countArrival(CarnetPage page) async {
    final c = _collection;
    if (c == null || page.id == null) return;
    try {
      final snap = await c.doc(page.id).get();
      if (snap.data()?['arrivedCounted'] == true) return;
    } catch (_) {}
    unawaited(
        c.doc(page.id).update({'arrivedCounted': true}).catchError((_) {}));
    _arrived++;
    _bumpStats({'arrived': FieldValue.increment(1)});
    notifyListeners();
  }

  void _bumpStats(Map<String, dynamic> fields) {
    final ref = currentUserReference;
    if (ref == null) return;
    unawaited(ref.set(
        {'carnetStats': fields}, SetOptions(merge: true)).catchError((_) {}));
  }

  @override
  Future<void> delete(CarnetPage page) async {
    if (page.id == null) return;
    unawaited(_collection?.doc(page.id).delete().catchError((_) {}));
  }
}

/// En mémoire (aperçu de développement et tests).
class MemoryCarnetStore extends CarnetStore {
  MemoryCarnetStore([List<CarnetPage> initial = const []])
      : _list = [...initial];

  final List<CarnetPage> _list;
  final _controller = StreamController<List<CarnetPage>>.broadcast();
  int _pages = 0;
  int _arrived = 0;
  int _next = 0;
  final _counted = <String>{};

  @override
  int get pagesKept => _pages;

  @override
  int get arrivedCount => _arrived;

  set debugPagesKept(int v) => _pages = v;
  set debugArrived(int v) => _arrived = v;

  List<CarnetPage> get current => List.unmodifiable(_sorted());

  List<CarnetPage> _sorted() => [..._list]..sort((a, b) =>
      (b.createdAt ?? DateTime(3000)).compareTo(a.createdAt ?? DateTime(3000)));

  @override
  Stream<List<CarnetPage>> pages() async* {
    yield _sorted();
    yield* _controller.stream;
  }

  @override
  Future<CarnetPage> save(CarnetPage page) async {
    final now = DateTime.now();
    CarnetPage saved;
    if (page.id == null || page.id!.isEmpty) {
      saved = page.copyWith(
          id: 'p${_next++}', createdAt: page.createdAt ?? now, updatedAt: now);
      _list.add(saved);
      _pages++;
    } else {
      saved = page.copyWith(updatedAt: now);
      final i = _list.indexWhere((p) => p.id == page.id);
      if (i >= 0) {
        _list[i] = saved;
      } else {
        _list.add(saved);
      }
    }
    _controller.add(_sorted());
    notifyListeners();
    return saved;
  }

  Future<void> countArrival(CarnetPage page) async {
    if (page.id == null || !_counted.add(page.id!)) return;
    _arrived++;
    notifyListeners();
  }

  @override
  Future<void> delete(CarnetPage page) async {
    _list.removeWhere((p) => p.id == page.id);
    _controller.add(_sorted());
    notifyListeners();
  }
}

/// Compte un rêve arrivé, quel que soit le stockage.
Future<void> carnetCountArrival(CarnetPage page) async {
  final s = CarnetStore.instance;
  if (s is FirestoreCarnetStore) await s.countArrival(page);
  if (s is MemoryCarnetStore) await s.countArrival(page);
}

/// Photos du carnet : dans le dossier privé de l'app, réduites à 1600 px,
/// sans données de lieu. Jamais envoyées en ligne.
abstract final class CarnetPhotos {
  static Directory? _dir;

  static Future<Directory> dir() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/carnet_photos');
    if (!d.existsSync()) d.createSync(recursive: true);
    return _dir = d;
  }

  /// Chemin d'une photo, ou `null` si elle n'est pas sur ce téléphone.
  static File? fileSync(String name) {
    final d = _dir;
    if (d == null) return null;
    final f = File('${d.path}/$name');
    return f.existsSync() ? f : null;
  }

  /// Toutes les photos déjà utilisées, la plus récente en premier.
  static Future<List<String>> all() async {
    final d = await dir();
    final files = d
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.jpg'))
        .toList()
      ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return [for (final f in files) f.uri.pathSegments.last];
  }

  /// Copie une photo choisie : réduite, réencodée sans métadonnées (lieu).
  static Future<String?> import(String sourcePath) async {
    final d = await dir();
    final bytes = await File(sourcePath).readAsBytes();
    final out = await compute(_shrink, bytes);
    if (out == null) return null;
    // Les proportions sont gardées dans le nom : le tirage a la bonne
    // forme avant même que la photo soit lue.
    final name = '${newCarnetId()}_${out.width}x${out.height}.jpg';
    await File('${d.path}/$name').writeAsBytes(out.bytes, flush: true);
    return name;
  }

  /// Suppression du compte : toutes les photos du carnet.
  static Future<void> deleteAll() async {
    try {
      final d = await dir();
      if (d.existsSync()) d.deleteSync(recursive: true);
      _dir = null;
    } catch (_) {}
  }
}

({Uint8List bytes, int width, int height})? _shrink(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null) return null;
  image = img.bakeOrientation(image);
  const max = 1600;
  if (image.width > max || image.height > max) {
    image = image.width >= image.height
        ? img.copyResize(image, width: max)
        : img.copyResize(image, height: max);
  }
  // Aucune donnée EXIF (lieu, appareil) dans le fichier gardé.
  image.exif = img.ExifData();
  return (
    bytes: img.encodeJpg(image, quality: 85),
    width: image.width,
    height: image.height,
  );
}
