import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_embed_unity/flutter_embed_unity.dart';

import '../models/beer.dart';
import '../models/tasting.dart';
import '../repositories/beer_repository.dart';
import '../repositories/favorite_repository.dart';
import '../repositories/tasting_repository.dart';
import 'beer_detail.dart';
import 'tasting_form.dart';

/// Naam van het GameObject in de Unity-scene dat de berichten ontvangt.
const unityBridge = 'FlutterBridge';

/// AR-scanner: Unity herkent het etiket en stuurt het beer-id,
/// Flutter haalt het bier op in Firestore en stuurt de gegevens terug.
/// Acties vanuit AR (favoriet, rating, geproefd) schrijft Flutter naar Firestore.
/// Het volledige berichtenprotocol staat in docs/unity-bridge.md.
class ArScanPage extends StatefulWidget {
  const ArScanPage({super.key});

  @override
  State<ArScanPage> createState() => _ArScanPageState();
}

class _ArScanPageState extends State<ArScanPage> {
  final _beerRepository = BeerRepository();
  final _favoriteRepository = FavoriteRepository();
  final _tastingRepository = TastingRepository();

  /// Scheidt opeenvolgende bezoeken aan deze pagina (Unity blijft in het geheugen).
  final _sessionId = DateTime.now().microsecondsSinceEpoch.toString();
  final _beerCache = <String, Beer>{};

  /// Proefnotitie (id) per bier die in deze scansessie is aangemaakt.
  /// Een nieuwe score of "geproefd" in dezelfde sessie werkt die notitie bij
  /// in plaats van telkens een nieuwe aan te maken.
  final _sessionTastings = <String, String>{};

  /// AR-acties lopen na elkaar, zodat snelle tikken geen dubbele notities geven.
  Future<void> _actionQueue = Future.value();

  Timer? _readyTimer;
  bool _ready = false;
  bool _ended = false;
  bool _noteFormOpen = false;
  Beer? _currentBeer;

  /// Bier van de open pop-up in AR (null = gesloten).
  String? _openBeerId;
  String _status = 'Unity wordt gestart...';

