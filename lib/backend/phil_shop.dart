import 'dart:async';
import 'dart:convert';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/phil_coins.dart';
import '/backend/schema/users_record.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Boutique de Phil' : catalogue (`assets/jsons/phil_boutique.json`, livré
/// par Studio, lu tel quel) et articles possédés, portés, installés.
/// Voir docs/phil/boutique/FICHE.md.

/// Une couleur achetée débloque-t-elle les six ? Antoine n'a pas encore
/// tranché (fiche, point 7) : pour l'instant, une couleur = un achat.
const kShopOneBuyUnlocksAllColors = false;

const _shopDir = 'assets/images/boutique';

enum ShopKind { vetement, tenue, meuble }

/// Une couleur d'un article.
@immutable
class ShopColor {
  const ShopColor({
    required this.id,
    required this.nom,
    required this.vignette,
    this.calques = const {},
    this.image,
    this.pieces = const {},
  });

  final String id;
  final String nom;

  /// Image de la carte et de la grille des couleurs.
  final String vignette;

  /// Vêtement : calque → image (`tete`, `corps`, `manche_gauche`...).
  final Map<String, String> calques;

  /// Meuble : image posée dans la cabane.
  final String? image;

  /// Tenue complète : vêtement → couleur.
  final Map<String, String> pieces;
}

@immutable
class ShopItem {
  const ShopItem({
    required this.kind,
    required this.id,
    required this.nom,
    required this.prix,
    required this.couleurs,
    this.emplacement,
    this.rect,
  });

  final ShopKind kind;
  final String id;
  final String nom;
  final int prix;
  final List<ShopColor> couleurs;

  /// Vêtement : `tete`, `visage`, `cou`, `corps`. Meuble : `plafond`,
  /// `mur`, `coin`, `lit`, `tapis`. Null pour une tenue.
  final String? emplacement;

  /// Meuble : position dans le décor de l'accueil (390 de large).
  final Rect? rect;

  bool get isFurniture => kind == ShopKind.meuble;

  ShopColor? color(String id) => couleurs.where((c) => c.id == id).firstOrNull;
}

/// Meuble posé dans la cabane (de base ou acheté).
@immutable
class RoomPiece {
  const RoomPiece(this.slot, this.image, this.rect);

  final String slot;
  final String image;
  final Rect rect;
}

/// Ordre d'affichage des meubles, de l'arrière vers l'avant (point 5).
const kRoomSlots = ['plafond', 'mur', 'coin', 'lit', 'tapis'];

/// Emplacements où « Enlever » remet le meuble de base.
const kBaseRoomSlots = ['mur', 'coin', 'lit', 'tapis'];

class ShopCatalog {
  ShopCatalog._(this.vetements, this.tenues, this.meubles, this.base);

  final List<ShopItem> vetements;
  final List<ShopItem> tenues;
  final List<ShopItem> meubles;

  /// Mobilier de départ, par emplacement.
  final Map<String, RoomPiece> base;

  static ShopCatalog? _loaded;
  static ShopCatalog? get loaded => _loaded;
  static Future<ShopCatalog>? _loading;

  static Future<ShopCatalog> load() => _loading ??= () async {
        final json = jsonDecode(
                await rootBundle.loadString('assets/jsons/phil_boutique.json'))
            as Map<String, dynamic>;
        return _loaded = ShopCatalog.parse(json);
      }();

  ShopItem? item(String id) => [...vetements, ...tenues, ...meubles]
      .where((i) => i.id == id)
      .firstOrNull;

  @visibleForTesting
  static ShopCatalog parse(Map<String, dynamic> json) {
    Rect rect(Object? v) {
      final r = [for (final x in v as List) (x as num).toDouble()];
      return Rect.fromLTWH(r[0], r[1], r[2], r[3]);
    }

    List<Map<String, dynamic>> list(String key) =>
        [for (final e in json[key] as List) e as Map<String, dynamic>];

    final vetements = [
      for (final v in list('vetements'))
        ShopItem(
          kind: ShopKind.vetement,
          id: v['id'] as String,
          nom: v['nom'] as String,
          prix: (v['prix'] as num).toInt(),
          emplacement: v['emplacement'] as String,
          couleurs: [
            for (final c in v['couleurs'] as List)
              ShopColor(
                id: c['id'] as String,
                nom: c['nom'] as String,
                vignette: '$_shopDir/vignettes/${c['vignette']}',
                calques: {
                  for (final e in (c['calques'] as Map).entries)
                    e.key as String: '$_shopDir/vetements/${e.value}',
                },
              ),
          ],
        ),
    ];
    final tenues = [
      for (final t in list('tenues'))
        ShopItem(
          kind: ShopKind.tenue,
          id: t['id'] as String,
          nom: t['nom'] as String,
          prix: (t['prix'] as num).toInt(),
          couleurs: [
            // Les couleurs d'une tenue n'ont pas d'identifiant : leur rang.
            for (final (i, c) in (t['couleurs'] as List).indexed)
              ShopColor(
                id: '${i + 1}',
                nom: '${i + 1}',
                vignette: '$_shopDir/vignettes/${c['vignette']}',
                pieces: {
                  for (final e in (c['pieces'] as Map).entries)
                    e.key as String: e.value as String,
                },
              ),
          ],
        ),
    ];
    final meubles = [
      for (final m in list('meubles'))
        ShopItem(
          kind: ShopKind.meuble,
          id: m['id'] as String,
          nom: m['nom'] as String,
          prix: (m['prix'] as num).toInt(),
          emplacement: m['emplacement'] as String,
          rect: rect(m['rect']),
          couleurs: [
            for (final c in m['couleurs'] as List)
              ShopColor(
                id: c['id'] as String,
                nom: c['nom'] as String,
                vignette: '$_shopDir/vignettes/${c['vignette']}',
                image: '$_shopDir/meubles/${c['image']}',
              ),
          ],
        ),
    ];
    final base = {
      for (final b in list('mobilierDeBase'))
        b['emplacement'] as String: RoomPiece(b['emplacement'] as String,
            '$_shopDir/meubles/${b['image']}', rect(b['rect'])),
    };
    return ShopCatalog._(vetements, tenues, meubles, base);
  }
}

/// Ce que l'utilisateur possède, porte et a installé.
@immutable
class ShopState {
  const ShopState({
    this.owned = const {},
    this.worn = const {},
    this.room = const {},
    this.lieu = 'cabane',
    this.updatedAt = 0,
  });

  /// Articles possédés, « article:couleur » (vêtements et meubles ; une
  /// tenue donne ses pièces).
  final Set<String> owned;

  /// Vêtements portés : emplacement → « article:couleur ».
  final Map<String, String> worn;

  /// Meubles installés : emplacement → « article:couleur ». Absent : meuble
  /// de base (rien au plafond).
  final Map<String, String> room;

  /// Lieu où vit Phil' (capybara) : `cabane` au départ. Les lieux achetés
  /// sont dans [owned], sous la forme « lieu:plage ».
  final String lieu;

  /// Dernier changement de [worn], [room] ou [lieu], en ms.
  final int updatedAt;

  static String key(String item, String color) => '$item:$color';

  ShopState copyWith({
    Set<String>? owned,
    Map<String, String>? worn,
    Map<String, String>? room,
    String? lieu,
    int? updatedAt,
  }) =>
      ShopState(
        owned: owned ?? this.owned,
        worn: worn ?? this.worn,
        room: room ?? this.room,
        lieu: lieu ?? this.lieu,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  /// Réunit deux états : possédés réunis (rien d'acheté ne se perd), porté
  /// et installé pris du plus récent.
  ShopState merge(ShopState other) {
    final newer = other.updatedAt > updatedAt ? other : this;
    return ShopState(
      owned: {...owned, ...other.owned},
      worn: newer.worn,
      room: newer.room,
      lieu: newer.lieu,
      updatedAt: newer.updatedAt,
    );
  }

  Map<String, Object> toJson() => {
        'owned': owned.toList()..sort(),
        'worn': worn,
        'room': room,
        'lieu': lieu,
        'updatedAt': updatedAt,
      };

  static ShopState fromJson(Object? json) {
    if (json is! Map) return const ShopState();
    Map<String, String> map(Object? v) => {
          if (v is Map)
            for (final e in v.entries)
              if (e.value is String) '${e.key}': e.value as String,
        };
    return ShopState(
      owned: {
        if (json['owned'] is List)
          for (final e in json['owned'] as List)
            if (e is String) e,
      },
      worn: map(json['worn']),
      room: map(json['room']),
      lieu: json['lieu'] is String ? json['lieu'] as String : 'cabane',
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ShopState &&
      setEquals(other.owned, owned) &&
      mapEquals(other.worn, worn) &&
      mapEquals(other.room, room) &&
      other.lieu == lieu &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(owned.length, worn.length, room.length, updatedAt);
}

/// Boutique de l'utilisateur connecté. Gardée sur le téléphone (par compte)
/// et dans `users/{uid}.shop`, comme les pièces.
class PhilShop extends ChangeNotifier {
  PhilShop._();

  static final instance = PhilShop._();

  ShopState _state = const ShopState();
  ShopCatalog? _catalog;
  String? _uid;
  bool _loaded = false;
  Future<void>? _loading;
  bool _busy = false;

  ShopState get state => _state;
  ShopCatalog? get catalog => _catalog;

  static String _key(String uid) =>
      uid.isEmpty ? 'phil_shop' : 'phil_shop_$uid';

  /// Écran d'essai et tests : état imposé, sans rien enregistrer.
  @visibleForTesting
  void debugSetState(ShopState state) {
    _state = state;
    notifyListeners();
  }

  Future<void> load() {
    final uid = currentUserUid;
    if (_uid != uid) {
      _uid = uid;
      _loaded = false;
      _loading = null;
    }
    return _loading ??= () async {
      _catalog = await ShopCatalog.load();
      var state = const ShopState();
      try {
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getString(_key(uid));
        if (saved != null) state = ShopState.fromJson(jsonDecode(saved));
      } catch (_) {}
      if (_uid != uid) return;
      _state = state;
      _loaded = true;
      notifyListeners();
      onUserDocument(currentUserDocument);
    }();
  }

  /// Document de l'utilisateur reçu ou mis à jour (main.dart).
  void onUserDocument(UsersRecord? user) {
    if (user == null) return;
    if (user.reference.id != _uid || !_loaded) {
      unawaited(load());
      return;
    }
    final remote = ShopState.fromJson(user.snapshotData['shop']);
    final merged = _state.merge(remote);
    final localChanged = merged != _state;
    _state = merged;
    if (localChanged) notifyListeners();
    if (localChanged || merged != remote) {
      unawaited(_save(remote: merged != remote ? {} : null));
    }
  }

  // --- Lecture ---

  /// [item] dans la couleur [color] est-il à l'utilisateur ?
  bool owns(ShopItem item, ShopColor color) {
    if (item.kind == ShopKind.tenue) {
      final catalog = _catalog;
      if (catalog == null) return false;
      return color.pieces.entries.every((p) {
        final piece = catalog.item(p.key);
        final c = piece?.color(p.value);
        return piece != null && c != null && owns(piece, c);
      });
    }
    if (kShopOneBuyUnlocksAllColors) {
      return item.couleurs
          .any((c) => _state.owned.contains(ShopState.key(item.id, c.id)));
    }
    return _state.owned.contains(ShopState.key(item.id, color.id));
  }

  /// Au moins une couleur possédée (carte « À toi »).
  bool ownsAny(ShopItem item) => item.couleurs.any((c) => owns(item, c));

  /// Porté (vêtement, tenue complète) ou installé (meuble).
  bool isUsed(ShopItem item, ShopColor color) {
    switch (item.kind) {
      case ShopKind.vetement:
        return _state.worn[item.emplacement] ==
            ShopState.key(item.id, color.id);
      case ShopKind.meuble:
        return _state.room[item.emplacement] ==
            ShopState.key(item.id, color.id);
      case ShopKind.tenue:
        final catalog = _catalog;
        if (catalog == null) return false;
        return color.pieces.entries.every((p) {
          final slot = catalog.item(p.key)?.emplacement;
          return slot != null &&
              _state.worn[slot] == ShopState.key(p.key, p.value);
        });
    }
  }

  /// Emplacements des vêtements portés, avec [trying] essayé par-dessus.
  Map<String, String> wornWith(ShopItem? item, ShopColor? color) {
    final worn = {..._state.worn};
    final catalog = _catalog;
    if (item == null || color == null || catalog == null) return worn;
    if (item.kind == ShopKind.vetement) {
      worn[item.emplacement!] = ShopState.key(item.id, color.id);
    } else if (item.kind == ShopKind.tenue) {
      for (final p in color.pieces.entries) {
        final slot = catalog.item(p.key)?.emplacement;
        if (slot != null) worn[slot] = ShopState.key(p.key, p.value);
      }
    }
    return worn;
  }

  /// Calques de vêtements (calque → image) pour [worn].
  Map<String, String> layersFor(Map<String, String> worn) {
    final catalog = _catalog;
    if (catalog == null) return const {};
    final layers = <String, String>{};
    for (final value in worn.values) {
      final [id, colorId] = value.split(':');
      final c = catalog.item(id)?.color(colorId);
      if (c != null) layers.addAll(c.calques);
    }
    return layers;
  }

  /// Meubles de la cabane, de l'arrière vers l'avant, avec [item] essayé.
  List<RoomPiece> roomWith(ShopItem? item, ShopColor? color) {
    final room = {..._state.room};
    if (item != null && color != null && item.isFurniture) {
      room[item.emplacement!] = ShopState.key(item.id, color.id);
    }
    return roomOf(room);
  }

  /// Meubles de la cabane pour [room] (emplacement → « article:couleur »),
  /// de l'arrière vers l'avant ; le meuble de base là où rien n'est posé.
  List<RoomPiece> roomOf(Map<String, String> room) {
    final catalog = _catalog;
    if (catalog == null) return const [];
    return [
      for (final slot in kRoomSlots)
        if (_piece(catalog, room[slot]) ?? catalog.base[slot] case final p?) p,
    ];
  }

  RoomPiece? _piece(ShopCatalog catalog, String? value) {
    if (value == null) return null;
    final [id, colorId] = value.split(':');
    final item = catalog.item(id);
    final image = item?.color(colorId)?.image;
    if (item == null || image == null) return null;
    return RoomPiece(item.emplacement!, image, item.rect!);
  }

  // --- Actions ---

  /// Achète [item] dans [color], puis le porte ou l'installe. La dépense et
  /// l'article partent dans la même écriture. False si déjà possédé, solde
  /// insuffisant, ou un achat déjà en cours (double toucher).
  Future<bool> buy(ShopItem item, ShopColor color) async {
    if (_busy) return false;
    _busy = true;
    try {
      await load();
      final catalog = _catalog;
      if (catalog == null || owns(item, color)) return false;
      if (item.prix > PhilCoins.instance.balance) return false;
      final coins = await PhilCoins.instance.spend(item.prix);
      if (coins == null) return false;
      final owned = {..._state.owned};
      if (item.kind == ShopKind.tenue) {
        for (final p in color.pieces.entries) {
          owned.add(ShopState.key(p.key, p.value));
        }
      } else {
        owned.add(ShopState.key(item.id, color.id));
      }
      _state = _state.copyWith(owned: owned);
      _use(item, color);
      await _save(remote: coins);
      return true;
    } finally {
      _busy = false;
    }
  }

  /// Porte ou installe un article possédé.
  Future<void> use(ShopItem item, ShopColor color) async {
    if (!owns(item, color)) return;
    _use(item, color);
    await _save(remote: {});
  }

  void _use(ShopItem item, ShopColor color) {
    final catalog = _catalog!;
    final worn = {..._state.worn};
    final room = {..._state.room};
    switch (item.kind) {
      case ShopKind.vetement:
        worn[item.emplacement!] = ShopState.key(item.id, color.id);
      case ShopKind.meuble:
        room[item.emplacement!] = ShopState.key(item.id, color.id);
      case ShopKind.tenue:
        for (final p in color.pieces.entries) {
          final slot = catalog.item(p.key)?.emplacement;
          if (slot != null) worn[slot] = ShopState.key(p.key, p.value);
        }
    }
    _state = _state.copyWith(
        worn: worn,
        room: room,
        updatedAt: DateTime.now().millisecondsSinceEpoch);
    notifyListeners();
  }

  /// Enlève un vêtement ou une tenue ; remet le meuble de base.
  Future<void> remove(ShopItem item, ShopColor color) async {
    if (!isUsed(item, color)) return;
    final catalog = _catalog!;
    final worn = {..._state.worn};
    final room = {..._state.room};
    switch (item.kind) {
      case ShopKind.vetement:
        worn.remove(item.emplacement);
      case ShopKind.meuble:
        room.remove(item.emplacement);
      case ShopKind.tenue:
        for (final p in color.pieces.keys) {
          worn.remove(catalog.item(p)?.emplacement);
        }
    }
    _state = _state.copyWith(
        worn: worn,
        room: room,
        updatedAt: DateTime.now().millisecondsSinceEpoch);
    notifyListeners();
    await _save(remote: {});
  }

  /// Cadeau ou vêtement du capybara (« emplacement:article », sans
  /// couleur) : [owned] s'ajoute aux articles possédés, [worn] remplace les
  /// vêtements portés, [room] les meubles installés, [lieu] le lieu où il
  /// vit.
  Future<void> setCapy({
    Set<String> owned = const {},
    Map<String, String>? worn,
    Map<String, String>? room,
    String? lieu,
  }) async {
    await load();
    _change(owned: owned, worn: worn, room: room, lieu: lieu);
    await _save(remote: {});
  }

  void _change({
    Set<String> owned = const {},
    Map<String, String>? worn,
    Map<String, String>? room,
    String? lieu,
  }) {
    final bouge = worn != null || room != null || lieu != null;
    _state = _state.copyWith(
      owned: {..._state.owned, ...owned},
      worn: worn,
      room: room,
      lieu: lieu,
      updatedAt: bouge ? DateTime.now().millisecondsSinceEpoch : null,
    );
    notifyListeners();
  }

  /// Achat de la boutique du capybara : [prix] pièces contre [owned], puis
  /// Phil' le porte ([worn]), l'installe ([room]) ou emménage ([lieu]). La
  /// dépense et l'achat partent dans la même écriture. False si le solde ne
  /// suffit pas ou si un achat est déjà en cours (double toucher).
  Future<bool> buyCapy({
    required int prix,
    required Set<String> owned,
    Map<String, String>? worn,
    Map<String, String>? room,
    String? lieu,
  }) async {
    if (_busy) return false;
    _busy = true;
    try {
      await load();
      final coins = await PhilCoins.instance.spend(prix);
      if (coins == null) return false;
      _change(owned: owned, worn: worn, room: room, lieu: lieu);
      await _save(remote: coins);
      return true;
    } finally {
      _busy = false;
    }
  }

  /// Garde l'état sur le téléphone, et dans Firestore si [remote] n'est pas
  /// null (avec ces champs en plus, par exemple les pièces d'un achat).
  Future<void> _save({Map<String, Object>? remote}) async {
    final uid = _uid ?? '';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(uid), jsonEncode(_state.toJson()));
    } catch (_) {}
    final ref = currentUserReference;
    if (remote != null && ref != null && ref.id == uid) {
      unawaited(
          ref.update({...remote, 'shop': _state.toJson()}).catchError((_) {}));
    }
  }
}
