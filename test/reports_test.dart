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
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/screens/weight/weight_chart.dart';

import 'helpers/fakes.dart';

FightCamp _camp(
  String id, {
  String fighterId = 'u1',
  String status = 'active',
  DateTime? start,
  String? result,
  String? teamId,
  String? teamName,
}) => FightCamp(
  id: id,
  teamId: teamId,
  teamName: teamName,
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

/// Takımsız kullanıcı: S05 açılır.
Future<TestApp> _openTeamless(
  WidgetTester tester, {
  void Function(TestApp app)? arrange,
}) async {
  useTallScreen(tester);
  final app = TestApp(userId: 'u1');
  arrange?.call(app);
  await app.pump(tester);
  return app;
}

void main() {
  group('Geçmiş kayıtlar (FR-35)', () {
    testWidgets('takımsız dövüşçü S05\'ten eski kampını okur ve geri döner', (
      tester,
    ) async {
      await _openTeamless(
        tester,
        arrange: (app) {
          _fill(app);
          app.camps.camps = [_camp('c1', teamId: 'eski', teamName: 'Takım A')];
        },
      );
      await tester.tap(find.text('Geçmiş kayıtlarım'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Geçmiş kayıtlarım'), findsOneWidget);
      expect(find.text('Takım: Takım A'), findsOneWidget);
      expect(find.text('Maç c1 · vs K. Aydın'), findsOneWidget);
      // Dövüşçü seçimi yok; bütün bölümler görünür.
      expect(find.text('Dövüşçü'), findsNothing);
      for (final title in ['Kilo', 'Antrenman', 'Sparring', 'Sağlık']) {
        expect(find.text(title), findsOneWidget, reason: title);
      }

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Davet kodun var mı?'), findsOneWidget);
    });

    testWidgets('geçmişi olmayan takımsız kullanıcıda boş durum', (
      tester,
    ) async {
      await _openTeamless(tester);
      await tester.tap(find.text('Geçmiş kayıtlarım'));
      await tester.pumpAndSettle();
      expect(find.text('Henüz kampın yok.'), findsOneWidget);
    });

    testWidgets('takımsız kullanıcı Ayarlar\'a girer; takımdan ayrıl yoktur', (
      tester,
    ) async {
      await _openTeamless(tester);
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();

      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Hesabı sil'), findsOneWidget);
      expect(find.textContaining('takımından ayrıl'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Davet kodun var mı?'), findsOneWidget);
    });

    testWidgets('yeni takımdaki dövüşçü eski takımın kampını da seçer', (
      tester,
    ) async {
      await _open(
        tester,
        TeamRole.fighter,
        arrange: (app) {
          _fill(app);
          app.camps.camps = [
            // Ayrılınan takımda aktif kalmış ve daha yeni kamp öne geçmez.
            _camp(
              'c9',
              teamId: 'eski',
              teamName: 'Takım A',
              start: DateTime(2027, 2, 1),
            ),
            _camp('c1', teamId: 't1', teamName: 'Takım B'),
          ];
        },
      );
      expect(find.text('Maç c1 · vs K. Aydın'), findsOneWidget);
      expect(find.textContaining('Takım:'), findsNothing);

      await tester.tap(find.text('Maç c1 · Aktif'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Maç c9 · Aktif · Takım A').last);
      await tester.pumpAndSettle();
      expect(find.text('Takım: Takım A'), findsOneWidget);
    });
  });

  test('kendi kamp sorgusunda takım adı maçın içinden okunur', () {
    final camp = FightCamp.fromJson({
      'id': 'c1',
      'team_id': 'eski',
      'fighter_id': 'u1',
      'status': 'active',
      'start_date': '2026-12-01',
      'end_date': '2027-01-10',
      'fight_id': 'f1',
      'version': 1,
      'start_weight_kg': 80,
      'target_weight_kg': 70,
      'fights': {
        'event_name': 'UFC',
        'fight_date': '2027-01-10',
        'scheduled_rounds': 3,
        'teams': {'name': 'Takım A'},
      },
      'weight_targets': <dynamic>[],
    });
    expect(camp.teamId, 'eski');
    expect(camp.teamName, 'Takım A');
  });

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

  group('PDF indir (FR-38)', () {
    Future<void> download(WidgetTester tester) async {
      await tester.tap(find.text('PDF indir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İndir'));
      await tester.pumpAndSettle();
    }

    void fillAll(TestApp app) {
      _fill(app);
      TrainingSession session(String id, DateTime at, {String? status}) =>
          TrainingSession(
            id: id,
            version: 1,
            fighterId: 'u1',
            type: 'bjj',
            title: 'Yer',
            scheduledAt: at,
            durationMin: 60,
            status: status ?? 'completed',
          );
      app.trainings.sessions = [
        session('t1', DateTime(2026, 12, 2, 18)),
        session('t2', DateTime(2026, 12, 3, 18), status: 'cancelled'),
        // Kamptan önce.
        session('t3', DateTime(2026, 11, 3, 18)),
      ];
      app.sparrings.sessions = [
        SparringSession(
          id: 's1',
          version: 1,
          fighterId: 'u1',
          date: DateTime(2026, 12, 4),
          partnerName: 'Can Ak',
          intensity: 'light',
        ),
      ];
    }

    testWidgets('Baş Antrenör: önce uyarı, dosyada kampın bütün bölümleri', (
      tester,
    ) async {
      final app = await _open(tester, TeamRole.headCoach, arrange: fillAll);
      await tester.tap(find.text('PDF indir'));
      await tester.pumpAndSettle();
      expect(find.textContaining('sağlık verileri'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(app.savedFiles, isEmpty);

      await download(tester);
      final data = app.pdfReports.single;
      expect(app.savedFiles.single, startsWith('kamp-raporu-ayse-kara-'));
      expect(data.fighterName, 'Ayşe Kara');
      expect(data.camp.id, 'c1');
      expect(data.training.completed, 3);
      expect([for (final t in data.trainings) t.id], ['t1']);
      expect(data.sparring!.roundCount, 12);
      expect(data.sparrings, hasLength(1));
      expect([for (final w in data.weights!) w.id], ['w1']);
      expect(data.checkins, hasLength(2));
      expect(data.pains, isEmpty);
      expect([for (final i in data.injuries!) i.id], ['i1']);
    });

    testWidgets('Branş Antrenörünün dosyasında kilo ve sağlık yok', (
      tester,
    ) async {
      final app = await _open(
        tester,
        TeamRole.assistantCoach,
        arrange: fillAll,
      );
      final logFetches = app.weights.logFetches;
      await download(tester);
      final data = app.pdfReports.single;
      expect(data.sparrings, hasLength(1));
      expect(data.weights, isNull);
      expect(data.checkins, isNull);
      expect(data.pains, isNull);
      expect(data.injuries, isNull);
      expect(app.weights.logFetches, logFetches);
    });

    testWidgets('Fizyo\'nun dosyasında sparring yok', (tester) async {
      final app = await _open(tester, TeamRole.physio, arrange: fillAll);
      await download(tester);
      final data = app.pdfReports.single;
      expect(data.sparring, isNull);
      expect(data.sparrings, isNull);
      expect(data.weights, hasLength(1));
      expect(app.sparrings.rangeFetches, 0);
    });

    testWidgets('takımsız dövüşçü kendi raporunu adı ve takımıyla indirir', (
      tester,
    ) async {
      final app = await _openTeamless(
        tester,
        arrange: (app) {
          _fill(app);
          app.camps.camps = [_camp('c1', teamId: 'eski', teamName: 'Takım A')];
        },
      );
      await tester.tap(find.text('Geçmiş kayıtlarım'));
      await tester.pumpAndSettle();
      await download(tester);
      final data = app.pdfReports.single;
      expect(data.fighterName, 'Emre Kaya');
      expect(data.teamName, 'Takım A');
    });

    testWidgets('kaydedilince bildirir, vazgeçilince bildirmez', (
      tester,
    ) async {
      final app = await _open(tester, TeamRole.headCoach, arrange: fillAll);
      app.cancelSave = true;
      await download(tester);
      expect(find.text('PDF kaydedildi'), findsNothing);
      expect(find.text('PDF indir'), findsOneWidget);

      app.cancelSave = false;
      await download(tester);
      expect(find.text('PDF kaydedildi'), findsOneWidget);
    });

    testWidgets('veri okunamazsa dosya inmez, hata yazar', (tester) async {
      final app = await _open(tester, TeamRole.headCoach, arrange: fillAll);
      app.health.painFailure = const AppFailure('Bağlantı yok.');
      await download(tester);
      expect(find.text('Bağlantı yok.'), findsOneWidget);
      expect(app.savedFiles, isEmpty);

      app.health.painFailure = null;
      await download(tester);
      expect(find.text('Bağlantı yok.'), findsNothing);
      expect(app.savedFiles, hasLength(1));
    });

    testWidgets('hesap silme penceresi raporlara götürür, hesap silinmez', (
      tester,
    ) async {
      await _openTeamless(tester);
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hesabı sil'));
      await tester.pumpAndSettle();
      expect(find.textContaining('önce PDF olarak indir'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Raporlar'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Geçmiş kayıtlarım'), findsOneWidget);
      expect(find.text('Emin misin?'), findsNothing);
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
