import 'package:flutter/material.dart';

import '../models/beer.dart';

/// Kleur uit een hexcode zoals "#D9A441".
Color colorFromHex(String hex, {Color fallback = const Color(0xFFD9A441)}) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  if (value == null) return fallback;
  return Color(hex.length <= 7 ? 0xFF000000 | value : value);
}

/// Bolletje in de kleur van het bier.
class BeerColorDot extends StatelessWidget {
  const BeerColorDot({super.key, required this.beer, this.size = 40});

  final Beer beer;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: colorFromHex(beer.color),
      shape: BoxShape.circle,
      border: Border.all(color: Colors.black12),
    ),
    child: Icon(Icons.sports_bar, size: size * 0.55, color: Colors.white70),
  );
}

/// Eén rij in een bierlijst.
class BeerTile extends StatelessWidget {
  const BeerTile({
    super.key,
    required this.beer,
    required this.isFavorite,
    required this.onTap,
    this.onFavoriteToggle,
  });

  final Beer beer;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: BeerColorDot(beer: beer),
      title: Text(beer.name),
      subtitle: Text(
        '${beer.brewery} · ${beer.style} · ${beer.abvLabel}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        tooltip: isFavorite
            ? 'Verwijder uit favorieten'
            : 'Bewaar als favoriet',
        icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
        color: isFavorite ? Colors.redAccent : null,
        onPressed: onFavoriteToggle,
      ),
      onTap: onTap,
    ),
  );
}
