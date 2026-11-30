import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Favorieten in `users/{uid}/favorites/{beerId}`.
class FavoriteRepository {
  CollectionReference<Map<String, dynamic>> get _favorites {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('favorites');
  }

  Stream<Set<String>> watchFavoriteIds() =>
      _favorites.snapshots().map((s) => {for (final doc in s.docs) doc.id});

  Future<bool> isFavorite(String beerId) async =>
      (await _favorites.doc(beerId).get()).exists;

  Future<void> setFavorite(String beerId, bool favorite) => favorite
      ? _favorites.doc(beerId).set({'createdAt': FieldValue.serverTimestamp()})
      : _favorites.doc(beerId).delete();
}
