import 'package:flutter/material.dart';

import '../models/beer.dart';
import '../repositories/beer_repository.dart';
import '../repositories/favorite_repository.dart';
import '../widgets/beer_tile.dart';
import 'beer_detail.dart';

/// Bewaarde favoriete bieren.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final _favoriteRepository = FavoriteRepository();
  late final Stream<List<Beer>> _beers = BeerRepository().watchBeers();
  late final Stream<Set<String>> _favorites = _favoriteRepository
      .watchFavoriteIds();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Favorieten')),
    body: StreamBuilder<Set<String>>(
      stream: _favorites,
      builder: (context, favSnapshot) => StreamBuilder<List<Beer>>(
        stream: _beers,
        builder: (context, beerSnapshot) {
          if (favSnapshot.hasError || beerSnapshot.hasError) {
            return const Center(child: Text('Kon je favorieten niet laden.'));
          }
          if (!favSnapshot.hasData || !beerSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final favorites = favSnapshot.data!;
          final beers = [
            for (final beer in beerSnapshot.data!)
              if (favorites.contains(beer.id)) beer,
          ];
          if (beers.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Nog geen favorieten.\nTik op het hartje bij een bier of in AR.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: beers.length,
            itemBuilder: (context, index) {
              final beer = beers[index];
              return BeerTile(
                beer: beer,
                isFavorite: true,
                onFavoriteToggle: () =>
                    _favoriteRepository.setFavorite(beer.id, false),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BeerDetailPage(beerId: beer.id),
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
