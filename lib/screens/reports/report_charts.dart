import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/daily_entry.dart';
import '../../models/fight_camp.dart';
import '../../core/theme/app_theme.dart';
import '../../models/report.dart';
import '../../widgets/status_tag.dart';

const _sleepColor = AppColors.data;

/// Kamp boyunca uyku (saat) ve yorgunluk (1–5) çizgileri, altında ortalamalar.
class CheckinTrend extends StatelessWidget {
  const CheckinTrend({super.key, required this.entries, required this.camp});

  final List<DatedCheckin> entries;
  final FightCamp camp;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    DateTime utc(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    final first = utc(camp.startDate);
    double x(DateTime d) => utc(d).difference(first).inDays.toDouble();
    final lastX = x(camp.endDate) == 0 ? 1.0 : x(camp.endDate);
    final sleep = [
      for (final e in entries)
        if (e.checkin.sleepH != null) FlSpot(x(e.date), e.checkin.sleepH!),
    ];
    final fatigue = [
      for (final e in entries) FlSpot(x(e.date), e.checkin.fatigue.toDouble()),
    ];
    var top = 10.0;
    for (final s in sleep) {
      if (s.y > top) top = s.y.ceilToDouble();
    }
    final avgSleep = formatDecimal(average(sleep.map((s) => s.y)));
    final avgFatigue = formatDecimal(average(fatigue.map((s) => s.y)));
    final summary =
        'Ortalama uyku $avgSleep saat · ortalama yorgunluk $avgFatigue/5';

    LineChartBarData line(List<FlSpot> spots, Color color) =>
        LineChartBarData(spots: spots, color: color, barWidth: 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Uyku ve yorgunluk grafiği. $summary',
          excludeSemantics: true,
          child: SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minX: -0.5,
                maxX: lastX + 0.5,
                minY: 0,
                maxY: top,
                lineTouchData: const LineTouchData(enabled: false),
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: (lastX / 4).ceilToDouble(),
                      minIncluded: false,
                      maxIncluded: false,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          DateFormat('dd.MM')
                              .format(first.add(Duration(days: value.round()))),
                          style: style,
                        ),
                      ),
                    ),
                  ),
                ),
                lineBarsData: [
                  if (sleep.isNotEmpty) line(sleep, _sleepColor),
                  line(fatigue, StatusTone.warning.color),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            const _Legend(_sleepColor, 'Uyku (saat)'),
            _Legend(StatusTone.warning.color, 'Yorgunluk (1–5)'),
          ],
        ),
        const SizedBox(height: 4),
        Text(summary),
      ],
    );
  }
}

/// Haftalık yük çubukları (tamamlanan antrenmanların süre × RPE toplamı).
class WeeklyLoadChart extends StatelessWidget {
  const WeeklyLoadChart({super.key, required this.weeks});

  final List<TrainingWeek> weeks;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    final label = DateFormat('dd.MM');
    // Çok haftada tarihler üst üste binmesin diye birer atlanır.
    final step = weeks.length > 6 ? 2 : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label:
              'Haftalık yük grafiği. ${[for (final w in weeks) '${label.format(w.weekStart)} haftası ${w.load}'].join(', ')}',
          excludeSemantics: true,
          child: SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                barTouchData: const BarTouchData(enabled: false),
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            i % step == 0
                                ? label.format(weeks[i].weekStart)
                                : '',
                            style: style,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (final (i, week) in weeks.indexed)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: week.load.toDouble(),
                          color: AppColors.data,
                          width: 14,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('Haftalık yük (süre × RPE)', style: style),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: color),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}
