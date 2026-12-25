import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../models/sparring.dart' show intensityLabels, signed;
import '../../../widgets/status_tag.dart';

/// Çubukların altındaki küçük açıklama.
class SparringLegend extends StatelessWidget {
  const SparringLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
    return Wrap(
      spacing: 12,
      children: [
        item(StatusTone.danger.color, 'Yediği vuruş'),
        item(StatusTone.success.color, 'Attığı vuruş'),
      ],
    );
  }
}

/// Bir sparring: dövüşçü, partner, yoğunluk, vuruş farkı ve iki yönlü çubuk
/// (solda yenilen kırmızı, sağda atılan yeşil). [scale] çubukların en büyük
/// sayısıdır; rauntsuz kayıtta çubuk yerine metin yazar.
class SparringBarsRow extends StatelessWidget {
  const SparringBarsRow({
    super.key,
    required this.item,
    required this.scale,
    required this.onTap,
  });

  final NamedSparring item;
  final int scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final brightness = Theme.of(context).brightness;
    final diffTone = item.diff > 0
        ? StatusTone.success
        : item.diff < 0
        ? StatusTone.danger
        : null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: item.fighterName,
                      style: text.titleSmall,
                      children: [
                        TextSpan(
                          text: '  vs ${item.session.partnerName}',
                          style: muted,
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    intensityLabels[item.session.intensity] ??
                        item.session.intensity,
                    style: text.labelSmall,
                  ),
                ),
                if (item.hasRounds) ...[
                  const SizedBox(width: 8),
                  Text(
                    signed(item.diff),
                    style: text.titleSmall?.copyWith(
                      color: diffTone?.tag(brightness).$2,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            if (!item.hasRounds)
              Text('Raunt girilmemiş.', style: muted)
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _Bar(
                      factor: item.absorbed / scale,
                      color: StatusTone.danger.color,
                      alignment: Alignment.centerRight,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: _Bar(
                      factor: item.landed / scale,
                      color: StatusTone.success.color,
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${item.absorbed}', style: muted),
                  Text('${item.landed}', style: muted),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.factor,
    required this.color,
    required this.alignment,
  });

  final double factor;
  final Color color;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 8,
    child: FractionallySizedBox(
      alignment: alignment,
      widthFactor: factor.clamp(0.0, 1.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    ),
  );
}
