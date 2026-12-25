import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/analysis.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/dashboard.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/screens/home/widgets/body_map.dart';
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
  String fighterId = 'u1',
  List<WeightTarget>? targets,
  DateTime? fightDate,
  DateTime? endDate,
  String? opponent = 'K. Aydın',
}) => FightCamp(
  id: 'c-$fighterId',
  fighterId: fighterId,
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
  String fighterId = 'u1',
}) => TrainingSession(
  id: id,
  version: 1,
  fighterId: fighterId,
  type: 'conditioning',
  title: title,
  scheduledAt: at,
  durationMin: 45,
  status: status,
);

Fighter _fighter(String id, String name) => Fighter(
  fullName: name,
  profile: FighterProfile(userId: id),
);

PainReport _pain(
  String fighterId, {
  bool isNew = true,
  int level = 6,
  String category = 'Diz',
}) => PainReport(
  id: 'p-$fighterId-$category',
  fighterId: fighterId,
  categoryName: category,
  painLevel: level,
  isNew: isNew,
  createdAt: DateTime.now(),
);

/// Hedefin %2'sinden fazla üstünde sabah tartısı (BR-07 uyarısı).
Map<String, List<WeightLog>> _overTarget(String fighterId) => {
  fighterId: [_morningToday(79)],
};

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
    test('kilo özeti: son sabah tartısı, ilerleme ve kalan kg', () {
      final logs = [
        for (var day = 1; day <= 9; day++) _log(day, 80 - day.toDouble()),
        _log(9, 99, 'evening'),
        _log(10, 98, 'weigh_in'),
      ];
      final summary = weightSummary(_camp(), logs)!;
      expect(summary.latest.kg, 71);
      expect(summary.progress, closeTo(0.9, 1e-9));
      expect(summary.remainingKg, 1);
    });

    test('kilo özeti: sabah tartısı yoksa null', () {
      expect(weightSummary(_camp(), [_log(3, 70, 'evening')]), isNull);
      expect(weightSummary(_camp(), const []), isNull);
    });

    test('ilerleme 0–1 arasında kalır; hedefte kalan kg sıfırdır', () {
      final below = weightSummary(_camp(), [_log(3, 69)])!;
      expect(below.progress, 1);
      expect(below.remainingKg, 0);
      final above = weightSummary(_camp(), [_log(3, 82)])!;
      expect(above.progress, 0);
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

    test('haftalık şerit: günü geçip işaretlenmeyen ayrı durumdur', () {
      final strip = weekStrip([
        _session('1', DateTime(2026, 12, 21, 8)),
        _session('2', DateTime(2026, 12, 22, 8), status: 'completed'),
        _session('3', DateTime(2026, 12, 22, 18)),
        _session('4', DateTime(2026, 12, 25, 8)),
      ], DateTime(2026, 12, 23));
      expect(strip.days[0].state, DayState.unmarked);
      expect(strip.days[1].state, DayState.unmarked);
      expect(strip.days[4].state, DayState.planned);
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

  group('Baş Antrenör hesapları', () {
    final fighters = [
      _fighter('u1', 'Ayşe Kara'),
      _fighter('u2', 'Berk Demir'),
      _fighter('u3', 'Can Ak'),
      _fighter('u4', 'Deniz Er'),
      _fighter('u5', 'Efe Tan'),
    ];

    Restriction flag(String id, String level, {DateTime? end}) => Restriction(
      fighterId: id,
      level: level,
      startsOn: DateTime(2026, 12, 1),
      endsOn: end,
    );

    test('dikkat gerekenler: yasak, hafif temas, yeni ağrı; sorunsuz yok', () {
      final list = attentionItems(
        fighters: fighters,
        restrictions: [
          flag('u2', lightContact),
          flag('u4', noSparring, end: DateTime(2026, 12, 24)),
          // Dün bitti: sayılmaz.
          flag('u5', noSparring, end: DateTime(2026, 12, 20)),
        ],
        pains: [
          _pain('u1'),
          _pain('u1', level: 8, category: 'Omuz'),
          _pain('u4'),
          // İncelenmiş ağrı sayılmaz.
          _pain('u3', isNew: false),
        ],
        today: _today,
      );
      expect([for (final a in list) a.fighter.userId], ['u4', 'u2', 'u1']);
      expect(
        [for (final a in list) a.detail(_today)],
        // Birden çok ağrıda en şiddetlisi yazılır.
        ['3 gün kaldı · yeni ağrı', 'Bitiş günü yok', 'Omuz 8/10'],
      );
    });

    test('yaklaşan maçlar: en yakın üstte, aynı günde ada göre', () {
      final list = upcomingFights(
        fighters: fighters,
        camps: [
          _camp(fighterId: 'u3', fightDate: DateTime(2026, 12, 25)),
          _camp(fighterId: 'u4', fightDate: DateTime(2027, 1, 21)),
          _camp(fighterId: 'u1', fightDate: DateTime(2027, 1, 21)),
        ],
        mornings: {
          // Hedef eğrisinin çok üstünde.
          'u3': [_log(20, 79)],
          'u1': [_log(20, 74)],
          // Kampı olmayanın tartısı listeyi etkilemez.
          'u2': [_log(20, 90)],
        },
      );
      expect([for (final f in list) f.fighter.userId], ['u3', 'u1', 'u4']);
      expect(list[0].alert!.label, 'Hedefin üstünde');
      expect(list[0].weight!.latest.kg, 79);
      expect(list[1].alert, isNull);
      expect(list[1].weight!.progress, closeTo(0.6, 1e-9));
      expect(list[2].weight, isNull);
    });

    test('kalan gün yazısı; 14 gün ve altı acil', () {
      UpcomingFight fight(DateTime date) => UpcomingFight(
        fighter: fighters.first,
        camp: _camp(fightDate: date),
      );
      expect(fight(DateTime(2027, 1, 5)).daysLabel(_today), '15 gün');
      expect(fight(DateTime(2027, 1, 5)).isUrgent(_today), isFalse);
      expect(fight(DateTime(2027, 1, 4)).isUrgent(_today), isTrue);
      expect(fight(DateTime(2026, 12, 21)).daysLabel(_today), 'Bugün');
      expect(fight(DateTime(2026, 12, 20)).daysLabel(_today), 'Tarihi geçti');
    });

    test('bugünkü takım antrenmanları dövüşçü adıyla, iptaller dışarıda', () {
      final list = teamTodaysTrainings(
        [
          _session('b', DateTime(2026, 12, 21, 18), fighterId: 'u2'),
          _session('a', DateTime(2026, 12, 21, 8)),
          _session('x', DateTime(2026, 12, 21, 9), status: 'cancelled'),
          _session('z', DateTime(2026, 12, 21, 10), fighterId: 'bilinmeyen'),
        ],
        {'u1': 'Ayşe Kara', 'u2': 'Berk Demir'},
        _today,
      );
      expect(
        [for (final t in list) t.fighterName],
        ['Ayşe Kara', 'Dövüşçü', 'Berk Demir'],
      );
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
      final semantics = tester.ensureSemantics();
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
      expect(find.text('5 kg kaldı'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Hedefe ilerleme yüzde 50')),
        findsOneWidget,
      );
      expect(find.text('80 kg'), findsOneWidget);
      expect(find.text('70 kg'), findsOneWidget);
      // Ayrıntılar ana sayfada değil, Kilo sekmesinde.
      expect(find.text('Haftalık hedef'), findsNothing);
      expect(find.text('Tartıya kalan'), findsNothing);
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
      semantics.dispose();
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

  group('S06 Baş Antrenör', () {
    Future<TestApp> open(
      WidgetTester tester, {
      void Function(TestApp app)? arrange,
      Size? size,
    }) async {
      if (size == null) {
        useTallScreen(tester);
      } else {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      final app = TestApp(
        userId: 'h1',
        memberships: [membership(TeamRole.headCoach)],
      );
      app.fighters.fighters = [
        _fighter('u1', 'Ayşe Kara'),
        _fighter('u2', 'Berk Demir'),
        _fighter('u3', 'Can Ak'),
      ];
      arrange?.call(app);
      await app.pump(tester);
      return app;
    }

    testWidgets('halka, dikkat gerekenler, maçlar ve program görünür', (
      tester,
    ) async {
      final now = DateTime.now();
      await open(
        tester,
        arrange: (app) {
          app.health.restrictions = [
            Restriction(
              fighterId: 'u3',
              level: noSparring,
              startsOn: DateTime(2020),
            ),
          ];
          app.health.reports = [_pain('u2')];
          app.camps.camps = [
            _camp(
              fighterId: 'u1',
              fightDate: DateTime(now.year, now.month, now.day + 12),
            ),
          ];
          app.weights.mornings = _overTarget('u1');
          app.trainings.sessions = [
            _session('s1', _todayAt(18), fighterId: 'u2', title: 'Pad'),
          ];
        },
      );

      expect(find.text('Baş Antrenör'), findsOneWidget);
      expect(find.text('Bugün kim sparringe hazır'), findsOneWidget);
      expect(find.text('Sparring yasak'), findsOneWidget);
      expect(find.text('Bitiş günü yok'), findsOneWidget);
      expect(find.text('Yeni ağrı'), findsOneWidget);
      expect(find.text('Diz 6/10'), findsOneWidget);
      // Bayraklı dövüşçü yeni ağrılının üstünde.
      expect(
        tester.getTopLeft(find.text('Can Ak')).dy,
        lessThan(tester.getTopLeft(find.text('Berk Demir')).dy),
      );

      // Sorunu olmayan dövüşçü yalnız maç satırında yazar.
      expect(find.text('Yaklaşan maçlar'), findsOneWidget);
      expect(find.text('Ayşe Kara'), findsOneWidget);
      expect(find.text('vs K. Aydın · Kafes 12'), findsOneWidget);
      expect(find.text('12 gün'), findsOneWidget);
      expect(find.text('79 kg'), findsOneWidget);
      expect(find.text('hedef 70 kg'), findsOneWidget);
      expect(find.text('Hedefin üstünde'), findsOneWidget);

      expect(find.text('Bugünün programı'), findsOneWidget);
      expect(find.text('Kondisyon · Berk Demir'), findsOneWidget);
      expect(find.text('Kamp aç'), findsOneWidget);
      expect(find.text('Davet kodu'), findsOneWidget);
    });

    testWidgets('sorun yoksa satır çıkmaz; tartı yoksa bu yazar', (
      tester,
    ) async {
      await open(
        tester,
        arrange: (app) => app.camps.camps = [_camp(fighterId: 'u1')],
      );
      expect(find.text('Berk Demir'), findsNothing);
      expect(find.text('Son 8 günde sabah tartısı yok.'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('en çok 5 satır ve "Tümü (N)" bağlantıları', (tester) async {
      await open(
        tester,
        arrange: (app) {
          app.fighters.fighters = [
            for (var i = 1; i <= 7; i++) _fighter('u$i', 'Dövüşçü $i'),
          ];
          app.health.reports = [for (var i = 1; i <= 7; i++) _pain('u$i')];
          app.camps.camps = [
            for (var i = 1; i <= 6; i++) _camp(fighterId: 'u$i'),
          ];
        },
      );
      expect(find.text('Yeni ağrı'), findsNWidgets(5));
      expect(find.text('Tümü (7) ›'), findsOneWidget);
      expect(find.text('vs K. Aydın · Kafes 12'), findsNWidgets(5));
      expect(find.text('Tümü (6) ›'), findsOneWidget);
    });

    testWidgets('dövüşçü, kamp ve antrenman yoksa boş metinler', (
      tester,
    ) async {
      await open(tester, arrange: (app) => app.fighters.fighters = []);
      expect(
        find.text('Takımda dövüşçü yok. Davet koduyla dövüşçü ekle.'),
        findsOneWidget,
      );
      expect(find.text('Aktif kamp yok.'), findsOneWidget);
      expect(find.text('Bugün antrenman yok.'), findsOneWidget);
    });

    testWidgets('ağrılar okunamazsa halka kalır, "sorun yok" sanılmaz', (
      tester,
    ) async {
      final app = await open(
        tester,
        arrange: (app) =>
            app.health.painFailure = const AppFailure('Bağlantı yok.'),
      );
      expect(find.text('Hazır · 3'), findsOneWidget);
      expect(find.text('Bağlantı yok.'), findsOneWidget);

      app.health
        ..painFailure = null
        ..reports = [_pain('u2')];
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Diz 6/10'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
    });

    testWidgets('dövüşçüler yüklenemezse program yine çalışır', (tester) async {
      final app = await open(
        tester,
        arrange: (app) {
          app.fighters.failure = const AppFailure('Bağlantı yok.');
          app.trainings.sessions = [_session('s1', _todayAt(18))];
        },
      );
      expect(find.text('Bağlantı yok.'), findsNWidgets(2));
      expect(find.text('Kondisyon · Dövüşçü'), findsOneWidget);

      app.fighters
        ..failure = null
        ..fighters = [_fighter('u1', 'Ayşe Kara')];
      await tester.tap(find.text('Tekrar dene').first);
      await tester.pumpAndSettle();
      expect(find.text('Hazır · 1'), findsOneWidget);
      expect(find.text('Kondisyon · Ayşe Kara'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
    });

    testWidgets('maça dokununca dövüşçünün ekranı açılır', (tester) async {
      await open(
        tester,
        arrange: (app) => app.camps.camps = [_camp(fighterId: 'u1')],
      );
      await tester.tap(find.text('Ayşe Kara'));
      await tester.pumpAndSettle();
      expect(find.text('Yaklaşan maçlar'), findsNothing);
      expect(find.text('Ayşe Kara'), findsWidgets);
    });

    testWidgets('360 dp genişlikte taşma olmaz', (tester) async {
      await open(
        tester,
        size: const Size(360, 740),
        arrange: (app) {
          app.fighters.fighters = [
            _fighter('u1', 'Çok uzun isimli bir dövüşçü adı soyadı'),
          ];
          app.health.restrictions = [
            Restriction(
              fighterId: 'u1',
              level: noSparring,
              startsOn: DateTime(2020),
            ),
          ];
          app.health.reports = [_pain('u1')];
          app.camps.camps = [
            _camp(
              fighterId: 'u1',
              fightDate: DateTime(2020),
              opponent: 'Çok uzun isimli bir rakip adı soyadı',
            ),
          ];
          app.weights.mornings = _overTarget('u1');
        },
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Fizyo ve Branş listeleri', () {
    final names = {'u1': 'Ayşe Kara', 'u2': 'Berk Demir', 'u3': 'Can Ak'};

    test(
      'activeFlags: yalnız geçerli bayraklar, yasak önce, sonra ada göre',
      () {
        final list = activeFlags(
          [
            Restriction(
              fighterId: 'u1',
              level: lightContact,
              startsOn: DateTime(2020),
            ),
            Restriction(
              fighterId: 'u2',
              level: noSparring,
              startsOn: DateTime(2020),
              endsOn: DateTime(2026, 12, 20), // dün bitti
            ),
            Restriction(
              fighterId: 'u3',
              level: noSparring,
              startsOn: DateTime(2020),
            ),
            Restriction(
              fighterId: 'u9',
              level: lightContact,
              startsOn: DateTime(2027), // başlamadı
            ),
          ],
          names,
          _today,
        );
        expect(list.map((f) => f.fighterName), ['Can Ak', 'Ayşe Kara']);
      },
    );

    test('activeFlags: adı bilinmeyen dövüşçü "Dövüşçü" yazılır', () {
      final list = activeFlags(
        [
          Restriction(
            fighterId: 'u9',
            level: noSparring,
            startsOn: DateTime(2020),
          ),
        ],
        names,
        _today,
      );
      expect(list.single.fighterName, unknownFighterName);
    });

    test('activeFlags: iki bayrağı olan dövüşçü bir kez, en ağırıyla', () {
      final list = activeFlags(
        [
          for (final level in [lightContact, noSparring])
            Restriction(
              fighterId: 'u1',
              level: level,
              startsOn: DateTime(2020),
            ),
        ],
        names,
        _today,
      );
      expect(list.single.restriction.level, noSparring);
    });

    test('flagRemaining: kalan gün, son gün ve bitişsiz', () {
      Restriction flag(DateTime? end) =>
          Restriction(level: noSparring, startsOn: DateTime(2020), endsOn: end);
      expect(
        flagRemaining(flag(DateTime(2026, 12, 24)), _today),
        '3 gün kaldı',
      );
      expect(flagRemaining(flag(_today), _today), 'Bugün bitiyor');
      expect(flagRemaining(flag(null), _today), 'Bitiş günü yok');
    });

    test('teamReadiness: herkes en ağır bayrağına göre bir kez', () {
      Restriction flag(String id, String level, [DateTime? end]) => Restriction(
        fighterId: id,
        level: level,
        startsOn: DateTime(2020),
        endsOn: end,
      );
      final r = teamReadiness(
        [for (var i = 1; i <= 4; i++) _fighter('u$i', 'Dövüşçü $i')],
        [
          flag('u1', lightContact),
          flag('u1', noSparring),
          flag('u2', lightContact),
          flag('u3', noSparring, DateTime(2026, 12, 20)), // dün bitti
        ],
        _today,
      );
      expect((r.ready, r.light, r.banned, r.total), (2, 1, 1, 4));
    });

    test('bodyRegions: yeni ağrı ve iyileşmemiş sakatlık, bölgeye göre', () {
      Injury injury(String id, String area, String status) => Injury(
        id: 'i-$id-$area',
        fighterId: id,
        categoryName: area,
        severity: 3,
        status: status,
        occurredOn: DateTime(2026, 12, 10),
      );
      final regions = bodyRegions(
        [_pain('u1'), _pain('u2', isNew: false)],
        [
          injury('u2', 'Omuz', injuryRecovering),
          injury('u3', 'Omuz', injuryActive),
          injury('u3', 'Diz', injuryActive),
          injury('u3', 'Boyun', injuryHealed),
        ],
        names,
      );
      // Yeni ağrı olan bölge önce; incelenen ağrı ve iyileşen sakatlık yok.
      expect(regions.map((r) => r.name), ['Diz', 'Omuz']);
      expect(regions.map((r) => r.hasNewPain), [true, false]);
      expect(
        regions
            .expand((r) => r.marks)
            .map((m) => '${m.fighterName}, ${m.detail}'),
        [
          'Ayşe Kara, yeni ağrı 6/10',
          'Can Ak, aktif sakatlık',
          'Berk Demir, iyileşiyor',
          'Can Ak, aktif sakatlık',
        ],
      );
    });

    test('vücut haritası "Diğer" dışında her sakatlık bölgesini tanır', () {
      final seed = File('supabase/seed.sql').readAsStringSync();
      final block = RegExp(r'injury_categories \(name\) values([^;]+);')
          .firstMatch(seed)!
          .group(1)!;
      final all = {
        for (final m in RegExp(r"\('([^']+)'\)").allMatches(block)) m.group(1)!,
      };
      expect(mappedBodyRegions.toSet(), all.difference({'Diğer'}));
    });

    test('weightAlerts: kampı ve uyarısı olan dövüşçü, etiketle', () {
      final list = weightAlerts(
        fighters: [
          _fighter('u1', 'Ayşe Kara'),
          _fighter('u2', 'Berk Demir'),
          _fighter('u3', 'Can Ak'),
        ],
        camps: [
          _camp(fighterId: 'u1'),
          _camp(fighterId: 'u2'),
        ],
        mornings: {
          ..._overTarget('u1'),
          // Hedefte: uyarı yok.
          'u2': [_morningToday(75)],
          // Kampı yok: uyarı hesaplanmaz.
          ..._overTarget('u3'),
        },
      );
      expect(list.map((a) => a.fighter.fullName), ['Ayşe Kara']);
      expect(list.single.label, 'Hedefin üstünde');
      expect(list.single.recentKg, [79]);
    });

    test('weightAlerts: hızlı düşüşte son 7 gün ve düşen kg', () {
      WeightLog daysAgo(int days, double kg) {
        final t = _morningToday(kg).date;
        return WeightLog(
          id: '$days',
          date: DateTime(t.year, t.month, t.day - days),
          period: 'morning',
          kg: kg,
        );
      }

      final alert = weightAlerts(
        fighters: [_fighter('u1', 'Ayşe Kara')],
        camps: [_camp()],
        // Sıra karışık; 8 gün önceki tartı pencerenin dışında.
        mornings: {
          'u1': [daysAgo(0, 74), daysAgo(8, 90), daysAgo(5, 75.8)],
        },
      ).single;
      expect(alert.recentKg, [75.8, 74]);
      expect(alert.label, '7 günde 1.8 kg düşüş');
    });
  });

  group('Branş sparring ve plan hesapları', () {
    SparringRound round(int landed, int absorbed) => SparringRound(
      id: 'r$landed',
      version: 1,
      roundNo: landed,
      strikesLanded: landed,
      strikesAbsorbed: absorbed,
    );
    NamedSparring sparring(List<SparringRound> rounds) => NamedSparring(
      'Ayşe Kara',
      SparringSession(
        id: 's',
        version: 1,
        fighterId: 'u1',
        date: _today,
        partnerName: 'Partner',
        intensity: 'medium',
        rounds: rounds,
      ),
    );

    test('NamedSparring: toplamlar ve fark tüm rauntlardan', () {
      final item = sparring([round(10, 4), round(5, 8)]);
      expect((item.landed, item.absorbed, item.diff), (15, 12, 3));
      expect(item.hasRounds, isTrue);
      expect(sparring(const []).hasRounds, isFalse);
    });

    test('maxStrikes: en büyük sayı, en az 1', () {
      expect(
        maxStrikes([
          sparring([round(10, 4)]),
          sparring([round(3, 30)]),
        ]),
        30,
      );
      expect(maxStrikes([sparring(const [])]), 1);
    });

    test('NamedDraft: 14 gün ve altı acil', () {
      NamedDraft draft(int days) => NamedDraft(
        'Ayşe Kara',
        DraftAnalysis(
          fightId: 'f',
          fighterId: 'u1',
          eventName: 'Kafes',
          fightDate: DateTime(2026, 12, 21 + days),
        ),
      );
      expect(draft(14).isUrgent(_today), isTrue);
      expect(draft(15).isUrgent(_today), isFalse);
    });

    test(
      'DraftAnalysis.fromJson: yazılmış raunt sayısı ve planlanan raunt',
      () {
        Map<String, dynamic> row(List<Map<String, dynamic>> rounds) => {
          'fight_id': 'f1',
          'round_analyses': rounds,
          'fights': {
            'fighter_id': 'u1',
            'event_name': 'Kafes 12',
            'fight_date': '2027-01-21',
            'scheduled_rounds': 5,
            'opponents': {'full_name': 'K. Aydın'},
          },
        };
        final two = DraftAnalysis.fromJson(
          row([
            {'count': 2},
          ]),
        );
        expect((two.writtenRounds, two.scheduledRounds), (2, 5));
        expect(two.opponentName, 'K. Aydın');
        expect(DraftAnalysis.fromJson(row([])).writtenRounds, 0);
      },
    );
  });

  group('S06 Fizyo', () {
    Future<TestApp> open(
      WidgetTester tester, {
      void Function(TestApp app)? arrange,
      Size? size,
    }) async {
      if (size == null) {
        useTallScreen(tester);
      } else {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      final app = TestApp(
        userId: 'p1',
        memberships: [membership(TeamRole.physio)],
      );
      app.fighters.fighters = [
        _fighter('u1', 'Ayşe Kara'),
        _fighter('u2', 'Berk Demir'),
        _fighter('u3', 'Can Ak'),
      ];
      arrange?.call(app);
      await app.pump(tester);
      return app;
    }

    Restriction flag(String id, String level, {DateTime? end}) => Restriction(
      fighterId: id,
      level: level,
      startsOn: DateTime(2020),
      endsOn: end,
      publicNote: 'Diz',
    );

    testWidgets('halka, harita, bayraklar ve kilo uyarısı görünür', (
      tester,
    ) async {
      final now = DateTime.now();
      final semantics = tester.ensureSemantics();
      await open(
        tester,
        arrange: (app) {
          app.health.reports = [_pain('u2')];
          app.health.injuries = [
            Injury(
              id: 'i1',
              fighterId: 'u2',
              categoryName: 'Omuz',
              severity: 3,
              status: injuryRecovering,
              occurredOn: DateTime(2026, 12, 10),
            ),
          ];
          // Aynı dövüşçünün iki bayrağı tek satırdır.
          app.health.restrictions = [
            flag('u3', lightContact),
            flag(
              'u3',
              noSparring,
              end: DateTime(now.year, now.month, now.day + 3),
            ),
          ];
          app.camps.camps = [_camp(fighterId: 'u1')];
          app.weights.mornings = _overTarget('u1');
        },
      );

      expect(find.text('Fizyoterapist'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('3 dövüşçünün 2 tanesi sparringe hazır')),
        findsOneWidget,
      );
      expect(find.text('Hazır · 2'), findsOneWidget);
      expect(find.text('Sparring yasak · 1'), findsOneWidget);
      expect(find.textContaining('Hafif temas'), findsNothing);
      expect(find.text('Diz · 1'), findsOneWidget);
      expect(find.text('Berk Demir, yeni ağrı 6/10'), findsOneWidget);
      expect(find.text('Omuz · 1'), findsOneWidget);
      expect(find.text('Berk Demir, iyileşiyor'), findsOneWidget);
      expect(find.text('Can Ak'), findsOneWidget);
      expect(find.text('3 gün kaldı'), findsOneWidget);
      expect(find.text('Kilo uyarıları'), findsOneWidget);
      expect(find.text('Hedefin üstünde'), findsOneWidget);
      expect(find.textContaining('orgunluk'), findsNothing);
      expect(find.text('Bayrak ekle'), findsOneWidget);
      expect(find.text('Sakatlık ekle'), findsOneWidget);
      // Fizyo kamp açamaz; Baş Antrenör düğmeleri yoktur.
      expect(find.text('Kamp aç'), findsNothing);
      semantics.dispose();
    });

    testWidgets('sorun yoksa "Temiz"; bayrak ve kilo kartları gizli', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('Aktif bayrak yok.'), findsOneWidget);
      expect(find.text('Temiz'), findsOneWidget);
      expect(find.text('Aktif bayraklar'), findsNothing);
      expect(find.text('Kilo uyarıları'), findsNothing);
    });

    testWidgets('dövüşçüsüz takım boş metin gösterir', (tester) async {
      await open(tester, arrange: (app) => app.fighters.fighters = []);
      expect(find.text('Takımda dövüşçü yok.'), findsOneWidget);
    });

    testWidgets('en çok 5 bayrak, 4 bölge ve bölgede 3 kişi', (tester) async {
      await open(
        tester,
        arrange: (app) {
          app.fighters.fighters = [
            for (var i = 1; i <= 7; i++) _fighter('u$i', 'Dövüşçü $i'),
          ];
          app.health.reports = [for (var i = 1; i <= 7; i++) _pain('u$i')];
          app.health.injuries = [
            for (final area in ['Omuz', 'Boyun', 'Dirsek', 'Diğer'])
              Injury(
                id: area,
                fighterId: 'u1',
                categoryName: area,
                severity: 3,
                status: injuryActive,
                occurredOn: DateTime(2026, 12, 10),
              ),
          ];
          app.health.restrictions = [
            for (var i = 1; i <= 7; i++) flag('u$i', noSparring),
          ];
        },
      );
      expect(find.text('Bitiş günü yok'), findsNWidgets(5));
      expect(find.text('Tümü (7) ›'), findsOneWidget);
      expect(find.textContaining('yeni ağrı'), findsNWidgets(3));
      expect(find.text('+4 kayıt'), findsOneWidget);
      expect(find.text('+1 bölge daha'), findsOneWidget);
    });

    testWidgets('dokununca ve düğmelerle ilgili ekran açılır', (tester) async {
      await open(
        tester,
        arrange: (app) => app.health.restrictions = [flag('u3', noSparring)],
      );
      await tester.tap(find.text('Can Ak'));
      await tester.pumpAndSettle();
      expect(find.text('Kısıtlama bayrakları'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Temiz'));
      await tester.pumpAndSettle();
      expect(find.text('Aktif sakatlık yok'), findsOneWidget);
      await tester.tap(find.text('Ana Sayfa'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sakatlık ekle').last);
      await tester.pumpAndSettle();
      expect(find.text('Yeni sakatlık'), findsOneWidget);
    });

    testWidgets('dövüşçüler yüklenemezse kartlar hata verir, sonra düzelir', (
      tester,
    ) async {
      final app = await open(
        tester,
        arrange: (app) =>
            app.fighters.failure = const AppFailure('Bağlantı yok.'),
      );
      expect(find.text('Tekrar dene'), findsWidgets);

      app.fighters
        ..failure = null
        ..fighters = [_fighter('u1', 'Ayşe Kara')];
      await tester.tap(find.text('Tekrar dene').first);
      await tester.pumpAndSettle();
      expect(find.text('1/1'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
    });

    testWidgets('360 dp genişlikte taşma olmaz', (tester) async {
      await open(
        tester,
        size: const Size(360, 740),
        arrange: (app) {
          app.fighters.fighters = [
            _fighter('u1', 'Çok uzun isimli bir dövüşçü adı soyadı'),
            _fighter('u2', 'Berk Demir'),
          ];
          app.health.reports = [_pain('u1')];
          app.health.restrictions = [
            flag('u1', noSparring),
            flag('u2', lightContact),
          ];
          app.camps.camps = [_camp(fighterId: 'u1')];
          app.weights.mornings = _overTarget('u1');
        },
      );
      await tester.scrollUntilVisible(
        find.text('Kilo uyarıları'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('S06 Branş Antrenörü', () {
    Future<TestApp> open(
      WidgetTester tester, {
      void Function(TestApp app)? arrange,
      Size? size,
      String? discipline,
    }) async {
      if (size == null) {
        useTallScreen(tester);
      } else {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      final app = TestApp(
        userId: 'a1',
        memberships: [
          membership(TeamRole.assistantCoach, discipline: discipline),
        ],
      );
      app.fighters.fighters = [
        _fighter('u1', 'Ayşe Kara'),
        _fighter('u2', 'Berk Demir'),
      ];
      arrange?.call(app);
      await app.pump(tester);
      return app;
    }

    SparringSession sparring(String id, int day, {bool rounds = true}) =>
        SparringSession(
          id: id,
          version: 1,
          fighterId: 'u1',
          date: DateTime(2026, 12, day),
          partnerName: 'Partner $id',
          intensity: 'medium',
          rounds: [
            if (rounds)
              SparringRound(
                id: 'r$id',
                version: 1,
                roundNo: 1,
                strikesLanded: 30,
                strikesAbsorbed: 10,
              ),
          ],
        );

    testWidgets('halka, bayrak, program, sparring ve plan görünür', (
      tester,
    ) async {
      final now = DateTime.now();
      await open(
        tester,
        arrange: (app) {
          app.health.restrictions = [
            Restriction(
              fighterId: 'u2',
              level: lightContact,
              startsOn: DateTime(2020),
              endsOn: DateTime(now.year, now.month, now.day + 5),
            ),
          ];
          app.trainings.sessions = [
            _session('s1', _todayAt(9), fighterId: 'u1', status: 'completed'),
            _session('s2', _todayAt(18), fighterId: 'u2', title: 'Pad'),
          ];
          // Son 3 gösterilir (listeyi yeniden eskiye sıralı verir).
          app.sparrings.sessions = [
            for (var i = 4; i >= 1; i--) sparring('sp$i', i),
          ];
          app.analyses.drafts = [
            DraftAnalysis(
              fightId: 'f1',
              fighterId: 'u1',
              eventName: 'Kafes 12',
              fightDate: DateTime(now.year, now.month, now.day + 12),
              opponentName: 'K. Aydın',
              writtenRounds: 2,
            ),
          ];
        },
      );

      expect(find.text('Branş Antrenörü'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Hafif temas · 1'), findsOneWidget);
      expect(find.text('Berk Demir'), findsWidgets);
      expect(find.text('5 gün kaldı'), findsOneWidget);
      expect(find.text('Bugünün programı'), findsOneWidget);
      expect(find.text('Güreş · Ayşe Kara'), findsNothing);
      expect(find.text('Kondisyon · Ayşe Kara'), findsOneWidget);
      expect(find.text('Tamamlandı'), findsOneWidget);
      expect(find.text('Son sparringler'), findsOneWidget);
      expect(find.textContaining('vs Partner sp'), findsNWidgets(3));
      expect(find.textContaining('vs Partner sp1'), findsNothing);
      expect(find.text('+20'), findsNWidgets(3));
      expect(find.text('Yediği vuruş'), findsOneWidget);
      expect(find.text('Tümü ›'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bitmeyen maç planları'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bitmeyen maç planları'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('2/3 raunt yazıldı'), findsOneWidget);
      expect(find.text('Sparring ekle'), findsOneWidget);
      expect(find.text('Bayraklar'), findsOneWidget);
      // Branş kilo ve sakatlık görmez.
      expect(find.text('Kilo uyarıları'), findsNothing);
      expect(find.text('Ağrı ve sakatlık haritası'), findsNothing);
    });

    testWidgets('kayıt azsa: plan kartı gizli, rauntsuz sparring yazılı', (
      tester,
    ) async {
      await open(
        tester,
        arrange: (app) =>
            app.sparrings.sessions = [sparring('sp1', 1, rounds: false)],
      );
      expect(find.text('2/2'), findsOneWidget);
      expect(find.text('Aktif bayrak yok.'), findsOneWidget);
      expect(find.text('Bugün antrenman yok.'), findsOneWidget);
      expect(find.text('Raunt girilmemiş.'), findsOneWidget);
      expect(find.text('Bitmeyen maç planları'), findsNothing);
    });

    testWidgets('sparring yoksa boş metin', (tester) async {
      await open(tester);
      expect(find.text('Henüz sparring kaydı yok.'), findsOneWidget);
    });

    testWidgets('dokununca ve düğmelerle ilgili ekran açılır', (tester) async {
      await open(
        tester,
        arrange: (app) {
          app.sparrings.sessions = [sparring('sp1', 1)];
          app.trainings.sessions = [_session('s1', _todayAt(9))];
        },
      );
      await tester.tap(find.text('Bayraklar'));
      await tester.pumpAndSettle();
      expect(find.text('Kısıtlama bayrakları'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sparring ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni sparring'), findsOneWidget);
    });

    testWidgets('branşlı etiket dar ekranda taşmaz, kesilmez', (tester) async {
      await open(
        tester,
        discipline: 'conditioning',
        size: const Size(360, 2000),
      );
      expect(tester.takeException(), isNull);
      final label = find.text('Branş Antrenörü · Kondisyon');
      expect(tester.getRect(label).right, lessThanOrEqualTo(360));
      expect(
        tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
        isFalse,
      );
    });

    testWidgets('kondisyon antrenörü ana sayfadan antrenman planlar', (
      tester,
    ) async {
      await open(tester, discipline: 'conditioning');
      expect(find.text('Branş Antrenörü · Kondisyon'), findsOneWidget);
      expect(find.text('Sparring ekle'), findsNothing);
      expect(find.text('Bayraklar'), findsOneWidget);
      expect(find.text('Ağrı ve sakatlık haritası'), findsNothing);

      await tester.tap(find.text('Antrenman planla'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni antrenman'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Antrenman planla'), findsOneWidget);
    });

    testWidgets('360 dp genişlikte taşma olmaz', (tester) async {
      final now = DateTime.now();
      await open(
        tester,
        size: const Size(360, 740),
        arrange: (app) {
          app.fighters.fighters = [
            _fighter('u1', 'Çok uzun isimli bir dövüşçü adı soyadı'),
          ];
          app.health.restrictions = [
            Restriction(
              fighterId: 'u1',
              level: noSparring,
              startsOn: DateTime(2020),
            ),
          ];
          app.trainings.sessions = [_session('s1', _todayAt(9))];
          app.sparrings.sessions = [sparring('sp1', 1)];
          app.analyses.drafts = [
            DraftAnalysis(
              fightId: 'f1',
              fighterId: 'u1',
              eventName: 'Kafes 12',
              fightDate: DateTime(now.year, now.month, now.day + 3),
              opponentName: 'Çok uzun isimli bir rakip adı soyadı',
              scheduledRounds: 5,
            ),
          ];
        },
      );
      await tester.scrollUntilVisible(
        find.text('Bitmeyen maç planları'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
