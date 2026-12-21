import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../models/dashboard.dart';
import '../../../models/training_session.dart';
import 'status_tag.dart';

/// Bugünün antrenmanları zaman çizgisi olarak: saat, nokta, tür ve dövüşçü.
/// Tamamlanan yeşil dolu, kaçırılan kırmızı dolu, planlı boş nokta; durum
/// ayrıca yazılıdır. Satıra dokununca S23 açılır.
class TodayTimeline extends StatelessWidget {
  const TodayTimeline({super.key, required this.items});

  final List<TeamTraining> items;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        for (final (i, item) in items.indexed)
          InkWell(
            onTap: () => context.go('/training/${item.session.id}'),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 48,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        DateFormat('HH:mm').format(item.session.scheduledAt),
                        style: text.titleSmall,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 20,
                    child: Column(
                      children: [
                        const SizedBox(height: 5),
                        _Dot(status: item.session.status),
                        if (i < items.length - 1)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: colors.outlineVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${trainingTypeLabels[item.session.type] ?? item.session.type}'
                            ' · ${item.fighterName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            trainingStatusLabels[item.session.status] ??
                                item.session.status,
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final fill = switch (status) {
      'completed' => StatusTone.success.color,
      'missed' => StatusTone.danger.color,
      _ => null,
    };
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: fill == null
            ? Border.all(
                color: Theme.of(context).colorScheme.onSurface,
                width: 2,
              )
            : null,
      ),
    );
  }
}
