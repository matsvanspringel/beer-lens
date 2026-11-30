import 'package:cloud_firestore/cloud_firestore.dart';

/// Een proefnotitie in `users/{uid}/tastings/{id}`.
/// `rating` is optioneel: "markeren als geproefd" vanuit AR bewaart geen score.
class Tasting {
  final String id;
  final String beerId;
  final String beerName;
  final String beerStyle;
  final int? rating;
  final String note;
  final DateTime tastedAt;

  const Tasting({
    required this.id,
    required this.beerId,
    required this.beerName,
    required this.beerStyle,
    required this.rating,
    required this.note,
    required this.tastedAt,
  });

  factory Tasting.fromMap(String id, Map<String, dynamic> map) => Tasting(
    id: id,
    beerId: map['beerId'] as String? ?? '',
    beerName: map['beerName'] as String? ?? '',
    beerStyle: map['beerStyle'] as String? ?? '',
    rating: (map['rating'] as num?)?.toInt(),
    note: map['note'] as String? ?? '',
    // Bij een net bewaarde notitie is de servertijd lokaal nog even null.
    tastedAt: (map['tastedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );
}
