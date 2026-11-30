import 'package:flutter/material.dart';

import '../models/beer.dart';
import '../repositories/beer_repository.dart';
import '../repositories/favorite_repository.dart';
import '../widgets/beer_tile.dart';
import 'beer_detail.dart';

/// Alle bieren, met zoeken op naam, brouwerij of stijl.
class BeerListPage extends StatefulWidget {
  const BeerListPage({super.key});

  @override
  State<BeerListPage> createState() => _BeerListPageState();
}

class _BeerListPageState extends State<BeerListPage> {
  final _beerRepository = BeerRepository();
  final _favoriteRepository = FavoriteRepository();
  late final Stream<List<Beer>> _beers = _beerRepository.watchBeers();
  late final Stream<Set<String>> _favorites = _favoriteRepository
      .watchFavoriteIds();
  String _search = '';

  List<Beer> _filter(List<Beer> beers) {
    if (_search.isEmpty) return beers;
    return [
      for (final beer in beers)
        if ('${beer.name} ${beer.brewery} ${beer.style}'.toLowerCase().contains(
          _search,
        ))
          beer,
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bieren')),
    body: StreamBuilder<List<Beer>>(
      stream: _beers,
      builder: (context, beerSnapshot) {
        if (beerSnapshot.hasError) {
          return const Center(child: Text('Kon de bieren niet laden.'));
        }
        if (!beerSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<Set<String>>(
          stream: _favorites,
          builder: (context, favSnapshot) {
            final favorites = favSnapshot.data ?? const <String>{};
            final beers = _filter(beerSnapshot.data!);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Zoek een bier, brouwerij of stijl',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) =>
                        setState(() => _search = value.trim().toLowerCase()),
                  ),
                ),
                Expanded(
                  child: beers.isEmpty
                      ? const Center(child: Text('Geen bieren gevonden.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: beers.length,
                          itemBuilder: (context, index) {
                            final beer = beers[index];
                            final isFavorite = favorites.contains(beer.id);
                            return BeerTile(
                              beer: beer,
                              isFavorite: isFavorite,
                              onFavoriteToggle: () => _favoriteRepository
                                  .setFavorite(beer.id, !isFavorite),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      BeerDetailPage(beerId: beer.id),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}
