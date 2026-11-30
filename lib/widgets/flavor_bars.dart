import 'package:flutter/material.dart';

import '../models/flavor_profile.dart';

/// 2D-weergave van het smaakprofiel op de detailpagina.
/// In AR toont Unity hetzelfde profiel in 3D.
class FlavorBars extends StatelessWidget {
  const FlavorBars({super.key, required this.flavor});

  final FlavorProfile flavor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final axis in FlavorProfile.axes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(width: 72, child: Text(FlavorProfile.labels[axis]!)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: flavor[axis] / 5,
                      minHeight: 12,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text('${flavor[axis]}/5', textAlign: TextAlign.end),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
