import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/dashboard.dart';
import '../../providers/camp_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/weight_provider.dart';
import 'widgets/body_map.dart';
import 'widgets/dashboard_card.dart';
import 'widgets/dashboard_list_card.dart';
import 'widgets/person_row.dart';
import 'widgets/readiness_ring.dart';
import 'widgets/weight_sparkline.dart';

/// S06, Fizyo/Kondisyoner varyantı: takım durumu halkası, ağrı ve sakatlık
/// haritası, aktif bayraklar ve kilo uyarıları. Bayrak ve kilo kartları kayıt
/// yokken gizlenir. Aşağı çekince hepsi yenilenir.
class PhysioDashboard extends ConsumerWidget {
  const PhysioDashboard({super.key, required this.teamId});

  final String teamId;

  /// Kartların ortak kaynakları; hatalı olan yeniden okunsun diye hepsi
  /// geçersiz kılınır, kartlar bunları izlediği için kendiliğinden yenilenir.
  void _invalidateSources(WidgetRef ref) {
    ref.invalidate(teamFightersProvider(teamId));
    ref.invalidate(restrictionsProvider(teamId));
    ref.invalidate(painReportsProvider(teamId));
    ref.invalidate(injuriesProvider(teamId));
    ref.invalidate(teamActiveCampsProvider(teamId));
    ref.invalidate(teamMorningsProvider(teamId));
  }

  Future<void> _refresh(WidgetRef ref) {
    _invalidateSources(ref);
    return settleAll([
      ref.read(teamReadinessProvider(teamId).future),
      ref.read(teamBodyMapProvider(teamId).future),
      ref.read(teamFlagsProvider(teamId).future),
      ref.read(teamWeightAlertsProvider(teamId).future),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: 12);
    void retry() => _invalidateSources(ref);
    final now = DateTime.now();
    final flags = ref.watch(teamFlagsProvider(teamId));
    final weights = ref.watch(teamWeightAlertsProvider(teamId));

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
            emptyMessage: 'Takımda dövüşçü yok.',
            data: (r) => ReadinessView(readiness: r),
          ),
          gap,
          DashboardCard<List<BodyRegion>>(
            title: 'Ağrı ve sakatlık haritası',
            value: ref.watch(teamBodyMapProvider(teamId)),
            onRetry: retry,
            onTap: () => context.go('/health'),
            data: (regions) => BodyMapView(regions: regions),
          ),
          if (showsCard(flags)) ...[
            gap,
            DashboardListCard<NamedFlag>(
              title: 'Aktif bayraklar',
              showCount: false,
              value: flags,
              onRetry: retry,
              emptyMessage: 'Aktif bayrak yok.',
              onAll: () => context.push('/health/restrictions'),
              rowBuilder: (context, item) => PersonRow(
                name: item.fighterName,
                detail: flagRemaining(item.restriction, now),
                trailing: FlagTag(item.restriction),
                onTap: () => context.push('/health/restrictions'),
              ),
            ),
          ],
          if (showsCard(weights)) ...[
            gap,
            DashboardListCard<WeightAlert>(
              title: 'Kilo uyarıları',
              showCount: false,
              value: weights,
              onRetry: retry,
              emptyMessage: 'Kilo uyarısı yok.',
              rowBuilder: (context, item) => PersonRow(
                name: item.fighter.fullName,
                detail: item.label,
                trailing: WeightSparkline(kg: item.recentKg),
                onTap: () => context.go('/camps/${item.camp.id}/weight'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
