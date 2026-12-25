import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../models/dashboard.dart';
import '../../models/fight_camp.dart';
import '../../models/sparring.dart';
import '../../providers/camp_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/training_provider.dart';
import '../../providers/weight_provider.dart';
import '../../widgets/restriction_banner.dart';
import 'widgets/dashboard_card.dart';
import 'widgets/week_strip_view.dart';
import 'widgets/weight_progress.dart';
import 'widgets/wellness_view.dart';

/// S06, dövüşçü varyantı. Kampı olanda: bayrak, maça kalan gün, kilo ilerlemesi,
/// haftalık antrenman şeridi. Kampı olmayanda kilo yerine "Son 7 gün" kartı
/// (uyku, yorgunluk, ağrı) gelir. Aşağı çekince hepsi yenilenir.
class FighterDashboard extends ConsumerWidget {
  const FighterDashboard({super.key, required this.fighter});

  final FighterKey fighter;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(restrictionsProvider(fighter.teamId));
    ref.invalidate(activeCampProvider(fighter));
    ref.invalidate(weightLogsProvider(fighter));
    ref.invalidate(trainingWeekProvider);
    ref.invalidate(fighterWellnessProvider(fighter));
    // Hata verse de yenileme göstergesi kapanır; hatayı kartlar kendisi gösterir.
    Future<void> settle(Future<Object?> future) =>
        future.then((_) {}, onError: (_) {});
    final camp = ref.read(activeCampProvider(fighter).future);
    await Future.wait([
      settle(ref.read(restrictionsProvider(fighter.teamId).future)),
      settle(camp),
      settle(ref.read(fighterWeekProvider(fighter).future)),
      // Hangi kartın görüneceği kampa bağlı.
      settle(
        camp.then(
          (c) => c == null
              ? ref.read(fighterWellnessProvider(fighter).future)
              : ref.read(fighterWeightProvider(fighter).future),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: 12);
    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        // Kartlar ekrana sığsa da aşağı çekerek yenilenebilsin.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          _FlagCard(teamId: fighter.teamId),
          _CampSection(fighter: fighter),
          gap,
          _WeekCard(fighter: fighter),
          gap,
          OutlinedButton.icon(
            onPressed: () => context.push(AppTab.health.path),
            icon: Icon(AppTab.health.icon),
            label: const Text('Sağlığım'),
          ),
        ],
      ),
    );
  }
}

/// Bugün geçerli en ağır bayrak; yoksa hiçbir şey göstermez.
class _FlagCard extends ConsumerWidget {
  const _FlagCard({required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restrictions = restrictionsProvider(teamId);

    return ref
        .watch(restrictions)
        .when(
          loading: () => const SizedBox.shrink(),
          // Uyarı sessizce kaybolmasın: yüklenemediği söylenir.
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(restrictions),
            child: const Text('Kısıtlamalar yüklenemedi · Tekrar dene'),
          ),
          data: (list) {
            final active = restrictionOn(list, DateTime.now());
            if (active == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RestrictionBanner(
                active,
                title: active.level == noSparring
                    ? 'Sparring yapman yasak'
                    : 'Hafif temas: yalnız hafif sparring',
                onTap: () => context.push('/health/restrictions'),
              ),
            );
          },
        );
  }
}

/// Kampa bağlı kartlar. Kamp varsa maça kalan gün ve kilo; yoksa "kampın yok"
/// bilgisi ve "Son 7 gün" kartı. Kamp yüklenirken veya hata verirken yalnız
/// kamp kartı kendi durumunu gösterir.
class _CampSection extends ConsumerWidget {
  const _CampSection({required this.fighter});

  final FighterKey fighter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = activeCampProvider(fighter);
    final value = ref.watch(provider);
    final text = Theme.of(context).textTheme;
    const gap = SizedBox(height: 12);

    if (value.hasValue && value.value == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.event_busy_outlined),
              title: const Text('Şu an kampın yok'),
              subtitle: Text(
                'Kamp açılınca maç ve kilo hedefin burada görünür.',
                style: text.bodySmall,
              ),
            ),
          ),
          gap,
          WellnessCard(fighter: fighter),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardCard<FightCamp?>(
          value: value,
          onRetry: () => ref.invalidate(provider),
          onTap: value.value == null
              ? null
              : () => context.push('/camps/${value.value!.id}'),
          data: (camp) {
            final days = daysUntil(camp!.fightDate, DateTime.now());
            final headline = days > 0
                ? 'MAÇA $days GÜN'
                : days == 0
                ? 'MAÇ BUGÜN'
                : 'Maç tarihi geçti';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'vs. ${camp.opponentName ?? 'rakip belirsiz'} · ${camp.eventName}',
                ),
                Text(formatDate(camp.fightDate), style: text.bodySmall),
              ],
            );
          },
        ),
        if (value.value != null) ...[gap, WeightCard(fighter: fighter)],
      ],
    );
  }
}

/// Kampı olan dövüşçünün kilo kartı.
class WeightCard extends ConsumerWidget {
  const WeightCard({super.key, required this.fighter});

  final FighterKey fighter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DashboardCard<WeightSummary?>(
      title: 'Son sabah kilosu',
      value: ref.watch(fighterWeightProvider(fighter)),
      onRetry: () {
        ref.invalidate(activeCampProvider(fighter));
        ref.invalidate(weightLogsProvider(fighter));
      },
      isEmpty: (summary) => summary == null,
      emptyMessage: 'Henüz sabah tartısı yok.',
      onTap: () => context.go(AppTab.weight.path),
      data: (summary) => WeightProgress(summary: summary!),
    );
  }
}

/// Bu haftanın antrenman şeridi ve bugünün antrenmanları.
class _WeekCard extends ConsumerWidget {
  const _WeekCard({required this.fighter});

  final FighterKey fighter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DashboardCard<FighterWeek>(
      title: 'Bu hafta · antrenman',
      value: ref.watch(fighterWeekProvider(fighter)),
      onRetry: () => ref.invalidate(trainingWeekProvider),
      data: (week) => WeekStripView(week: week),
    );
  }
}
