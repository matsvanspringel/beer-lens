import 'tasting.dart';

/// Statistieken voor de profielpagina, berekend uit de proefnotities.
class UserStats {
  final int tastingCount;
  final int uniqueBeers;
  final int favoriteCount;
  final double? averageRating;
  final String? topStyle;

  const UserStats({
    required this.tastingCount,
    required this.uniqueBeers,
    required this.favoriteCount,
    required this.averageRating,
    required this.topStyle,
  });

  factory UserStats.from(List<Tasting> tastings, int favoriteCount) {
    final ratings = [
      for (final t in tastings)
        if (t.rating != null) t.rating!,
    ];
    final styleCounts = <String, int>{};
    for (final t in tastings) {
      if (t.beerStyle.isEmpty) continue;
      styleCounts[t.beerStyle] = (styleCounts[t.beerStyle] ?? 0) + 1;
    }
    String? topStyle;
    if (styleCounts.isNotEmpty) {
      topStyle = styleCounts.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
    }
    return UserStats(
      tastingCount: tastings.length,
      uniqueBeers: {for (final t in tastings) t.beerId}.length,
      favoriteCount: favoriteCount,
      averageRating: ratings.isEmpty
          ? null
          : ratings.reduce((a, b) => a + b) / ratings.length,
      topStyle: topStyle,
    );
  }
}
