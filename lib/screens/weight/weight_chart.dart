import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/fight_camp.dart';
import '../../models/weight_log.dart';
import '../../widgets/chart_axis.dart';

/// S19 grafiği: mavi sabah çizgisi, gri akşam noktaları, kesikli hedef çizgisi,
/// kesme bölgesi ve resmi tartı noktası.
class WeightChart extends StatelessWidget {
  const WeightChart({super.key, required this.logs, this.camp});

  final List<WeightLog> logs;
  final FightCamp? camp;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final camp = this.camp;
    DateTime utc(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    final dates = [
      for (final l in logs) utc(l.date),
      if (camp != null) ...[utc(camp.startDate), utc(camp.endDate)],
    ]..sort();
    if (dates.isEmpty) return const SizedBox.shrink();
    final first = dates.first;
    double x(DateTime d) => utc(d).difference(first).inDays.toDouble();
    final lastX = x(dates.last) == 0 ? 1.0 : x(dates.last);

    List<FlSpot> spots(String period) => [
      for (final l in logs)
        if (l.period == period) FlSpot(x(l.date), l.kg),
    ]..sort((a, b) => a.x.compareTo(b.x));
    final target = camp == null || camp.targets.isEmpty
        ? const <FlSpot>[]
        : [
            FlSpot(x(camp.startDate), camp.startKg),
            for (final t in camp.targets) FlSpot(x(t.date), t.kg),
          ];
    final all = [for (final l in logs) l.kg, for (final s in target) s.y];
    if (all.isEmpty) return const SizedBox.shrink();
    final low = all.reduce((a, b) => a < b ? a : b).floorToDouble() - 1;
    final high = all.reduce((a, b) => a > b ? a : b).ceilToDouble() + 1;

    LineChartBarData dots(String period, Color color, double radius) =>
        LineChartBarData(
          spots: spots(period),
          color: Colors.transparent,
          dotData: FlDotData(
            getDotPainter: (_, _, _, _) =>
                FlDotCirclePainter(radius: radius, color: color),
          ),
        );

    final morning = spots('morning');
    final evening = spots('evening');
    final weighIn = spots('weigh_in');
    final eveningColor = colors.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 240,
          child: LineChart(
            LineChartData(
              // Uçtaki noktalar kesilmesin diye yarım gün pay.
              minX: -0.5,
              maxX: lastX + 0.5,
              minY: low,
              maxY: high,
              lineTouchData: const LineTouchData(enabled: false),
              gridData: const FlGridData(drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              rangeAnnotations: RangeAnnotations(
                verticalRangeAnnotations: [
                  if (camp?.cutStart != null)
                    VerticalRangeAnnotation(
                      x1: x(camp!.cutStart!),
                      x2: x(camp.endDate),
                      color: colors.tertiary.withValues(alpha: 0.2),
                    ),
                ],
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                // Uç değerler yandakiyle üst üste binmesin.
                leftTitles: leftAxis(
                  context,
                  36,
                  minIncluded: false,
                  maxIncluded: false,
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: (lastX / 4).ceilToDouble(),
                    // Uç etiketler yandakiyle üst üste binmesin.
                    minIncluded: false,
                    maxIncluded: false,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        DateFormat('dd.MM')
                            .format(first.add(Duration(days: value.round()))),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
              ),
              lineBarsData: [
                if (target.isNotEmpty)
                  LineChartBarData(
                    spots: target,
                    color: colors.secondary,
                    dashArray: [6, 4],
                    dotData: const FlDotData(show: false),
                  ),
                if (evening.isNotEmpty) dots('evening', eveningColor, 4),
                if (morning.isNotEmpty)
                  LineChartBarData(
                    spots: morning,
                    color: AppColors.data,
                    barWidth: 3,
                  ),
                if (weighIn.isNotEmpty) dots('weigh_in', colors.tertiary, 7),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            const _Legend(AppColors.data, 'Sabah'),
            _Legend(eveningColor, 'Akşam'),
            if (target.isNotEmpty)
              _Legend(colors.secondary, 'Hedef', icon: Icons.more_horiz),
            if (camp?.cutStart != null)
              _Legend(colors.tertiary.withValues(alpha: 0.4), 'Kesme dönemi'),
            if (weighIn.isNotEmpty) _Legend(colors.tertiary, 'Resmi tartı'),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label, {this.icon = Icons.circle});

  final Color color;
  final String label;

  /// Kesikli hedef çizgisinde nokta yerine kesikli simge.
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: icon == Icons.circle ? 10 : 16, color: color),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}
