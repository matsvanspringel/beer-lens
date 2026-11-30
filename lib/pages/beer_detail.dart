import 'package:flutter/material.dart';

import '../models/beer.dart';
import '../models/tasting.dart';
import '../repositories/beer_repository.dart';
import '../repositories/favorite_repository.dart';
import '../repositories/tasting_repository.dart';
import '../widgets/beer_tile.dart';
import '../widgets/flavor_bars.dart';
import '../widgets/rating_stars.dart';
import 'tasting_form.dart';

/// Alle info over één bier, plus favoriet en eigen proefnotities.
class BeerDetailPage extends StatefulWidget {
  const BeerDetailPage({super.key, required this.beerId});

  final String beerId;

  @override
  State<BeerDetailPage> createState() => _BeerDetailPageState();
}

class _BeerDetailPageState extends State<BeerDetailPage> {
  final _favoriteRepository = FavoriteRepository();
  late final Stream<Beer?> _beer = BeerRepository().watchBeer(widget.beerId);
  late final Stream<Set<String>> _favorites = _favoriteRepository
      .watchFavoriteIds();
  late final Stream<List<Tasting>> _tastings = TastingRepository()
      .watchTastingsForBeer(widget.beerId);

  @override
  Widget build(BuildContext context) => StreamBuilder<Beer?>(
    stream: _beer,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const _Message('Kon dit bier niet laden.');
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final beer = snapshot.data;
      if (beer == null) return const _Message('Dit bier bestaat niet (meer).');
      return _buildBeer(context, beer);
    },
  );

  Widget _buildBeer(BuildContext context, Beer beer) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(beer.name),
        actions: [
          StreamBuilder<Set<String>>(
            stream: _favorites,
            builder: (context, snapshot) {
              final isFavorite = snapshot.data?.contains(beer.id) ?? false;
              return IconButton(
                tooltip: isFavorite
                    ? 'Verwijder uit favorieten'
                    : 'Bewaar als favoriet',
                icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
                color: isFavorite ? Colors.redAccent : null,
                onPressed: () =>
                    _favoriteRepository.setFavorite(beer.id, !isFavorite),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.edit_note),
        label: const Text('Proefnotitie'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => TastingFormPage(beer: beer)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              BeerColorDot(beer: beer, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(beer.name, style: textTheme.headlineSmall),
                    Text(beer.brewery, style: textTheme.titleMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.category, size: 18),
                label: Text(beer.style),
              ),
              Chip(
                avatar: const Icon(Icons.percent, size: 18),
                label: Text(beer.abvLabel),
              ),
              if (beer.colorName.isNotEmpty)
                Chip(
                  avatar: const Icon(Icons.palette, size: 18),
                  label: Text(beer.colorName),
                ),
            ],
          ),
          if (beer.description.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(beer.description, style: textTheme.bodyLarge),
          ],
          const SizedBox(height: 24),
          Text('Smaakprofiel', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          FlavorBars(flavor: beer.flavor),
          const SizedBox(height: 24),
          Text('Mijn proefnotities', style: textTheme.titleLarge),
          StreamBuilder<List<Tasting>>(
            stream: _tastings,
            builder: (context, snapshot) {
              final tastings = snapshot.data ?? const [];
              if (tastings.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Je hebt dit bier nog niet geproefd.'),
                );
              }
              return Column(
                children: [
                  for (final tasting in tastings)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: tasting.rating == null
                          ? const Text('Geproefd')
                          : RatingStars(rating: tasting.rating),
                      subtitle: Text(
                        [
                          _formatDate(tasting.tastedAt),
                          if (tasting.note.isNotEmpty) tasting.note,
                        ].join('\n'),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(text)),
  );
}
