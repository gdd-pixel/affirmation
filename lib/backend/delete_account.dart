import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '/carnet/carnet_store.dart';

/// Sous-collections de `users/{uid}` (favoris, playlists, check-ins…).
const _userCollections = [
  'favorites',
  'playlists',
  'notifpreference',
  'checkins',
  'myaffirmation',
];

/// Résultat de [deleteAccount].
enum DeleteAccountResult { deleted, needsSignIn, failed }

/// Supprime le compte connecté (exigé par Apple, règle 5.1.1(v)) : ses
/// sous-collections, puis le compte Firebase. Le document `users/{uid}` est
/// supprimé par la fonction `onUserDeleted` (firebase/functions/index.js).
///
/// Connexion trop ancienne : Apple et Google redemandent la connexion, puis
/// on supprime ; avec un email, [DeleteAccountResult.needsSignIn].
Future<DeleteAccountResult> deleteAccount() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    return DeleteAccountResult.failed;
  }
  try {
    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);
    for (final name in _userCollections) {
      final docs = await userRef.collection(name).get();
      for (final doc in docs.docs) {
        await doc.reference.delete();
      }
    }
    // Photos du carnet, gardées seulement sur le téléphone.
    await CarnetPhotos.deleteAll();
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') {
        rethrow;
      }
      final providers = user.providerData.map((p) => p.providerId).toSet();
      if (providers.contains('apple.com')) {
        await user.reauthenticateWithProvider(AppleAuthProvider());
      } else if (providers.contains('google.com')) {
        await user.reauthenticateWithProvider(GoogleAuthProvider());
      } else {
        return DeleteAccountResult.needsSignIn;
      }
      await user.delete();
    }
    return DeleteAccountResult.deleted;
  } catch (_) {
    return DeleteAccountResult.failed;
  }
}
