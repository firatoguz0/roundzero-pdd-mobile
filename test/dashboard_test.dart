import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/dashboard.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/widgets/team_switcher.dart';

import 'helpers/fakes.dart';

final _today = DateTime(2026, 12, 21);

WeightLog _log(int day, double kg, [String period = 'morning']) => WeightLog(
  id: '$period-$day',
  date: DateTime(2026, 12, day),
  period: period,
  kg: kg,
);

FightCamp _camp({
  List<WeightTarget>? targets,
  DateTime? fightDate,
  DateTime? endDate,
  String? opponent = 'K. Aydın',
}) => FightCamp(
  id: 'c1',
  fighterId: 'u1',
  status: 'active',
  startDate: DateTime(2026, 12, 1),
  endDate: endDate ?? DateTime(2027, 1, 20),
  eventName: 'Kafes 12',
  fightDate: fightDate ?? DateTime(2027, 1, 21),
  opponentName: opponent,
  startKg: 80,
  targetKg: 70,
  targets:
      targets ??
      [
        WeightTarget(DateTime(2026, 12, 18), 76),
        WeightTarget(DateTime(2026, 12, 25), 74),
        WeightTarget(DateTime(2027, 1, 20), 70),
      ],
);

TrainingSession _session(
  String id,
  DateTime at, {
  String status = 'planned',
  String title = 'Sabah koşusu',
}) => TrainingSession(
  id: id,
  version: 1,
  fighterId: 'u1',
  type: 'conditioning',
  title: title,
  scheduledAt: at,
  durationMin: 45,
  status: status,
);

/// Bugünün tarihli sabah tartısı (ana sayfa gerçek saati kullanır).
WeightLog _morningToday(double kg) {
  final now = DateTime.now();
  return WeightLog(
    id: 'today',
    date: DateTime(now.year, now.month, now.day),
    period: 'morning',
    kg: kg,
  );
}

DateTime _todayAt(int hour) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour);
}

