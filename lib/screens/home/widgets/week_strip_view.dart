import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/dashboard.dart';
import '../../../models/training_session.dart';

/// Gün kısaltmaları, pazartesiden başlar.
const weekdayShort = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

const _stateLabels = {
  DayState.none: 'antrenman yok',
  DayState.planned: 'planlı',
  DayState.done: 'tamamlandı',
  DayState.missed: 'kaçırıldı',
  DayState.unmarked: 'işaretlenmedi',
};

/// "Bu hafta" kartının içi: sayaç, yedi günlük şerit ve bugünün antrenmanları.
/// Renk tek başına anlam taşımaz: kutuların içinde simge, altında gün adı ve
/// ekran okuyucu için yazı vardır.
class WeekStripView extends StatelessWidget {
  const WeekStripView({super.key, required this.week});

  final FighterWeek week;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final strip = week.strip;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strip.total == 0
              ? 'Bu hafta planlı antrenman yok.'
              : '${strip.completed}/${strip.total} tamamlandı',
          style: text.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          children: [for (final day in strip.days) Expanded(child: _Day(day))],
        ),
        if (strip.days.any((d) => d.state == DayState.unmarked)) ...[
          const SizedBox(height: 8),
          Text(
            'İşaretlemediğin antrenman var. Antrenman sekmesinden işaretle.',
            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
        const Divider(height: 24),
        if (week.today.isEmpty)
          Text(
            'Bugün antrenman yok.',
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          )
        else
          for (final session in week.today) _SessionRow(session: session),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day);

  final WeekDay day;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final (fill, icon) = switch (day.state) {
      DayState.done => (AppColors.success, Icons.check),
      DayState.missed => (AppColors.accent, Icons.close),
      DayState.planned => (colors.surfaceContainerHighest, Icons.schedule),
      DayState.unmarked => (
        colors.surfaceContainerHighest,
        Icons.question_mark,
      ),
      DayState.none => (Colors.transparent, null),
    };
    final name = weekdayShort[day.date.weekday - 1];

    return Semantics(
      label:
          '$name${day.isToday ? ' (bugün)' : ''}: ${_stateLabels[day.state]}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            Container(
              height: 32,
              // İkonlu gün de boş gün kadar geniş olsun.
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: day.isToday ? colors.onSurface : colors.outlineVariant,
                  width: day.isToday ? 2 : 1,
                ),
              ),
              child: icon == null
                  ? null
                  : Icon(
                      icon,
                      size: 16,
                      color: switch (day.state) {
                        DayState.planned => colors.onSurfaceVariant,
                        DayState.unmarked => colors.onSurface,
                        _ => Colors.white,
                      },
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              style: text.labelSmall?.copyWith(
                fontWeight: day.isToday ? FontWeight.bold : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return InkWell(
      onTap: () => context.push('/training/${session.id}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Text(
              DateFormat('HH:mm').format(session.scheduledAt),
              style: text.titleMedium,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    session.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${trainingTypeLabels[session.type] ?? session.type}'
                    ' · ${session.durationMin} dk',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(session.statusLabel(DateTime.now()), style: text.labelMedium),
          ],
        ),
      ),
    );
  }
}
