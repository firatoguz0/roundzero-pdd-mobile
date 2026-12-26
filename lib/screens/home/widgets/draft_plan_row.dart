import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../widgets/status_tag.dart';

/// Bitmeyen maç planı: solda maça kalan gün (14 gün ve altı kırmızı), yanda
/// dövüşçü, rakip ve "N/M raunt yazıldı" ile raunt başına bir parça.
class DraftPlanRow extends StatelessWidget {
  const DraftPlanRow({
    super.key,
    required this.item,
    required this.today,
    required this.onTap,
  });

  final NamedDraft item;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final draft = item.draft;
    final days = daysUntil(draft.fightDate, today);
    final urgent = item.isUrgent(today);
    final (background, foreground) = urgent
        ? StatusTone.warning.tag(Theme.of(context).brightness)
        : (colors.surfaceContainerHighest, colors.onSurface);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Semantics(
              label: 'Maça $days gün kaldı',
              excludeSemantics: true,
              child: Container(
                width: 48,
                // Büyük yazıda kutu da büyür.
                constraints: const BoxConstraints(minHeight: 48),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$days',
                      style: text.titleMedium?.copyWith(color: foreground),
                    ),
                    Text(
                      'gün',
                      style: text.labelSmall?.copyWith(color: foreground),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: item.fighterName,
                      style: text.titleSmall,
                      children: [
                        if (draft.opponentName != null)
                          TextSpan(
                            text: '  vs ${draft.opponentName}',
                            style: muted,
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (var i = 0; i < draft.scheduledRounds; i++)
                        Container(
                          width: 22,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i < draft.writtenRounds
                                ? StatusTone.success.color
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          '${draft.writtenRounds}/${draft.scheduledRounds} raunt yazıldı',
                          style: muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
