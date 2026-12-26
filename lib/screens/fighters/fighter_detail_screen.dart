import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart';
import '../../models/fighter.dart';
import '../../models/fighter_profile.dart';
import '../../models/sparring.dart';
import '../../providers/camp_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/opponent_provider.dart' show weightClassesProvider;
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/restriction_banner.dart';

/// S15 — Dövüşçü detayı: sportif bilgiler (salt okunur; dövüşçü kendi
/// bilgilerini Profil'den değiştirir), bugün geçerli bayrak ve aktif kamp.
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
          return _details(
            context,
            // Fizyonun sparring'e erişimi yok.
            canEditSparring(team.role),
            fighter,
            weightClasses,
            _ActiveFlag(teamId: team.teamId, fighterId: fighter.userId),
            _ActiveCamp(teamId: team.teamId, fighterId: fighter.userId),
          );
        },
      ),
    );
  }

  Widget _details(
    BuildContext context,
    bool sparring,
    Fighter fighter,
    List<WeightClass> weightClasses,
    Widget flag,
    Widget camp,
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
        flag,
        camp,
        OutlinedButton.icon(
          onPressed: () => context.push('/training?fighter=${fighter.userId}'),
          icon: const Icon(Icons.fitness_center),
          label: const Text('Antrenmanlar'),
        ),
        OutlinedButton.icon(
          onPressed: () => context.push('/reports?fighter=${fighter.userId}'),
          icon: const Icon(Icons.assessment_outlined),
          label: const Text('Raporlar'),
        ),
        if (sparring)
          OutlinedButton.icon(
            onPressed: () =>
                context.push('/sparring?fighter=${fighter.userId}'),
            icon: const Icon(Icons.sports_kabaddi),
            label: const Text('Sparring'),
          ),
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

/// Bugün geçerli bayrak (FR-23); yoksa yer kaplamaz.
class _ActiveFlag extends ConsumerWidget {
  const _ActiveFlag({required this.teamId, required this.fighterId});

  final String teamId;
  final String fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restrictions = restrictionsProvider(teamId);
    return ref
        .watch(restrictions)
        .when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(restrictions),
            child: const Text('Bayraklar yüklenemedi · Tekrar dene'),
          ),
          data: (list) {
            final active = restrictionOn([
              for (final r in list)
                if (r.fighterId == fighterId) r,
            ], DateTime.now());
            if (active == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: RestrictionBanner(
                active,
                title: restrictionLabels[active.level] ?? active.level,
                onTap: () => context.push('/health/restrictions'),
              ),
            );
          },
        );
  }
}

/// Aktif kamp kartı; yoksa ve yetki varsa "Kamp aç".
class _ActiveCamp extends ConsumerWidget {
  const _ActiveCamp({required this.teamId, required this.fighterId});

  final String teamId;
  final String fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canCreate =
        ref.watch(permissionsProvider).value?.can('camps', 'create') ?? false;
    final provider = activeCampProvider((teamId: teamId, fighterId: fighterId));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ref
          .watch(provider)
          .when(
            loading: () => const Card(child: SizedBox(height: 72)),
            error: (error, _) => Card(
              child: ListTile(
                title: Text(AppFailure.from(error).message),
                trailing: TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Tekrar dene'),
                ),
              ),
            ),
            data: (camp) => camp == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Aktif kamp yok'),
                      if (canCreate) ...[
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: () =>
                              context.push('/camps/edit?fighter=$fighterId'),
                          child: const Text('Kamp aç'),
                        ),
                      ],
                    ],
                  )
                : Card(
                    child: ListTile(
                      title: Text('Aktif kamp: ${camp.eventName}'),
                      subtitle: Text(
                        [
                          if (camp.opponentName != null)
                            'vs. ${camp.opponentName}',
                          'Maç: ${formatDate(camp.fightDate)}',
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/camps/${camp.id}'),
                    ),
                  ),
          ),
    );
  }
}
