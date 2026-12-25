import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/dashboard.dart';
import '../../../widgets/status_tag.dart';

/// Takım durumu: ortada "3/6 hazır" yazan halka ve yanında sayılı etiketler.
class ReadinessView extends StatelessWidget {
  const ReadinessView({super.key, required this.readiness});

  final TeamReadiness readiness;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final r = readiness;

    return Row(
      children: [
        Semantics(
          label: '${r.total} dövüşçünün ${r.ready} tanesi sparringe hazır',
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: 104,
            child: CustomPaint(
              painter: _RingPainter([
                (r.ready, StatusTone.success.color),
                (r.light, StatusTone.warning.color),
                (r.banned, StatusTone.danger.color),
              ]),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${r.ready}/${r.total}', style: text.titleLarge),
                      Text(
                        'hazır',
                        style: text.bodySmall?.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              StatusTag(
                tone: StatusTone.success,
                icon: Icons.check,
                label: 'Hazır · ${r.ready}',
              ),
              if (r.light > 0)
                StatusTag(
                  tone: StatusTone.warning,
                  icon: Icons.back_hand_outlined,
                  label: 'Hafif temas · ${r.light}',
                ),
              if (r.banned > 0)
                StatusTag(
                  tone: StatusTone.danger,
                  icon: Icons.block,
                  label: 'Sparring yasak · ${r.banned}',
                ),
              if (r.ready == r.total)
                Text(
                  'Aktif bayrak yok.',
                  style: text.bodySmall?.copyWith(color: muted),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.parts);

  /// (dövüşçü sayısı, renk); sıfır olan parça çizilmez.
  final List<(int, Color)> parts;

  static const _stroke = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final shown = parts.where((p) => p.$1 > 0).toList();
    final total = shown.fold(0, (sum, p) => sum + p.$1);
    if (total == 0) return;
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    // Parçaların arasında küçük boşluk; tek parça varsa tam halka.
    final gap = shown.length > 1 ? 0.07 : 0.0;
    var start = -math.pi / 2;
    for (final (count, color) in shown) {
      final sweep = 2 * math.pi * count / total;
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(sweep - gap, 0.02),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
}