  @override
  void initState() {
    super.initState();
    // Blijf vragen tot de scene antwoordt; de eerste keer laadt Unity nog.
    _readyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_ready) sendToUnity(unityBridge, 'RequestReady', _sessionId);
    });
  }

  void _send(String method, Map<String, dynamic> data) {
    if (_ended) return;
    sendToUnity(
      unityBridge,
      method,
      jsonEncode({'sessionId': _sessionId, ...data}),
    );
  }

  void _onUnityMessage(String raw) {
    if (!mounted || _ended) return;
    final Map<String, dynamic> event;
    try {
      event = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    if (event['sessionId'] != _sessionId) return;
    final beerId = event['beerId'] as String?;

    switch (event['type']) {
      case 'ready':
        if (_ready) return;
        _readyTimer?.cancel();
        setState(() {
          _ready = true;
          _status = 'Richt je camera op een etiket.';
        });
      case 'scanned':
        if (beerId != null) _onScanned(beerId);
      case 'closed':
        _openBeerId = null;
        setState(() {
          _currentBeer = null;
          _status = 'Richt je camera op een etiket.';
        });
      case 'favorite':
        if (beerId != null) _onFavorite(beerId, event['value'] == true);
      case 'rate':
        final rating = (event['rating'] as num?)?.toInt();
        if (beerId != null && rating != null) _onRate(beerId, rating);
      case 'tasted':
        if (beerId != null) _onTasted(beerId);
      case 'note':
        if (beerId != null) _openNoteForm(beerId);
      case 'error':
        setState(() => _status = event['message'] as String? ?? 'Fout in AR.');
    }
  }

  Future<void> _onScanned(String beerId) async {
    _openBeerId = beerId;
    setState(() => _status = 'Etiket herkend, gegevens ophalen...');
    try {
      final beer = _beerCache[beerId] ?? await _beerRepository.getBeer(beerId);
      if (!mounted || _ended || _openBeerId != beerId) return;
      if (beer == null) {
        _send('BeerNotFound', {'beerId': beerId});
        setState(() => _status = 'Onbekend etiket ($beerId).');
        return;
      }
      _beerCache[beerId] = beer;
      final isFavoriteFuture = _favoriteRepository.isFavorite(beerId);
      final latest = await _tastingRepository.latestForBeer(beerId);
      final isFavorite = await isFavoriteFuture;
      if (!mounted || _ended || _openBeerId != beerId) return;
      _send('ShowBeer', {
        'beer': beer.toUnityMap(),
        'isFavorite': isFavorite,
        'tasted': latest != null,
        'latestRating': latest?.rating,
      });
      setState(() {
        _currentBeer = beer;
        _status = '${beer.name} gevonden.';
      });
    } catch (_) {
      if (!mounted || _openBeerId != beerId) return;
      _send('BeerNotFound', {'beerId': beerId});
      setState(
        () => _status = 'Kon het bier niet ophalen. Controleer je verbinding.',
      );
    }
  }

  Future<void> _onFavorite(String beerId, bool value) => _runAction(
    action: 'favorite',
    beerId: beerId,
    success: value ? 'Bewaard als favoriet.' : 'Verwijderd uit favorieten.',
    extra: {'isFavorite': value},
    write: () => _favoriteRepository.setFavorite(beerId, value),
  );

  Future<Beer> _loadBeer(String beerId) async {
    final beer = _beerCache[beerId] ?? await _beerRepository.getBeer(beerId);
    if (beer == null) throw StateError('Onbekend bier');
    return _beerCache[beerId] = beer;
  }

  /// Eerste score in deze sessie: nieuwe notitie. Daarna: score bijwerken.
  Future<void> _onRate(String beerId, int rating) => _runAction(
    action: 'rate',
    beerId: beerId,
    success: 'Score van $rating/5 bewaard.',
    extra: {'rating': rating},
    validate: () => rating >= 1 && rating <= 5,
    write: () async {
      final existing = _sessionTastings[beerId];
      if (existing != null) {
        await _tastingRepository.updateRating(existing, rating);
      } else {
        final beer = await _loadBeer(beerId);
        _sessionTastings[beerId] = await _tastingRepository.addTasting(
          beer,
          rating: rating,
        );
      }
    },
  );

  /// Maakt alleen een notitie aan als er in deze sessie nog geen is.
  Future<void> _onTasted(String beerId) => _runAction(
    action: 'tasted',
    beerId: beerId,
    success: 'Gemarkeerd als geproefd.',
    write: () async {
      if (_sessionTastings.containsKey(beerId)) return;
      final beer = await _loadBeer(beerId);
      _sessionTastings[beerId] = await _tastingRepository.addTasting(beer);
    },
  );

  /// Opent het Flutter-formulier om een notitie te schrijven (typen in AR is
  /// onhandig). Bestaat er al een sessienotitie, dan wordt die bewerkt.
  Future<void> _openNoteForm(String beerId) async {
    if (_noteFormOpen) return;
    _noteFormOpen = true;
    try {
      await _actionQueue; // wacht tot een lopende score is opgeslagen
      if (!mounted || _ended) return;
      final Beer beer;
      Tasting? tasting;
      try {
        beer = await _loadBeer(beerId);
        final id = _sessionTastings[beerId];
        if (id != null) tasting = await _tastingRepository.getTasting(id);
      } catch (_) {
        _showMessage('Kon de proefnotitie niet openen.');
        return;
      }
      if (!mounted || _ended) return;
      final form = tasting != null
          ? TastingFormPage(tasting: tasting)
          : TastingFormPage(beer: beer);
      final savedId = await Navigator.of(
        context,
      ).push<String>(MaterialPageRoute(builder: (_) => form));
      if (savedId == null || !mounted || _ended) return;
      _sessionTastings[beerId] = savedId;
      // De sterren in AR gelijkzetten met wat in het formulier gekozen is.
      final saved = await _tastingRepository.getTasting(savedId);
      if (saved == null || !mounted || _ended) return;
      _send('ActionResult', {
        'action': 'rate',
        'beerId': beerId,
        'ok': true,
        'message': 'Proefnotitie bewaard.',
        'rating': saved.rating,
      });
    } catch (_) {
      // Formulier is bewaard; alleen de AR-weergave kon niet bijgewerkt worden.
    } finally {
      _noteFormOpen = false;
    }
  }

  /// Zet een AR-actie in de wachtrij: acties worden één voor één uitgevoerd.
  Future<void> _runAction({
    required String action,
    required String beerId,
    required String success,
    required Future<void> Function() write,
    bool Function()? validate,
    Map<String, dynamic> extra = const {},
  }) {
    final run = _actionQueue.then(
      (_) => _performAction(
        action: action,
        beerId: beerId,
        success: success,
        write: write,
        validate: validate,
        extra: extra,
      ),
    );
    // Een onverwachte fout mag de wachtrij niet blokkeren.
    return _actionQueue = run.catchError((Object _) {});
  }

  /// Schrijft een AR-actie naar Firestore en meldt het resultaat aan Unity
  /// (zodat de knoppen in AR pas wijzigen na een geslaagde schrijfactie).
  Future<void> _performAction({
    required String action,
    required String beerId,
    required String success,
    required Future<void> Function() write,
    bool Function()? validate,
    Map<String, dynamic> extra = const {},
  }) async {
    var ok = validate?.call() ?? true;
    var message = ok ? success : 'Ongeldige invoer.';
    if (ok) {
      try {
        await write();
      } catch (_) {
        ok = false;
        message = 'Opslaan mislukt. Controleer je verbinding.';
      }
    }
    if (!mounted || _ended) return;
    _send('ActionResult', {
      'action': action,
      'beerId': beerId,
      'ok': ok,
      'message': message,
      ...extra,
    });
    _showMessage(message);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  @override
  void dispose() {
    _readyTimer?.cancel();
    sendToUnity(unityBridge, 'ClearSession', _sessionId);
    _ended = true;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan een etiket')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(child: EmbedUnity(onMessageFromUnity: _onUnityMessage)),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: Text(_status)),
                if (_currentBeer != null) ...[
                  TextButton(
                    onPressed: () => _openNoteForm(_currentBeer!.id),
                    child: const Text('Notitie'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            BeerDetailPage(beerId: _currentBeer!.id),
                      ),
                    ),
                    child: const Text('Details'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
