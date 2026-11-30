import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'home.dart';
import 'login.dart';

/// Kiest de startpagina op basis van de aangemelde gebruiker.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final Stream<User?> _authStream = AuthService().authStateChanges;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: _authStream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(
            child: Text('Aanmelden niet beschikbaar. Herstart de app.'),
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      // De key zorgt voor een verse HomePage per gebruiker.
      return user != null
          ? HomePage(key: ValueKey(user.uid))
          : const LoginPage();
    },
  );
}
