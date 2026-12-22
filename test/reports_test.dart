import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/models/report.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/screens/weight/weight_chart.dart';

import 'helpers/fakes.dart';

FightCamp _camp(
  String id, {
  String fighterId = 'u1',
  String status = 'active',
  DateTime? start,
  String? result,
}) => FightCamp(
  id: id,
  fighterId: fighterId,
  status: status,
  startDate: start ?? DateTime(2026, 12, 1),
  endDate: (start ?? DateTime(2026, 12, 1)).add(const Duration(days: 40)),
  eventName: 'Maç $id',
  fightDate: (start ?? DateTime(2026, 12, 1)).add(const Duration(days: 40)),
  opponentName: 'K. Aydın',
  result: result,
  method: result == null ? null : 'decision',
  startKg: 80,
  targetKg: 70,
);

Injury _injury(String id, DateTime date, {String fighterId = 'u1'}) => Injury(
  id: id,
  fighterId: fighterId,
  categoryName: 'Diz',
  severity: 2,
  status: 'active',
  occurredOn: date,
);

Fighter _fighter(String id, String name) => Fighter(
  fullName: name,
  profile: FighterProfile(userId: id),
);

/// Kampı "c1" olan bir dövüşçünün her bölümde verisi.
void _fill(TestApp app) {
  app.camps.camps = [
    _camp(
      'c0',
      status: 'completed',
      start: DateTime(2026, 6, 1),
      result: 'win',
    ),
    _camp('c1'),
  ];
  app.weights.logs = [
    WeightLog(id: 'w1', date: DateTime(2026, 12, 2), period: 'morning', kg: 79),
    // Kamp aralığı dışında.
    WeightLog(id: 'w0', date: DateTime(2026, 6, 2), period: 'morning', kg: 82),
  ];
  app.checkins.range = [
    DatedCheckin(
      DateTime(2026, 12, 2),
      const DailyCheckin(fatigue: 2, sleepH: 6),
    ),
    DatedCheckin(
      DateTime(2026, 12, 3),
      const DailyCheckin(fatigue: 4, sleepH: 8),
    ),
  ];
  app.reports.training['c1'] = TrainingSummary([
    TrainingWeek(
      weekStart: DateTime(2026, 11, 30),
      completed: 2,
      missed: 1,
      load: 600,
    ),
    TrainingWeek(
      weekStart: DateTime(2026, 12, 7),
      completed: 1,
      missed: 0,
      load: 300,
    ),
  ]);
  app.reports.sparring['c1'] = const SparringSummary(
    roundCount: 12,
    avgRating: 6.8,
    strikeDiff: 41,
  );
  app.health.injuries = [
    _injury('i1', DateTime(2026, 12, 5)),
    _injury('i2', DateTime(2026, 11, 5)),
    _injury('i3', DateTime(2026, 12, 5), fighterId: 'u2'),
  ];
}

