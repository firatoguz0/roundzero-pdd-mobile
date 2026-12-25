import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/dashboard.dart';
import '../../providers/camp_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/training_provider.dart';
import '../../providers/weight_provider.dart';
import 'widgets/dashboard_card.dart';
import 'widgets/dashboard_list_card.dart';
import 'widgets/person_row.dart';
import 'widgets/readiness_ring.dart';
import '../../widgets/status_tag.dart';
import 'widgets/today_timeline.dart';
import 'widgets/upcoming_fight_row.dart';

/// S06, Baş Antrenör varyantı: takım durumu halkası ve dikkat gerekenler,
/// yaklaşan maçlar (kilo ilerlemesiyle) ve bugünün programı. Aşağı çekince
/// hepsi yenilenir.
class HeadCoachDashboard extends ConsumerWidget {
  const HeadCoachDashboard({super.key, required this.teamId});

  final String teamId;

  /// Kartların ortak kaynakları; kartlar bunları izlediği için geçersiz
  /// kılınınca kendiliğinden yenilenir.
  void _invalidateSources(WidgetRef ref) {
    ref.invalidate(teamFightersProvider(teamId));
    ref.invalidate(restrictionsProvider(teamId));
    ref.invalidate(painReportsProvider(teamId));
    ref.invalidate(teamActiveCampsProvider(teamId));
    ref.invalidate(teamMorningsProvider(teamId));
    ref.invalidate(trainingWeekProvider);
  }

  Future<void> _refresh(WidgetRef ref) {
    _invalidateSources(ref);
    return settleAll([
      ref.read(teamReadinessProvider(teamId).future),
      ref.read(teamAttentionProvider(teamId).future),
      ref.read(teamFightsProvider(teamId).future),
      ref.read(teamTodayTrainingProvider(teamId).future),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: 12);
    void retry() => _invalidateSources(ref);
    final now = DateTime.now();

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
            onRetry: retry,
            isEmpty: (r) => r.total == 0,
            emptyMessage: 'Takımda dövüşçü yok. Davet koduyla dövüşçü ekle.',
            data: (r) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReadinessView(readiness: r),
                _AttentionRows(teamId: teamId, today: now, onRetry: retry),
              ],
            ),
          ),
          gap,
          DashboardListCard<UpcomingFight>(
            title: 'Yaklaşan maçlar',
            showCount: false,
            value: ref.watch(teamFightsProvider(teamId)),
            onRetry: retry,
            emptyMessage: 'Aktif kamp yok.',
            onAll: () => context.go('/camps'),
            rowBuilder: (context, fight) => UpcomingFightRow(
              fight: fight,
              today: now,
              onTap: () => context.push('/fighters/${fight.fighter.userId}'),
            ),
          ),
          gap,
          DashboardCard<List<TeamTraining>>(
            title: 'Bugünün programı',
            value: ref.watch(teamTodayTrainingProvider(teamId)),
            onRetry: retry,
            isEmpty: (list) => list.isEmpty,
            emptyMessage: 'Bugün antrenman yok.',
            data: (list) => TodayTimeline(items: list),
          ),
        ],
      ),
    );
  }
}

/// Halkanın altındaki bayraklı ve yeni ağrılı dövüşçüler (en çok 5; fazlası
/// "Tümü ›"). Sorun yoksa hiç yer kaplamaz; okunamazsa bunu yazar ki eksik
/// liste "sorun yok" sanılmasın.
class _AttentionRows extends ConsumerWidget {
  const _AttentionRows({
    required this.teamId,
    required this.today,
    required this.onRetry,
  });

  final String teamId;
  final DateTime today;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(teamAttentionProvider(teamId));
    final items = value.value ?? const <AttentionItem>[];
    if (!value.hasError && items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Divider(height: 1),
        ),
        if (value.hasError)
          Row(
            children: [
              Expanded(child: Text(AppFailure.from(value.error!).message)),
              TextButton(onPressed: onRetry, child: const Text('Tekrar dene')),
            ],
          )
        else ...[
          for (final item in items.take(homeListLimit))
            PersonRow(
              name: item.fighter.fullName,
              detail: item.detail(today),
              trailing: item.flag != null
                  ? FlagTag(item.flag!)
                  : const StatusTag(
                      tone: StatusTone.danger,
                      icon: Icons.healing,
                      label: 'Yeni ağrı',
                    ),
              onTap: () => context.push('/fighters/${item.fighter.userId}'),
            ),
          if (items.length > homeListLimit)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.go('/fighters'),
                child: Text(
                  'Tümü (${items.length}) ›',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ),
        ],
      ],
    );
  }
}
