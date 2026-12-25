import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/team_role.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/dashboard.dart';
import '../../../models/fight_camp.dart';
import '../../../providers/camp_provider.dart';
import '../../../providers/dashboard_provider.dart';
import 'dashboard_card.dart';
import 'week_strip_view.dart';

/// Kampı olmayan dövüşçünün "Son 7 gün" kartı. Çubuk uyku saatini, nokta
/// yorgunluğu (yeşil düşük, kırmızı yüksek) gösterir; ağrı bildirilen günün
/// üstünde simge çıkar. Ayrıntı "Sağlığım"dadır.
class WellnessCard extends ConsumerWidget {
  const WellnessCard({super.key, required this.fighter});

  final FighterKey fighter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = fighterWellnessProvider(fighter);

    return DashboardCard<Wellness>(
      title: 'Son 7 gün · uyku, yorgunluk, ağrı',
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      isEmpty: (wellness) => wellness.isEmpty,
      emptyMessage: 'Son 7 günde kayıt yok. Günlük girişle başlayabilirsin.',
      onTap: () => context.push(AppTab.health.path),
      data: (wellness) => _WellnessChart(wellness: wellness),
    );
  }
}

/// Uyku çubuğunun en yüksek değeri (saat).
const _maxSleep = 10.0;
const _barArea = 56.0;

class _WellnessChart extends StatelessWidget {
  const _WellnessChart({required this.wellness});

  final Wellness wellness;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pain = wellness.painCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final day in wellness.days) Expanded(child: _Column(day)),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Çubuk uyku saati, nokta yorgunluk (yeşil düşük, kırmızı yüksek).',
          style: text.bodySmall,
        ),
        Text(
          pain == 0
              ? 'Son 7 günde ağrı bildirimi yok.'
              : 'Son 7 günde $pain ağrı bildirimi.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _Column extends StatelessWidget {
  const _Column(this.day);

  final WellnessDay day;

  String get _description {
    final name = weekdayShort[day.date.weekday - 1];
    final sleep = day.sleepH == null
        ? 'uyku girilmedi'
        : 'uyku ${formatKg(day.sleepH!)} saat';
    final fatigue = day.fatigue == null
        ? 'yorgunluk girilmedi'
        : 'yorgunluk ${day.fatigue}';
    return '$name: $sleep, $fatigue${day.hasPain ? ', ağrı bildirimi var' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final sleep = day.sleepH;
    final barHeight = sleep == null
        ? 0.0
        : (sleep / _maxSleep).clamp(0.05, 1.0) * _barArea;
    final fatigueColor = switch (day.fatigue) {
      null => null,
      <= 2 => AppColors.success,
      3 => AppColors.warning,
      _ => AppColors.accent,
    };

    return Semantics(
      label: _description,
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              height: 20,
              child: day.hasPain
                  ? Icon(Icons.healing, size: 16, color: colors.error)
                  : null,
            ),
            SizedBox(
              height: _barArea,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: 16,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fatigueColor,
                border: fatigueColor == null
                    ? Border.all(color: colors.outline)
                    : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(weekdayShort[day.date.weekday - 1], style: text.labelSmall),
          ],
        ),
      ),
    );
  }
}
