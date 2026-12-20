import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../models/fight_camp.dart';

/// Kilo kartının içi: son sabah kilosu, başlangıçtan tartı hedefine ilerleme
/// çubuğu, tartıya kalan kg ve gün, haftalık hedef. Günlük dalgalanma
/// gösterilmez (docs/05, karar 21.12.2026).
class WeightProgress extends StatelessWidget {
  const WeightProgress({super.key, required this.summary});

  final WeightSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final latest = summary.latest;
    final isToday = daysUntil(latest.date, now) == 0;
    final progress = summary.progress;
    final change = summary.change;
    final daysLeft = daysUntil(summary.weighInDate, now);
    final left = summary.remainingKg;
    final diff = summary.diff;

    final remaining = [
      left == 0 ? 'Hedefte' : '${formatKg(left)} kg',
      if (daysLeft > 0) '$daysLeft gün' else if (daysLeft == 0) 'bugün',
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${formatKg(latest.kg)} kg',
              style: text.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isToday
                        ? 'Bugünün tartısı'
                        : 'Son tartı: ${formatDate(latest.date)}',
                    style: text.bodySmall,
                  ),
                  if (change != null)
                    Text(
                      'Son 7 günde ${signedKg(change)}',
                      style: text.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (progress != null) ...[
          const SizedBox(height: 12),
          Semantics(
            label: 'Hedefe ilerleme yüzde ${(progress * 100).round()}',
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: colors.surfaceContainerHighest,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Başlangıç ${formatKg(summary.startKg)}',
                  style: text.bodySmall,
                ),
              ),
              Expanded(
                child: Text(
                  'Tartı hedefi ${formatKg(summary.goalKg)}',
                  style: text.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _InfoBox(label: 'Tartıya kalan', value: remaining),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoBox(
                label: 'Haftalık hedef',
                value: diff == null
                    ? '–'
                    : '${formatKg(summary.target!)} kg (${signedNumber(diff)})',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          Text(
            value,
            style: text.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
