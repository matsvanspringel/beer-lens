import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'pages/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const BeerLensApp());
}

const beerAmber = Color(0xFFD9A441);

class BeerLensApp extends StatelessWidget {
  const BeerLensApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BeerLens',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: beerAmber),
    ),
    home: const AuthGate(),
  );
}
