import 'package:flutter/material.dart';

import '../models/tasting.dart';
import '../repositories/tasting_repository.dart';
import '../widgets/rating_stars.dart';
import 'beer_detail.dart';
import 'tasting_form.dart';

/// Proeflogboek: alle proefnotities, nieuwste eerst.
class TastingLogPage extends StatefulWidget {
  const TastingLogPage({super.key});

  @override
  State<TastingLogPage> createState() => _TastingLogPageState();
}

class _TastingLogPageState extends State<TastingLogPage> {
  final _repository = TastingRepository();
  late final Stream<List<Tasting>> _tastings = _repository.watchTastings();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Proeflogboek')),
    floatingActionButton: FloatingActionButton(
      tooltip: 'Nieuwe proefnotitie',
      child: const Icon(Icons.add),
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const TastingFormPage())),
    ),
    body: StreamBuilder<List<Tasting>>(
      stream: _tastings,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Kon het logboek niet laden.'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tastings = snapshot.data!;
        if (tastings.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nog geen proefnotities.\nScan een etiket of tik op + om te beginnen.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
          itemCount: tastings.length,
          itemBuilder: (context, index) => _TastingCard(
            tasting: tastings[index],
            onDelete: () => _confirmDelete(tastings[index]),
          ),
        );
      },
    ),
  );

  Future<void> _confirmDelete(Tasting tasting) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Proefnotitie verwijderen?'),
        content: Text('De notitie over ${tasting.beerName} wordt verwijderd.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuleren'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Verwijderen'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _repository.deleteTasting(tasting.id);
  }
}

class _TastingCard extends StatelessWidget {
  const _TastingCard({required this.tasting, required this.onDelete});

  final Tasting tasting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final d = tasting.tastedAt;
    final date =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    return Card(
      child: ListTile(
        title: Text(tasting.beerName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (tasting.rating != null)
                  RatingStars(rating: tasting.rating, size: 16)
                else
                  const Text('Geproefd'),
                const SizedBox(width: 8),
                Text(date),
              ],
            ),
            if (tasting.note.isNotEmpty)
              Text(tasting.note, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BeerDetailPage(beerId: tasting.beerId),
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TastingFormPage(tasting: tasting),
                ),
              );
            } else {
              onDelete();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Bewerken')),
            PopupMenuItem(value: 'delete', child: Text('Verwijderen')),
          ],
        ),
      ),
    );
  }
}
