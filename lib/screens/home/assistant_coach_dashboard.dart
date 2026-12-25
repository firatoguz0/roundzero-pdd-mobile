import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/dashboard.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/sparring_provider.dart';
import '../../providers/training_provider.dart';
import 'widgets/dashboard_card.dart';
import 'widgets/dashboard_list_card.dart';
import 'widgets/draft_plan_row.dart';
import 'widgets/person_row.dart';
import 'widgets/readiness_ring.dart';
import 'widgets/sparring_bars.dart';
import 'widgets/today_timeline.dart';

/// S06, Branş Antrenörü varyantı: takım durumu halkası ve bayraklar, bugünün
/// programı, son 3 sparring (vuruş çubukları) ve bitmeyen maç planları. Kilo
/// ve sakatlık ayrıntısı yoktur. Aşağı çekince hepsi yenilenir.
class AssistantCoachDashboard extends ConsumerWidget {
  const AssistantCoachDashboard({super.key, required this.teamId});

  final String teamId;

  /// Kartların ortak kaynakları; kartlar bunları izlediği için geçersiz
  /// kılınınca kendiliğinden yenilenir.
  void _invalidateSources(WidgetRef ref) {
    ref.invalidate(teamFightersProvider(teamId));
    ref.invalidate(restrictionsProvider(teamId));
    ref.invalidate(trainingWeekProvider);
    ref.invalidate(sparringListProvider);
  }

  Future<void> _refresh(WidgetRef ref) {
    _invalidateSources(ref);
    return settleAll([
      ref.refresh(teamReadinessProvider(teamId).future),
      ref.refresh(teamFlagsProvider(teamId).future),
      ref.refresh(teamTodayTrainingProvider(teamId).future),
      ref.refresh(teamRecentSparringProvider(teamId).future),
      ref.refresh(teamDraftAnalysesProvider(teamId).future),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: 12);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final drafts = ref.watch(teamDraftAnalysesProvider(teamId));

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        // Kartlar ekrana sığsa da aşağı çekerek yenilenebilsin.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          DashboardCard<TeamReadiness>(
            title: 'Bugün kim sparringe hazır',
            value: ref.watch(teamReadinessProvider(teamId)),
            onRetry: () => _invalidateSources(ref),
            isEmpty: (r) => r.total == 0,
            emptyMessage: 'Takımda dövüşçü yok.',
            data: (r) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReadinessView(readiness: r),
                _FlagRows(teamId: teamId),
              ],
            ),
          ),
          gap,
          DashboardCard<List<TeamTraining>>(
            title: 'Bugünün programı',
            value: ref.watch(teamTodayTrainingProvider(teamId)),
            onRetry: () {
              ref.invalidate(trainingWeekProvider);
              ref.invalidate(teamFightersProvider(teamId));
            },
            isEmpty: (list) => list.isEmpty,
            emptyMessage: 'Bugün antrenman yok.',
            data: (list) => TodayTimeline(items: list),
          ),
          gap,
          DashboardCard<List<NamedSparring>>(
            title: 'Son sparringler',
            value: ref.watch(teamRecentSparringProvider(teamId)),
            onRetry: () {
              ref.invalidate(teamFightersProvider(teamId));
              ref.invalidate(sparringListProvider);
              ref.invalidate(teamRecentSparringProvider(teamId));
            },
            isEmpty: (list) => list.isEmpty,
            emptyMessage: 'Henüz sparring kaydı yok.',
            data: (list) {
              final scale = maxStrikes(list);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SparringLegend(),
                  const SizedBox(height: 4),
                  for (final item in list)
                    SparringBarsRow(
                      item: item,
                      scale: scale,
                      onTap: () => context.push('/sparring/${item.session.id}'),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.go('/sparring'),
                      child: Text('Tümü ›', style: text.labelLarge),
                    ),
                  ),
                ],
              );
            },
          ),
          if (showsCard(drafts)) ...[
            gap,
            DashboardListCard<NamedDraft>(
              title: 'Bitmeyen maç planları',
              showCount: false,
              value: drafts,
              onRetry: () {
                ref.invalidate(teamFightersProvider(teamId));
                ref.invalidate(teamDraftAnalysesProvider(teamId));
              },
              emptyMessage: 'Bitmeyen maç planı yok.',
              rowBuilder: (context, item) => DraftPlanRow(
                item: item,
                today: now,
                onTap: () =>
                    context.push('/fights/${item.draft.fightId}/analysis'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Halkanın altındaki bayraklı dövüşçüler (en çok 5; fazlası "Tümü ›").
class _FlagRows extends ConsumerWidget {
  const _FlagRows({required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(teamFlagsProvider(teamId)).value ?? const [];
    if (flags.isEmpty) return const SizedBox.shrink();
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Divider(height: 1),
        ),
        for (final item in flags.take(homeListLimit))
          PersonRow(
            name: item.fighterName,
            detail: flagRemaining(item.restriction, now),
            trailing: FlagTag(item.restriction),
            onTap: () => context.push('/health/restrictions'),
          ),
        if (flags.length > homeListLimit)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push('/health/restrictions'),
              child: Text(
                'Tümü (${flags.length}) ›',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
      ],
    );
  }
}
