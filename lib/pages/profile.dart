import 'package:flutter/material.dart';

import '../models/tasting.dart';
import '../models/user_stats.dart';
import '../repositories/favorite_repository.dart';
import '../repositories/tasting_repository.dart';
import '../services/auth_service.dart';

/// Profiel met statistieken en afmelden.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _authService = AuthService();
  late final Stream<List<Tasting>> _tastings = TastingRepository()
      .watchTastings();
  late final Stream<Set<String>> _favorites = FavoriteRepository()
      .watchFavoriteIds();

  @override
  Widget build(BuildContext context) {
    final email = _authService.currentUser?.email ?? '';
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profiel')),
      body: StreamBuilder<List<Tasting>>(
        stream: _tastings,
        builder: (context, tastingSnapshot) => StreamBuilder<Set<String>>(
          stream: _favorites,
          builder: (context, favSnapshot) {
            if (!tastingSnapshot.hasData || !favSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final stats = UserStats.from(
              tastingSnapshot.data!,
              favSnapshot.data!.length,
            );
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      child: Text(email.isEmpty ? '?' : email[0].toUpperCase()),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: Text(email, style: textTheme.titleMedium)),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Statistieken', style: textTheme.titleLarge),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.6,
                  children: [
                    _StatCard(
                      label: 'Bieren geproefd',
                      value: '${stats.uniqueBeers}',
                    ),
                    _StatCard(
                      label: 'Proefnotities',
                      value: '${stats.tastingCount}',
                    ),
                    _StatCard(
                      label: 'Favorieten',
                      value: '${stats.favoriteCount}',
                    ),
                    _StatCard(
                      label: 'Gemiddelde score',
                      value: stats.averageRating == null
                          ? '-'
                          : stats.averageRating!
                                .toStringAsFixed(1)
                                .replaceAll('.', ','),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.emoji_events),
                    title: const Text('Favoriete stijl'),
                    subtitle: Text(stats.topStyle ?? 'Nog niet bekend'),
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  label: const Text('Afmelden'),
                  onPressed: _authService.signOut,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: Theme.of(context).textTheme.headlineMedium),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
