import 'flavor_profile.dart';

/// Een bier uit de collectie `beers`. Het document-id is ook de naam van
/// het Vuforia image target, zodat Unity na een scan het id kan doorsturen.
class Beer {
  final String id;
  final String name;
  final String brewery;
  final String style;
  final double abv;
  final String color;
  final String colorName;
  final String description;
  final FlavorProfile flavor;

  const Beer({
    required this.id,
    required this.name,
    required this.brewery,
    required this.style,
    required this.abv,
    required this.color,
    required this.colorName,
    required this.description,
    required this.flavor,
  });

  factory Beer.fromMap(String id, Map<String, dynamic> map) => Beer(
    id: id,
    name: map['name'] as String? ?? id,
    brewery: map['brewery'] as String? ?? '',
    style: map['style'] as String? ?? '',
    abv: (map['abv'] as num?)?.toDouble() ?? 0,
    color: map['color'] as String? ?? '#D9A441',
    colorName: map['colorName'] as String? ?? '',
    description: map['description'] as String? ?? '',
    flavor: FlavorProfile.fromMap(
      map['flavorProfile'] as Map<String, dynamic>?,
    ),
  );

  /// Gegevens die naar Unity gaan voor de AR-weergave.
  Map<String, dynamic> toUnityMap() => {
    'id': id,
    'name': name,
    'brewery': brewery,
    'style': style,
    'abv': abv,
    'color': color,
    'colorName': colorName,
    'flavorProfile': flavor.toMap(),
  };

  String get abvLabel => '${abv.toStringAsFixed(1).replaceAll('.', ',')}%';
}