Future<TestApp> _open(
  WidgetTester tester,
  TeamRole role, {
  void Function(TestApp app)? arrange,
  Size size = const Size(400, 2400),
  bool openReports = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(
    userId: role == TeamRole.fighter ? 'u1' : 'x1',
    memberships: [membership(role)],
  );
  app.fighters.fighters = [
    _fighter('u1', 'Ayşe Kara'),
    _fighter('u2', 'Berk Demir'),
  ];
  arrange?.call(app);
  await app.pump(tester);
  if (openReports) {
    await tester.tap(find.byTooltip('Raporlar'));
    await tester.pumpAndSettle();
  }
  return app;
}

void main() {
  group('Rapor hesapları', () {
    test('uyum: completed / (completed + missed); ikisi de yoksa null', () {
      final week = TrainingWeek(
        weekStart: DateTime(2026, 12, 7),
        completed: 3,
        missed: 1,
        load: 100,
      );
      expect(TrainingSummary([week]).compliance, 75);
      expect(const TrainingSummary([]).compliance, isNull);
    });

    test('view satırları okunur', () {
      final week = TrainingWeek.fromJson({
        'week_start': '2026-12-07',
        'completed': 2,
        'missed': 0,
        'weekly_load': 540,
      });
      expect((week.completed, week.load), (2, 540));
      final sparring = SparringSummary.fromJson({
        'round_count': 3,
        'avg_rating': null,
        'strike_diff': -4,
      });
      expect((sparring.avgRating, sparring.strikeDiff), (null, -4));
      expect(formatDecimal(6.75), '6,8');
      expect(formatDecimal(null), '–');
    });
  });

  group('S32 Raporlar', () {
    testWidgets('Baş Antrenör bütün bölümleri kamp aralığına göre görür', (
      tester,
    ) async {
      await _open(tester, TeamRole.headCoach, arrange: _fill);

      // Aktif kamp ön seçili.
      expect(find.text('Maç c1 · vs K. Aydın'), findsOneWidget);
      expect(find.text('01.12.2026 – 10.01.2027'), findsOneWidget);
      expect(find.byType(WeightChart), findsOneWidget);
      expect(
        tester.widget<WeightChart>(find.byType(WeightChart)).logs,
        hasLength(1),
      );
      expect(
        find.text('Ortalama uyku 7,0 saat · ortalama yorgunluk 3,0/5'),
        findsOneWidget,
      );
      expect(find.text('%75'), findsOneWidget);
      expect(find.text('12'), findsWidgets);
      expect(find.text('6,8'), findsOneWidget);
      expect(find.text('+41'), findsOneWidget);
      expect(find.text('Kamp döneminde 1 sakatlık kaydı.'), findsOneWidget);
    });

    testWidgets('kamp değişince o kampın verisi ve sonucu görünür', (
      tester,
    ) async {
      await _open(tester, TeamRole.headCoach, arrange: _fill);
      await tester.tap(find.text('Maç c1 · Aktif'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Maç c0 · Bitti').last);
      await tester.pumpAndSettle();

      expect(find.text('Maç sonucu: Galibiyet · Hakem kararı'), findsOneWidget);
      expect(find.text('Kamp döneminde antrenman yok.'), findsOneWidget);
      expect(find.text('Kamp döneminde sparring yok.'), findsOneWidget);
      expect(find.text('Kamp döneminde sakatlık kaydı yok.'), findsOneWidget);
    });

    testWidgets('Branş Antrenörü kilo, günlük durum ve sağlık görmez', (
      tester,
    ) async {
      await _open(tester, TeamRole.assistantCoach, arrange: _fill);
      expect(find.text('Antrenman'), findsWidgets);
      expect(find.text('+41'), findsOneWidget);
      expect(find.text('Kilo'), findsNothing);
      expect(find.text('Günlük durum'), findsNothing);
      expect(find.text('Sağlık'), findsNothing);
      expect(find.byType(WeightChart), findsNothing);
    });

    testWidgets('Fizyo sparring bölümünü görmez', (tester) async {
      await _open(tester, TeamRole.physio, arrange: _fill);
      expect(find.byType(WeightChart), findsOneWidget);
      expect(find.text('%75'), findsOneWidget);
      expect(find.text('+41'), findsNothing);
      expect(find.text('vuruş farkı'), findsNothing);
    });

    testWidgets('dövüşçü yalnız kamp seçer', (tester) async {
      await _open(tester, TeamRole.fighter, arrange: _fill);
      expect(find.text('Dövüşçü'), findsNothing);
      expect(find.text('Maç c1 · vs K. Aydın'), findsOneWidget);
      expect(find.text('%75'), findsOneWidget);
    });

    testWidgets('kampı olmayan dövüşçüde boş durum', (tester) async {
      await _open(tester, TeamRole.headCoach);
      expect(find.text('Bu dövüşçünün kampı yok.'), findsOneWidget);
    });

    testWidgets('bir bölümün hatası diğerlerini etkilemez', (tester) async {
      final app = await _open(
        tester,
        TeamRole.headCoach,
        arrange: (app) {
          _fill(app);
          app.reports.trainingFailure = const AppFailure('Bağlantı hatası.');
        },
      );
      expect(find.text('Bağlantı hatası.'), findsOneWidget);
      expect(find.text('+41'), findsOneWidget);

      app.reports.trainingFailure = null;
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('%75'), findsOneWidget);
    });

    testWidgets('dövüşçü detayından o dövüşçü seçili açılır', (tester) async {
      await _open(
        tester,
        TeamRole.headCoach,
        openReports: false,
        arrange: (app) => app.camps.camps = [_camp('c2', fighterId: 'u2')],
      );
      await tester.tap(find.text('Dövüşçüler').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Berk Demir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Raporlar'));
      await tester.pumpAndSettle();

      expect(find.text('Maç c2 · vs K. Aydın'), findsOneWidget);
    });

    testWidgets('360 dp genişlikte taşma olmaz', (tester) async {
      await _open(
        tester,
        TeamRole.headCoach,
        size: const Size(360, 740),
        arrange: _fill,
      );
      await tester.scrollUntilVisible(
        find.text('Sağlık'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
