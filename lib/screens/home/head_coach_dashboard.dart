import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/dashboard.dart';
import '../../models/training_session.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/training_provider.dart';
import '../../widgets/team_switcher.dart';
import 'widgets/dashboard_card.dart';

/// Ana sayfada gösterilen en çok dövüşçü sayısı; gerisi S14'te ("Tümü").
const homeStatusLimit = 5;

/// S06, Baş Antrenör varyantı: dövüşçü durum listesi (dikkat gerekenler üstte)
/// ve bugünkü antrenmanlar. Aşağı çekince ikisi de yenilenir.
class HeadCoachDashboard extends ConsumerWidget {
  const HeadCoachDashboard({super.key, required this.teamId});

  final String teamId;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(teamFightersProvider(teamId));
    ref.invalidate(restrictionsProvider(teamId));
    ref.invalidate(painReportsProvider(teamId));
    ref.invalidate(trainingWeekProvider);
    // Hata verse de yenileme göstergesi kapanır; hatayı kartlar kendisi gösterir.
    Future<void> settle(Future<Object?> future) =>
        future.then((_) {}, onError: (_) {});
    await Future.wait([
      settle(ref.refresh(teamStatusProvider(teamId).future)),
      settle(ref.refresh(teamTodayTrainingProvider(teamId).future)),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: ListView(
        // Kartlar ekrana sığsa da aşağı çekerek yenilenebilsin.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 12),
        children: [
          _StatusCard(teamId: teamId),
          const SizedBox(height: 12),
          _TodayCard(teamId: teamId),
        ],
      ),
    );
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = teamStatusProvider(teamId);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();

    return DashboardCard<List<FighterStatus>>(
      title: 'Dövüşçüler · dikkat gerekenler',
      value: ref.watch(provider),
      // Liste beş kaynaktan kurulur; hatalı olan yeniden okunsun diye hepsi
      // geçersiz kılınır.
      onRetry: () {
        ref.invalidate(teamFightersProvider(teamId));
        ref.invalidate(restrictionsProvider(teamId));
        ref.invalidate(painReportsProvider(teamId));
        ref.invalidate(provider);
      },
      isEmpty: (list) => list.isEmpty,
      emptyMessage: 'Takımda dövüşçü yok. Davet koduyla dövüşçü ekle.',
      data: (list) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final status in list.take(homeStatusLimit))
            _StatusRow(status: status, today: now),
          if (list.length > homeStatusLimit)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.go('/fighters'),
                child: Text('Tümü (${list.length}) ›', style: text.labelLarge),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.status, required this.today});

  final FighterStatus status;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final name = status.fighter.fullName;

    return InkWell(
      onTap: () => context.go('/fighters/${status.fighter.userId}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: colors.surfaceContainerHighest,
              child: Text(UserBadge.initials(name), style: text.labelMedium),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(status.campLine(today), style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _AlertChip(status: status),
          ],
        ),
      ),
    );
  }
}

/// Durum etiketi: simge ve yazı birlikte (renk tek başına anlam taşımaz).
class _AlertChip extends StatelessWidget {
  const _AlertChip({required this.status});

  final FighterStatus status;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (color, icon) = switch (status.alert) {
      FighterAlert.restriction => (AppColors.accent, Icons.block),
      FighterAlert.newPain => (AppColors.accent, Icons.healing),
      FighterAlert.weight => (AppColors.warning, Icons.monitor_weight_outlined),
      FighterAlert.none => (AppColors.success, Icons.check_circle_outline),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(status.label, style: text.labelSmall?.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _TodayCard extends ConsumerWidget {
  const _TodayCard({required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;

    return DashboardCard<List<TeamTraining>>(
      title: 'Bugünkü antrenmanlar',
      value: ref.watch(teamTodayTrainingProvider(teamId)),
      onRetry: () {
        ref.invalidate(trainingWeekProvider);
        ref.invalidate(teamFightersProvider(teamId));
      },
      isEmpty: (list) => list.isEmpty,
      emptyMessage: 'Bugün antrenman yok.',
      data: (list) => Column(
        children: [
          for (final item in list)
            InkWell(
              onTap: () => context.go('/training/${item.session.id}'),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Text(
                      DateFormat('HH:mm').format(item.session.scheduledAt),
                      style: text.titleMedium,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${trainingTypeLabels[item.session.type] ?? item.session.type}'
                        ' · ${item.fighterName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      trainingStatusLabels[item.session.status] ??
                          item.session.status,
                      style: text.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
