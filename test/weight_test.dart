import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/weight_log.dart';

import 'helpers/fakes.dart';

WeightLog _log(int day, double kg, [String period = 'morning']) => WeightLog(
  id: '$period-$day',
  date: DateTime(2026, 12, day),
  period: period,
  kg: kg,
);

FightCamp _camp({DateTime? cutStart, String status = 'active'}) => FightCamp(
  id: 'c1',
  fighterId: 'u1',
  status: status,
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2026, 12, 29),
  eventName: 'Kafes 12',
  fightDate: DateTime(2026, 12, 30),
  startKg: 76,
  targetKg: 70,
  cutStart: cutStart,
  cutKg: cutStart == null ? null : 72,
  targets: [
    WeightTarget(DateTime(2026, 12, 8), 75),
    WeightTarget(DateTime(2026, 12, 15), 74),
    WeightTarget(DateTime(2026, 12, 29), 70),
  ],
);

Future<TestApp> _open(
  WidgetTester tester, {
  required TeamRole role,
  required String path,
  List<WeightLog> logs = const [],
  FightCamp? camp,
}) async {
  tester.view.physicalSize = const Size(400, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: 'u1', memberships: [membership(role)]);
  app.weights.logs = logs;
  app.camps.camps = [?camp];
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

void main() {
  group('BR-07 kilo uyarısı', () {
    test('günün hedefi sıradaki hedeftir; geçmişse sonuncusu', () {
      final targets = _camp().targets;
      expect(targetFor(targets, DateTime(2026, 12, 2)), 75);
      expect(targetFor(targets, DateTime(2026, 12, 8)), 75);
      expect(targetFor(targets, DateTime(2026, 12, 9)), 74);
      expect(targetFor(targets, DateTime(2027, 1, 5)), 70);
      expect(targetFor(const [], DateTime(2026, 12, 2)), isNull);
    });

    test('%2 sınırı: tam sınır uyarı değil, üstü uyarı', () {
      // Hedef 75 → sınır 76,5
      expect(weightWarning(_camp(), [_log(2, 76.5)]), isNull);
      expect(weightWarning(_camp(), [_log(2, 76.6)])!.overTarget, isTrue);
    });

    test('%1,5 düşüş: yalnız son 7 gün', () {
      // 76'nın %1,5'i 1,14 kg
      expect(weightWarning(_camp(), [_log(1, 76), _log(8, 74.9)]), isNull);
      final warning = weightWarning(_camp(), [_log(1, 76), _log(8, 74.8)]);
      expect(warning!.fastDrop, isTrue);
      expect(weightWarning(_camp(), [_log(1, 76), _log(9, 74)]), isNull);
    });

    test('akşam tartısı, kesme dönemi, kapalı kamp ve kampsız uyarı yok', () {
      expect(weightWarning(_camp(), [_log(2, 80, 'evening')]), isNull);
      expect(weightWarning(null, [_log(2, 80)]), isNull);
      expect(weightWarning(_camp(status: 'completed'), [_log(2, 80)]), isNull);
      final cut = _camp(cutStart: DateTime(2026, 12, 26));
      expect(weightWarning(cut, [_log(25, 73)]), isNotNull);
      expect(weightWarning(cut, [_log(26, 73)]), isNull);
    });

    test('tartı gününden sonraki tartıda uyarı yok', () {
      final end = _camp().endDate;
      WeightLog morning(int offset) => WeightLog(
        id: 'w$offset',
        date: DateTime(end.year, end.month, end.day + offset),
        period: 'morning',
        kg: 80,
      );
      expect(weightWarning(_camp(), [morning(0)]), isNotNull);
      expect(weightWarning(_camp(), [morning(1)]), isNull);
      final cut = _camp(cutStart: DateTime(2026, 12, 26));
      expect(weightWarning(cut, [morning(1)]), isNull);
    });
  });

  group('S19', () {
    testWidgets('dövüşçü: uyarı, özet ve grafik; satıra dokunulmaz', (
      tester,
    ) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/weight',
        camp: _camp(),
        logs: [_log(2, 77), _log(2, 77.4, 'evening')],
      );
      expect(find.byType(LineChart), findsOneWidget);
      expect(find.textContaining('Kilon planın dışında'), findsOneWidget);
      expect(find.text('+2 kg'), findsOneWidget);
      expect(find.text('02.12.2026 · Akşam'), findsOneWidget);
      await tester.tap(find.text('02.12.2026 · Sabah'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('kayıt yoksa boş durum', (tester) async {
      await _open(tester, role: TeamRole.fighter, path: '/weight');
      expect(find.text('Henüz tartı yok'), findsOneWidget);
    });

    testWidgets('Baş Antrenör kiloyu düzeltir', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/camps/c1/weight',
        camp: _camp(),
        logs: [_log(2, 47.6)],
      );
      await tester.tap(find.text('02.12.2026 · Sabah'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '74,6');
      await tester.tap(find.widgetWithText(FilledButton, 'Kaydet'));
      await tester.pumpAndSettle();
      expect(app.weights.corrected.single, (id: 'morning-2', kg: 74.6));
    });

    testWidgets('fizyo okur, düzeltemez', (tester) async {
      await _open(
        tester,
        role: TeamRole.physio,
        path: '/camps/c1/weight',
        camp: _camp(),
        logs: [_log(2, 75)],
      );
      await tester.tap(find.text('02.12.2026 · Sabah'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
