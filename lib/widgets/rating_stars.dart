import 'package:flutter/material.dart';

/// Toont een rating van 1 tot 5. Met [onChanged] wordt het een invoerveld.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 20,
  });

  final int? rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          onChanged == null
              ? Icon(
                  star <= (rating ?? 0) ? Icons.star : Icons.star_border,
                  size: size,
                  color: color,
                )
              : IconButton(
                  tooltip: '$star ${star == 1 ? 'ster' : 'sterren'}',
                  iconSize: size,
                  color: color,
                  icon: Icon(
                    star <= (rating ?? 0) ? Icons.star : Icons.star_border,
                  ),
                  onPressed: () => onChanged!(star),
                ),
      ],
    );
  }
}
