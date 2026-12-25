import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../models/fight_camp.dart';
import '../../../widgets/status_tag.dart';

/// Kilo kartının içi: son sabah kilosu ve başlangıçtan tartı hedefine ilerleme
/// çubuğu. Ayrıntılar Kilo sekmesindedir (karta dokununca açılır).
class WeightProgress extends StatelessWidget {
  const WeightProgress({super.key, required this.summary});

  final WeightSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final latest = summary.latest;
    final isToday = daysUntil(latest.date, DateTime.now()) == 0;
    final left = summary.remainingKg;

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
              child: Text(
                left == 0 ? 'Hedefte' : '${formatKg(left)} kg kaldı',
                style: text.titleSmall,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        Text(
          isToday ? 'Bugünün tartısı' : 'Son tartı: ${formatDate(latest.date)}',
          style: text.bodySmall,
        ),
        if (summary.progress != null) ...[
          const SizedBox(height: 16),
          _ProgressBar(
            progress: summary.progress!,
            tone: summary.hasWarning ? StatusTone.warning : StatusTone.success,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatKg(summary.startKg)} kg',
                  style: text.bodySmall,
                ),
              ),
              Expanded(
                child: Text(
                  '${formatKg(summary.goalKg)} kg',
                  style: text.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ],
        // Sarı renk tek başına kalmasın; nedeni Kilo sekmesinde yazar.
        if (summary.hasWarning) ...[
          const SizedBox(height: 8),
          const StatusTag(
            tone: StatusTone.warning,
            icon: Icons.warning_amber,
            label: 'Planın dışında',
          ),
        ],
      ],
    );
  }
}

/// Dolgulu çubuk ve üzerinde mevcut kiloyu gösteren yuvarlak işaret.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress, required this.tone});

  final double progress;
  final StatusTone tone;

  static const _height = 12.0;
  static const _thumb = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Hedefe ilerleme yüzde ${(progress * 100).round()}',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            final fill = (width * progress).clamp(_height, width);
            return SizedBox(
              height: _thumb,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: _height,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(_height / 2),
                    ),
                  ),
                  Container(
                    width: fill,
                    height: _height,
                    decoration: BoxDecoration(
                      color: tone.color,
                      borderRadius: BorderRadius.circular(_height / 2),
                    ),
                  ),
                  Positioned(
                    left: (fill - _thumb / 2 - _height / 2).clamp(
                      0.0,
                      width - _thumb,
                    ),
                    child: Container(
                      width: _thumb,
                      height: _thumb,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.surface,
                        border: Border.all(color: tone.color, width: 4),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
