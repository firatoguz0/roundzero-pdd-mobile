import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../models/fight_camp.dart';
import '../../../widgets/status_tag.dart';

/// Yaklaşan maç: dövüşçü, rakip ve kalan gün; altında başlangıç kilosundan
/// hedefe ilerleme çubuğu. Kilo planın dışındaysa çubuk sarıdır ve nedeni
/// ayrıca yazar (renk tek başına anlam taşımaz).
class UpcomingFightRow extends StatelessWidget {
  const UpcomingFightRow({
    super.key,
    required this.fight,
    required this.today,
    required this.onTap,
  });

  final UpcomingFight fight;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final camp = fight.camp;
    final weight = fight.weight;
    final alert = fight.alert;
    final progress = weight?.progress;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fight.fighter.fullName,
                        style: text.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        camp.opponentName == null
                            ? camp.eventName
                            : 'vs ${camp.opponentName} · ${camp.eventName}',
                        style: muted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  fight.daysLabel(today),
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: fight.isUrgent(today)
                        ? StatusTone.warning
                              .tag(Theme.of(context).brightness)
                              .$2
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (weight == null)
              Text('Son 8 günde sabah tartısı yok.', style: muted)
            else ...[
              if (progress != null) ...[
                Semantics(
                  label:
                      'Kilo hedefine ilerleme yüzde ${(progress * 100).round()}',
                  excludeSemantics: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: colors.surfaceContainerHighest,
                      color: alert == null
                          ? StatusTone.success.color
                          : StatusTone.warning.color,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${formatKg(weight.latest.kg)} kg',
                      style: text.bodySmall,
                    ),
                  ),
                  Text('hedef ${formatKg(weight.goalKg)} kg', style: muted),
                ],
              ),
              if (alert != null) ...[
                const SizedBox(height: 6),
                StatusTag(
                  tone: StatusTone.warning,
                  icon: Icons.monitor_weight_outlined,
                  label: alert.label,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
