import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/beer.dart';
import '../models/tasting.dart';

/// Proefnotities in `users/{uid}/tastings/{id}`.
class TastingRepository {
  CollectionReference<Map<String, dynamic>> get _tastings {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tastings');
  }

  Stream<List<Tasting>> watchTastings() => _tastings
      .orderBy('tastedAt', descending: true)
      .snapshots()
      .map(
        (s) => [for (final doc in s.docs) Tasting.fromMap(doc.id, doc.data())],
      );

  Stream<List<Tasting>> watchTastingsForBeer(String beerId) =>
      watchTastings().map(
        (list) => [
          for (final t in list)
            if (t.beerId == beerId) t,
        ],
      );

  /// Laatste proefnotitie van dit bier (voor de AR-weergave).
  Future<Tasting?> latestForBeer(String beerId) async {
    final snapshot = await _tastings.where('beerId', isEqualTo: beerId).get();
    final list = [
      for (final doc in snapshot.docs) Tasting.fromMap(doc.id, doc.data()),
    ]..sort((a, b) => b.tastedAt.compareTo(a.tastedAt));
    return list.isEmpty ? null : list.first;
  }

  Future<Tasting?> getTasting(String id) async {
    final doc = await _tastings.doc(id).get();
    return doc.exists ? Tasting.fromMap(doc.id, doc.data()!) : null;
  }

  /// Maakt een proefnotitie aan en geeft het document-id terug.
  Future<String> addTasting(Beer beer, {int? rating, String note = ''}) async {
    final ref = await _tastings.add({
      'beerId': beer.id,
      'beerName': beer.name,
      'beerStyle': beer.style,
      'rating': rating,
      'note': note,
      'tastedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateTasting(String id, {int? rating, required String note}) =>
      _tastings.doc(id).update({'rating': rating, 'note': note});

  /// Alleen de score aanpassen (sterren in AR); de notitie blijft staan.
  Future<void> updateRating(String id, int rating) =>
      _tastings.doc(id).update({'rating': rating});

  Future<void> deleteTasting(String id) => _tastings.doc(id).delete();
}
