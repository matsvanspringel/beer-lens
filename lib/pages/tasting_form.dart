import 'package:flutter/material.dart';

import '../models/beer.dart';
import '../models/tasting.dart';
import '../repositories/beer_repository.dart';
import '../repositories/tasting_repository.dart';
import '../widgets/rating_stars.dart';

/// Formulier om een proefnotitie toe te voegen of te bewerken.
/// - [beer] gegeven: nieuwe notitie voor dat bier.
/// - [tasting] gegeven: bestaande notitie bewerken.
/// - geen van beide: de gebruiker kiest zelf een bier.
/// Na het opslaan sluit de pagina met het id van de notitie als resultaat.
class TastingFormPage extends StatefulWidget {
  const TastingFormPage({super.key, this.beer, this.tasting});

  final Beer? beer;
  final Tasting? tasting;

  @override
  State<TastingFormPage> createState() => _TastingFormPageState();
}

class _TastingFormPageState extends State<TastingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _repository = TastingRepository();
  late final Stream<List<Beer>> _beers = BeerRepository().watchBeers();
  late final _noteController = TextEditingController(
    text: widget.tasting?.note ?? '',
  );

  late String? _beerId = widget.beer?.id ?? widget.tasting?.beerId;
  late int? _rating = widget.tasting?.rating;
  bool _isSaving = false;

  bool get _isEditing => widget.tasting != null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_isEditing ? 'Proefnotitie bewerken' : 'Nieuwe proefnotitie'),
    ),
    body: StreamBuilder<List<Beer>>(
      stream: _beers,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final beers = snapshot.data!;
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.beer != null || _isEditing)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sports_bar),
                  title: Text(widget.beer?.name ?? widget.tasting!.beerName),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _beerId,
                  decoration: const InputDecoration(
                    labelText: 'Bier',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final beer in beers)
                      DropdownMenuItem(value: beer.id, child: Text(beer.name)),
                  ],
                  onChanged: (value) => setState(() => _beerId = value),
                  validator: (value) => value == null ? 'Kies een bier' : null,
                ),
              const SizedBox(height: 16),
              FormField<int>(
                initialValue: _rating,
                validator: (value) =>
                    value == null ? 'Geef een score van 1 tot 5' : null,
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Score',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    RatingStars(
                      rating: field.value,
                      size: 36,
                      onChanged: (value) {
                        field.didChange(value);
                        setState(() => _rating = value);
                      },
                    ),
                    if (field.hasError)
                      Text(
                        field.errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                maxLines: 5,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Notitie',
                  hintText: 'Geur, smaak, afdronk, waar gedronken...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (value) => (value?.trim().length ?? 0) > 500
                    ? 'Maximaal 500 tekens'
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: _isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Opslaan'),
                onPressed: _isSaving ? null : () => _save(beers),
              ),
            ],
          ),
        );
      },
    ),
  );

  Future<void> _save(List<Beer> beers) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final note = _noteController.text.trim();
    try {
      final String id;
      if (_isEditing) {
        id = widget.tasting!.id;
        await _repository.updateTasting(id, rating: _rating, note: note);
      } else {
        final beer = widget.beer ?? beers.firstWhere((b) => b.id == _beerId);
        id = await _repository.addTasting(beer, rating: _rating, note: note);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Proefnotitie bewaard.')));
      // Het id gaat terug naar de AR-scanner, die zo de sessienotitie kent.
      Navigator.of(context).pop(id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Opslaan mislukt. Probeer opnieuw.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }
}