void main() {
  group('ana sayfa hesapları', () {
    test('haftalık hedef: bugüne eşit veya sonraki ilk satır, yoksa null', () {
      final camp = _camp();
      expect(nextTarget(camp, DateTime(2026, 12, 18))!.kg, 76);
      expect(nextTarget(camp, DateTime(2026, 12, 19))!.kg, 74);
      expect(nextTarget(camp, DateTime(2026, 12, 25))!.kg, 74);
      // Tüm satırlar geçmişte: hedef yok (kart kampın hedef kilosunu kullanır).
      expect(
        nextTarget(
          _camp(targets: [WeightTarget(DateTime(2026, 12, 1), 75)]),
          _today,
        ),
        isNull,
      );
    });

    test('kilo özeti: son sabah kilosu, ilerleme, kalan, haftalık hedef', () {
      final logs = [
        for (var day = 1; day <= 9; day++) _log(day, 80 - day.toDouble()),
        _log(9, 99, 'evening'),
        _log(10, 98, 'weigh_in'),
      ];
      final summary = weightSummary(_camp(), logs, _today)!;
      expect(summary.latest.kg, 71);
      expect(summary.target, 74);
      expect(summary.targetDate, DateTime(2026, 12, 25));
      // 71 − 74 (kayan nokta hatası görünmesin diye bir ondalığa yuvarlanır)
      expect(signedKg(summary.diff!), '-3 kg');
      // Son tartıdan 7 gün önceki sabah tartısı 78 idi.
      expect(summary.change, -7);
      expect(summary.progress, closeTo(0.9, 1e-9));
      expect(summary.remainingKg, 1);
    });

    test('kilo özeti: sabah tartısı yoksa null; hedef satırı kalmadıysa kamp hedefi', () {
      expect(weightSummary(_camp(), [_log(3, 70, 'evening')], _today), isNull);
      final summary = weightSummary(_camp(targets: const []), [
        _log(3, 75),
      ], _today)!;
      expect(summary.target, 70);
      expect(summary.targetDate, isNull);
      expect(summary.change, isNull);
    });

    test('ilerleme 0–1 arasında kalır; hedefte kalan kg sıfırdır', () {
      final below = weightSummary(_camp(), [_log(3, 69)], _today)!;
      expect(below.progress, 1);
      expect(below.remainingKg, 0);
      final above = weightSummary(_camp(), [_log(3, 82)], _today)!;
      expect(above.progress, 0);
    });

    test('işaretli kilo yazımı', () {
      expect(signedKg(1.2), '+1.2 kg');
      expect(signedKg(4.299999), '+4.3 kg');
      expect(signedKg(-0.44), '-0.4 kg');
      expect(signedKg(0), '0 kg');
    });

    test('maça kalan gün takvim gününe göre sayılır', () {
      expect(
        daysUntil(DateTime(2026, 12, 21, 23), DateTime(2026, 12, 21, 1)),
        0,
      );
      expect(daysUntil(DateTime(2027, 1, 24), DateTime(2026, 12, 21)), 34);
      expect(daysUntil(DateTime(2026, 12, 20), DateTime(2026, 12, 21)), -1);
    });

    test(
      'bugünkü antrenmanlar: iptaller ve başka günler dışarıda, saate göre',
      () {
        final list = todaysTrainings([
          _session('b', DateTime(2026, 12, 21, 18)),
          _session('a', DateTime(2026, 12, 21, 8)),
          _session('x', DateTime(2026, 12, 21, 12), status: 'cancelled'),
          _session('y', DateTime(2026, 12, 22, 8)),
        ], _today);
        expect([for (final s in list) s.id], ['a', 'b']);
      },
    );

    test('haftalık şerit: gün durumları ve sayaç (21.12.2026 pazartesi)', () {
      final strip = weekStrip([
        _session('1', DateTime(2026, 12, 21, 8), status: 'completed'),
        _session('2', DateTime(2026, 12, 22, 8), status: 'completed'),
        _session('3', DateTime(2026, 12, 22, 18)),
        _session('4', DateTime(2026, 12, 23, 8), status: 'missed'),
        _session('5', DateTime(2026, 12, 24, 8), status: 'cancelled'),
        _session('6', DateTime(2026, 12, 25, 8)),
      ], _today);
      expect(
        [for (final d in strip.days) d.state],
        [
          DayState.done,
          DayState.planned,
          DayState.missed,
          DayState.none,
          DayState.planned,
          DayState.none,
          DayState.none,
        ],
      );
      expect(strip.completed, 2);
      expect(strip.total, 5);
      expect(strip.days.first.isToday, isTrue);
      expect(strip.days[1].isToday, isFalse);
    });

    test('son 7 gün: uyku, yorgunluk ve ağrı günlere dağıtılır', () {
      final wellness = wellnessWeek(
        [
          DatedCheckin(
            DateTime(2026, 12, 21),
            const DailyCheckin(fatigue: 2, sleepH: 7.5),
          ),
          DatedCheckin(DateTime(2026, 12, 19), const DailyCheckin(fatigue: 4)),
        ],
        [
          for (final id in ['p1', 'p2'])
            PainReport(
              id: id,
              fighterId: 'u1',
              categoryName: 'Diz',
              painLevel: 5,
              isNew: true,
              createdAt: DateTime(2026, 12, 20, 14),
            ),
        ],
        _today,
      );
      expect(wellness.days.first.date, DateTime(2026, 12, 15));
      expect(wellness.days.last.date, DateTime(2026, 12, 21));
      expect(wellness.days.last.sleepH, 7.5);
      expect(wellness.days[4].fatigue, 4);
      expect(wellness.days[4].sleepH, isNull);
      expect(wellness.days[5].hasPain, isTrue);
      expect(wellness.painCount, 2);
      expect(wellness.isEmpty, isFalse);
      expect(wellnessWeek(const [], const [], _today).isEmpty, isTrue);
    });

    test('kişi etiketi baş harfleri', () {
      expect(UserBadge.initials('Emre Kaya'), 'EK');
      expect(UserBadge.initials('Ayşe Nur Yılmaz'), 'AY');
      expect(UserBadge.initials('Emre'), 'E');
      expect(UserBadge.initials('  '), '');
    });
  });

  group('S06 dövüşçü', () {
    Future<TestApp> open(
      WidgetTester tester, {
      FightCamp? camp,
      List<WeightLog> logs = const [],
      List<TrainingSession> sessions = const [],
    }) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.fighter)],
      );
      app.camps.camps = [?camp];
      app.weights.logs = logs;
      app.trainings.sessions = sessions;
      await app.pump(tester);
      return app;
    }

    testWidgets('üst başlık: takım adı, kişinin adı ve rolü', (tester) async {
      await open(tester);
      expect(find.text('Takım t1'), findsOneWidget);
      expect(find.text('Emre Kaya'), findsOneWidget);
      expect(find.text('EK'), findsOneWidget);
      expect(find.text('Dövüşçü'), findsOneWidget);
    });

    testWidgets('kampı olan: maça kalan gün, kilo ilerlemesi, hafta şeridi', (
      tester,
    ) async {
      final now = DateTime.now();
      final fightDay = DateTime(now.year, now.month, now.day + 34);
      await open(
        tester,
        camp: _camp(
          fightDate: fightDay,
          endDate: DateTime(now.year, now.month, now.day + 30),
          targets: [
            WeightTarget(DateTime(now.year, now.month, now.day + 3), 74),
          ],
        ),
        logs: [
          for (var i = 3; i >= 0; i--)
            WeightLog(
              id: 'm$i',
              date: DateTime(now.year, now.month, now.day - i),
              period: 'morning',
              kg: 75.0 + i * 0.5,
            ),
        ],
        sessions: [_session('s1', _todayAt(18), title: 'Kondisyon')],
      );

      expect(find.text('MAÇA 34 GÜN'), findsOneWidget);
      expect(find.text('vs. K. Aydın · Kafes 12'), findsOneWidget);
      expect(find.text('75 kg'), findsOneWidget);
      expect(find.text('Bugünün tartısı'), findsOneWidget);
      expect(find.text('Son 7 günde -1.5 kg'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Başlangıç 80'), findsOneWidget);
      expect(find.text('Tartı hedefi 70'), findsOneWidget);
      expect(find.text('5 kg · 30 gün'), findsOneWidget);
      // Günlük değil haftalık hedef.
      expect(find.text('Haftalık hedef'), findsOneWidget);
      expect(find.text('74 kg (+1)'), findsOneWidget);
      expect(find.text('Günün hedefi'), findsNothing);
      expect(find.text('Bu hafta · antrenman'), findsOneWidget);
      expect(find.text('0/1 tamamlandı'), findsOneWidget);
      expect(find.text('18:00'), findsOneWidget);
      expect(find.text('Kondisyon'), findsOneWidget);
      expect(find.text('Planlı'), findsOneWidget);
      // Kampı varken "Son 7 gün" kartı yok.
      expect(find.text('Şu an kampın yok'), findsNothing);
      expect(find.textContaining('Son 7 gün ·'), findsNothing);
      // Alttaki iki ana işlem yan yana.
      expect(find.text('Günlük giriş'), findsOneWidget);
      expect(find.text('Ağrı bildir'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sağlığım'), 200);
      expect(find.text('Sağlığım'), findsOneWidget);
    });

    testWidgets('kampı olmayan: kilo yok, "Son 7 gün" kartı ve hafta şeridi', (
      tester,
    ) async {
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.fighter)],
      );
      useTallScreen(tester);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      app.checkins.range = [
        DatedCheckin(today, const DailyCheckin(fatigue: 4, sleepH: 7)),
      ];
      app.health.reports = [
        PainReport(
          id: 'p1',
          fighterId: 'u1',
          categoryName: 'Diz',
          painLevel: 5,
          isNew: true,
          createdAt: DateTime(now.year, now.month, now.day, 8),
        ),
      ];
      app.trainings.sessions = [
        _session('s1', _todayAt(9), status: 'completed'),
        _session('s2', _todayAt(18)),
      ];
      await app.pump(tester);

      expect(find.text('Şu an kampın yok'), findsOneWidget);
      expect(find.text('Son 7 gün · uyku, yorgunluk, ağrı'), findsOneWidget);
      expect(find.text('Son 7 günde 1 ağrı bildirimi.'), findsOneWidget);
      expect(find.byIcon(Icons.healing), findsOneWidget);
      expect(find.text('Son sabah kilosu'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('1/2 tamamlandı'), findsOneWidget);
    });

    testWidgets('kampsız ve kayıtsız: kartlar kendi boş metnini gösterir', (
      tester,
    ) async {
      await open(tester);
      expect(
        find.text('Son 7 günde kayıt yok. Günlük girişle başlayabilirsin.'),
        findsOneWidget,
      );
      expect(find.text('Bu hafta planlı antrenman yok.'), findsOneWidget);
      expect(find.text('Bugün antrenman yok.'), findsOneWidget);
    });

    testWidgets('kamp var ama sabah tartısı yok', (tester) async {
      await open(tester, camp: _camp());
      expect(find.text('Henüz sabah tartısı yok.'), findsOneWidget);
    });

    testWidgets('kilo yüklenemezse yalnız kilo kartı hata gösterir', (
      tester,
    ) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.fighter)],
      );
      app.camps.camps = [_camp()];
      app.trainings.sessions = [_session('s1', _todayAt(9))];
      app.weights.fetchFailure = const AppFailure('Bağlantı yok.');
      await app.pump(tester);

      expect(find.text('Bağlantı yok.'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
      // Diğer kartlar çalışıyor.
      expect(find.text('vs. K. Aydın · Kafes 12'), findsOneWidget);
      expect(find.text('Sabah koşusu'), findsOneWidget);

      app.weights
        ..fetchFailure = null
        ..logs = [_morningToday(72)];
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Tekrar dene'), findsNothing);
      expect(find.text('72 kg'), findsOneWidget);
    });

    testWidgets('aşağı çekince kartlar yenilenir', (tester) async {
      final app = await open(tester, camp: _camp());
      final before = app.weights.logFetches;

      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pumpAndSettle();

      expect(app.weights.logFetches, greaterThan(before));
    });

    testWidgets('aktif bayrak en üstte uyarı olarak görünür', (tester) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.fighter)],
      );
      app.health.restrictions = [
        Restriction(
          level: noSparring,
          startsOn: DateTime(2020),
          publicNote: 'Diz',
        ),
      ];
      await app.pump(tester);

      expect(find.text('Sparring yapman yasak'), findsOneWidget);
      expect(find.text('Diz'), findsOneWidget);
    });

    for (final withCamp in [true, false]) {
      testWidgets(
        '360 dp genişlikte taşma olmaz (${withCamp ? 'kamplı' : 'kampsız'})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final app = TestApp(
            userId: 'u1',
            memberships: [membership(TeamRole.fighter)],
          );
          if (withCamp) {
            app.camps.camps = [
              _camp(opponent: 'Çok uzun isimli bir rakip adı soyadı'),
            ];
            app.weights.logs = [_morningToday(72.35)];
          }
          app.trainings.sessions = [
            _session(
              's1',
              _todayAt(7),
              title: 'Çok uzun bir antrenman başlığı ' * 3,
            ),
          ];
          await app.pump(tester);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
