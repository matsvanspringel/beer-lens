import 'package:flutter/material.dart';

import 'beer_list.dart';
import 'favorites.dart';
import 'profile.dart';
import 'scan.dart';
import 'tasting_log.dart';

/// Hoofdscherm met de vijf tabbladen.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _pages = [
    BeerListPage(),
    FavoritesPage(),
    ScanPage(),
    TastingLogPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _index, children: _pages),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (index) => setState(() => _index = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.sports_bar_outlined),
          selectedIcon: Icon(Icons.sports_bar),
          label: 'Bieren',
        ),
        NavigationDestination(
          icon: Icon(Icons.favorite_border),
          selectedIcon: Icon(Icons.favorite),
          label: 'Favorieten',
        ),
        NavigationDestination(
          icon: Icon(Icons.view_in_ar_outlined),
          selectedIcon: Icon(Icons.view_in_ar),
          label: 'Scan',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book),
          label: 'Logboek',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profiel',
        ),
      ],
    ),
  );
}
