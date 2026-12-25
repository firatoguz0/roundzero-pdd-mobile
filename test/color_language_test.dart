import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/theme/app_theme.dart';
import 'package:roundzero/models/dashboard.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/screens/home/widgets/weight_progress.dart';
import 'package:roundzero/screens/training/training_week_view.dart';
import 'package:roundzero/screens/weight/weight_chart.dart';
import 'package:roundzero/widgets/restriction_banner.dart';
import 'package:roundzero/widgets/status_tag.dart';

/// docs/05 "Renk dili": aynı renk her ekranda aynı anlamda.
Future<void> _pump(WidgetTester tester, Widget child, {ThemeData? theme}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.dark,
        home: Scaffold(body: child),
      ),
    );

/// WCAG kontrast oranı.
double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

FightCamp _camp() => FightCamp(
  id: 'c1',
  fighterId: 'u1',
  status: 'active',
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2026, 12, 29),
  eventName: 'Kafes 12',
  fightDate: DateTime(2026, 12, 30),
  startKg: 76,
  targetKg: 70,
  targets: [WeightTarget(DateTime(2026, 12, 29), 72)],
);

WeightLog _log(int day, double kg, [String period = 'morning']) => WeightLog(
  id: '$day$period',
  date: DateTime(2026, 12, day),
  period: period,
  kg: kg,
);

/// Çizilen kutuların renkleri.
Set<Color?> _boxColors(WidgetTester tester) => {
  for (final c in tester.widgetList<Container>(find.byType(Container)))
    if (c.decoration case final BoxDecoration d) d.color,
};

void main() {
  test('etiket yazıları iki temada da okunur (en az 4,5:1)', () {
    for (final tone in StatusTone.values) {
      for (final brightness in Brightness.values) {
        final (background, foreground) = tone.tag(brightness);
        expect(
          _contrast(background, foreground),
          greaterThanOrEqualTo(4.5),
          reason: '$tone $brightness',
        );
      }
    }
  });

  test('veri rengi iki zeminde de seçilir (en az 3:1)', () {
    for (final theme in [AppTheme.dark, AppTheme.light]) {
      expect(
        _contrast(AppColors.data, theme.cardTheme.color!),
        greaterThanOrEqualTo(3),
      );
    }
  });

  testWidgets('bayrak şeridi: yasak kırmızı, hafif temas sarı', (tester) async {
    for (final theme in [AppTheme.dark, AppTheme.light]) {
      for (final (level, tone) in [
        (noSparring, StatusTone.danger),
        (lightContact, StatusTone.warning),
      ]) {
        await _pump(
          tester,
          RestrictionBanner(
            Restriction(level: level, startsOn: DateTime(2026, 12, 1)),
            title: 'Bayrak',
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Card>(find.byType(Card)).color,
          tone.tag(theme.brightness).$1,
        );
      }
    }
  });

  testWidgets('dövüşçünün kilo çubuğu: yeşil; uyarı varsa sarı ve yazılı', (
    tester,
  ) async {
    await _pump(
      tester,
      WeightProgress(summary: weightSummary(_camp(), [_log(10, 73)])!),
    );
    expect(_boxColors(tester), contains(AppColors.success));
    expect(find.text('Planın dışında'), findsNothing);

    await _pump(
      tester,
      WeightProgress(summary: weightSummary(_camp(), [_log(10, 75)])!),
    );
    expect(_boxColors(tester), contains(AppColors.warning));
    expect(_boxColors(tester), isNot(contains(AppColors.success)));
    expect(find.text('Planın dışında'), findsOneWidget);
  });

  testWidgets('kilo grafiği: sabah mavi, akşam gri', (tester) async {
    await _pump(
      tester,
      WeightChart(
        logs: [_log(9, 74), _log(10, 73), _log(10, 74, 'evening')],
        camp: _camp(),
      ),
    );
    final legend = [
      for (final i in tester.widgetList<Icon>(find.byIcon(Icons.circle)))
        i.color,
    ];
    expect(legend.take(2), [
      AppColors.data,
      AppTheme.dark.colorScheme.onSurfaceVariant,
    ]);
    expect(legend, isNot(contains(AppColors.accent)));
    // Hedef kesikli çizgidir; akşam noktasıyla karışmaz.
    expect(find.byIcon(Icons.more_horiz), findsOneWidget);
  });

  testWidgets('takvim simgeleri: tamamlandı yeşil, kaçırıldı kırmızı', (
    tester,
  ) async {
    for (final (status, color) in [
      ('completed', AppColors.success),
      ('missed', AppColors.accent),
      ('cancelled', null),
    ]) {
      await _pump(
        tester,
        TrainingTile(
          session: TrainingSession(
            id: 's',
            version: 1,
            fighterId: 'u1',
            type: 'striking',
            title: 'Pad',
            scheduledAt: DateTime(2026, 12, 1, 10),
            durationMin: 60,
            status: status,
          ),
        ),
      );
      expect(
        tester.widget<Icon>(find.byIcon(trainingStatusIcons[status]!)).color,
        color,
      );
    }
  });
}
