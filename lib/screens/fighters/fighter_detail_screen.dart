import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/fighter.dart';
import '../../models/fighter_profile.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/opponent_provider.dart' show weightClassesProvider;
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';

/// S15 — Dövüşçü detayı: sportif bilgiler (salt okunur; dövüşçü kendi
/// bilgilerini Profil'den değiştirir). Aktif kamp bölümü 6b'de eklenecek.
class FighterDetailScreen extends ConsumerWidget {
  const FighterDetailScreen({super.key, required this.fighterId});

  /// Dövüşçünün kullanıcı kimliği.
  final String fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final fighters = teamFightersProvider(team.teamId);
    final weightClasses =
        ref.watch(weightClassesProvider).value ?? const <WeightClass>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Dövüşçü detayı')),
      body: AsyncView<List<Fighter>>(
        value: ref.watch(fighters),
        onRetry: () => ref.invalidate(fighters),
        data: (list) {
          final fighter = list.where((f) => f.userId == fighterId).firstOrNull;
          if (fighter == null) {
            return const EmptyState(message: 'Dövüşçü bulunamadı.');
          }
          return _details(context, fighter, weightClasses);
        },
      ),
    );
  }

  Widget _details(
    BuildContext context,
    Fighter fighter,
    List<WeightClass> weightClasses,
  ) {
    final sport = fighter.profile;
    final weightClass = weightClasses
        .where((w) => w.id == sport.weightClassId)
        .firstOrNull;
    final rows = {
      'Lakap': sport.nickname,
      'Sıklet': weightClass?.name,
      'Duruş': stanceLabels[sport.stance],
      'Boy (cm)': sport.heightCm?.toString(),
      'Reach (cm)': sport.reachCm?.toString(),
      'Rekor (G-M-B)': '${sport.wins}-${sport.losses}-${sport.draws}',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(fighter.fullName, style: Theme.of(context).textTheme.titleLarge),
        for (final row in rows.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(row.key),
            subtitle: Text(row.value ?? 'Belirtilmedi'),
          ),
      ],
    );
  }
}
