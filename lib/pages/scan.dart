import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ar_scan.dart';

/// Introductie van de scanner. De Unity-view opent pas na de knop,
/// als aparte route (zoals in workshop 3).
class ScanPage extends StatelessWidget {
  const ScanPage({super.key});

  void _openScanner(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scannen werkt op een Android-toestel.')),
      );
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ArScanPage()));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.view_in_ar,
                size: 96,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Scan een etiket', style: textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text(
                'Richt je camera op het etiket van een bier. Je ziet meteen de info '
                'en een 3D-smaakprofiel, en je kan het bier bewaren of beoordelen.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.camera_alt),
                label: const Text('Start scanner'),
                onPressed: () => _openScanner(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
