import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../models/dashboard.dart';
import '../../../models/training_session.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../providers/fighter_provider.dart';
import '../../../providers/training_provider.dart';
import 'dashboard_card.dart';

/// "Bugünkü antrenmanlar": takımın bugünkü antrenmanları (Baş Antrenör ve
/// Branş Antrenörü ana sayfası). Satıra dokununca S23 açılır.
class TeamTodayCard extends ConsumerWidget {
  const TeamTodayCard({super.key, required this.teamId});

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
