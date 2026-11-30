/// Smaakprofiel van een bier: elke as krijgt een score van 0 tot 5.
/// Unity gebruikt dezelfde sleutels voor de 3D-weergave.
class FlavorProfile {
  static const axes = ['bitter', 'sweet', 'sour', 'fruity', 'malty', 'hoppy'];

  static const labels = {
    'bitter': 'Bitter',
    'sweet': 'Zoet',
    'sour': 'Zuur',
    'fruity': 'Fruitig',
    'malty': 'Moutig',
    'hoppy': 'Hoppig',
  };

  final Map<String, int> values;

  const FlavorProfile(this.values);

  factory FlavorProfile.fromMap(Map<String, dynamic>? map) => FlavorProfile({
    for (final axis in axes)
      axis: ((map?[axis] as num?) ?? 0).toInt().clamp(0, 5),
  });

  int operator [](String axis) => values[axis] ?? 0;

  Map<String, int> toMap() => {for (final axis in axes) axis: this[axis]};
}
