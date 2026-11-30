import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/beer.dart';

class BeerRepository {
  CollectionReference<Map<String, dynamic>> get _beers =>
      FirebaseFirestore.instance.collection('beers');

  Stream<List<Beer>> watchBeers() => _beers
      .orderBy('name')
      .snapshots()
      .map((s) => [for (final doc in s.docs) Beer.fromMap(doc.id, doc.data())]);

  Stream<Beer?> watchBeer(String id) => _beers
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? Beer.fromMap(doc.id, doc.data()!) : null);

  Future<Beer?> getBeer(String id) async {
    final doc = await _beers.doc(id).get();
    return doc.exists ? Beer.fromMap(doc.id, doc.data()!) : null;
  }
}
