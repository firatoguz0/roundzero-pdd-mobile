import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/repositories/training_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/fakes.dart';

/// Bu haftanın pazartesisinden [day] gün sonra, saat 10.00.
DateTime _thisWeek(int day) {
  final start = weekStart(DateTime.now());
  return DateTime(start.year, start.month, start.day + day, 10);
}

TrainingSession _session({
  String id = 's1',
  String fighterId = 'u2',
  String type = 'striking',
  String title = 'Pad çalışması',
  String status = 'planned',
  int duration = 60,
  int? rpe,
  int day = 0,
}) => TrainingSession(
  id: id,
  version: 1,
  fighterId: fighterId,
  type: type,
  title: title,
  scheduledAt: _thisWeek(day),
  durationMin: duration,
  status: status,
  rpe: rpe,
);

/// Bugünden [days] gün sonrası (eksi: öncesi), saat 10.00.
TrainingSession _daysFromToday(
  int days, {
  String status = 'planned',
  int? rpe,
}) {
  final now = DateTime.now();
  return TrainingSession(
    id: 's1',
    version: 1,
    fighterId: 'u2',
    type: 'striking',
    title: 'Pad çalışması',
    scheduledAt: DateTime(now.year, now.month, now.day + days, 10),
    durationMin: 60,
    status: status,
    rpe: rpe,
  );
}

/// Formdaki tarih düğmesine dokunur, açılan takvimi döndürür.
Future<DatePickerDialog> _openDatePicker(WidgetTester tester) async {
  await tester.ensureVisible(find.byIcon(Icons.event));
  await tester.tap(find.byIcon(Icons.event));
  await tester.pumpAndSettle();
  return tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
}

Future<TestApp> _open(
  WidgetTester tester, {
  required TeamRole role,
  required String path,
  List<TrainingSession> sessions = const [],
  String userId = 'u1',
  String? discipline,
}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(
    userId: userId,
    memberships: [membership(role, discipline: discipline)],
  );
  app.trainings.sessions = sessions;
  app.fighters.fighters = [
    const Fighter(
      fullName: 'Ali Yılmaz',
      profile: FighterProfile(userId: 'u2'),
    ),
  ];
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

void main() {
  group('hesaplar (saf fonksiyonlar)', () {
    test('hafta pazartesi başlar', () {
      expect(weekStart(DateTime(2026, 12, 16, 15)), DateTime(2026, 12, 14));
      expect(weekStart(DateTime(2026, 12, 20)), DateTime(2026, 12, 14));
      expect(weekStart(DateTime(2026, 12, 14)), DateTime(2026, 12, 14));
      expect(addWeeks(DateTime(2026, 12, 28), 1), DateTime(2027, 1, 4));
    });

    test('uyum = tamamlanan / (tamamlanan + kaçırılan)', () {
      final list = [
        _session(status: 'completed'),
        _session(status: 'completed'),
        _session(status: 'completed'),
        _session(status: 'missed'),
        _session(status: 'planned'),
        _session(status: 'cancelled'),
      ];
      expect(adherence(list), 0.75);
      expect(adherence([_session()]), isNull);
    });

    test('haftalık yük elle hesapla aynı: 6×60 + 8×90 = 1080', () {
      final list = [
        _session(status: 'completed', rpe: 6, duration: 60),
        _session(status: 'completed', rpe: 8, duration: 90),
        _session(status: 'completed', duration: 45), // RPE yok
        _session(status: 'missed', rpe: 9, duration: 60),
      ];
      expect(trainingLoad(list), 1080);
      expect(trainingLoad(const []), 0);
    });

    test('fizyo ve dövüşçü plan yapamaz, Baş Antrenör hepsini planlar', () {
      expect(plannableTypes(TeamRole.physio), isEmpty);
      expect(plannableTypes(TeamRole.headCoach), hasLength(7));
      expect(plannableTypes(TeamRole.fighter), isEmpty);
    });

    test('branş antrenörü kendi türlerini planlar', () {
      const coach = TeamRole.assistantCoach;
      expect(plannableTypes(coach, 'striking'), {'striking'});
      expect(plannableTypes(coach, 'bjj'), {'wrestling', 'bjj'});
      expect(plannableTypes(coach, 'wrestling'), plannableTypes(coach, 'bjj'));
      // Bu türler yalnız Baş Antrenöründür.
      const headOnly = {'sparring', 'conditioning', 'strength', 'recovery'};
      for (final d in [null, 'striking', 'wrestling', 'bjj']) {
        expect(plannableTypes(coach, d).intersection(headOnly), isEmpty);
      }
      // Branş seçilmemişse üç teknik tür.
      expect(plannableTypes(coach), hasLength(3));
    });

    test('süre 10–300 dakika', () {
      expect(validateDuration('9'), isNotNull);
      expect(validateDuration('10'), isNull);
      expect(validateDuration('300'), isNull);
      expect(validateDuration('301'), isNotNull);
      expect(validateDuration('bir saat'), isNotNull);
    });

    test('kamp içinde mi (gün olarak)', () {
      final start = DateTime(2026, 12, 1);
      final end = DateTime(2026, 12, 29);
      expect(withinCamp(DateTime(2026, 12, 29, 20), start, end), isTrue);
      expect(withinCamp(DateTime(2026, 12, 1, 6), start, end), isTrue);
      expect(withinCamp(DateTime(2026, 12, 30, 9), start, end), isFalse);
    });

    test('veritabanı hataları anlaşılır mesaja çevrilir', () {
      expect(
        TrainingRepository.failure(
          const PostgrestException(message: 'x', code: '23514'),
        ).message,
        'Değer aralık dışında.',
      );
      expect(
        TrainingRepository.failure(
          const PostgrestException(message: 'x', code: 'PT409'),
        ).message,
        'Kayıt değişti, yenile.',
      );
      expect(
        TrainingRepository.failure(
          const PostgrestException(message: 'x', code: 'PT422'),
        ).message,
        'Antrenman bitmeden işaretlenemez.',
      );
      expect(
        TrainingRepository.failure(
          const PostgrestException(message: 'x', code: 'PT423'),
        ).message,
        'İşaretlenen antrenman değiştirilemez.',
      );
      expect(
        TrainingRepository.failure(
          const PostgrestException(message: 'x', code: 'PT400'),
        ).message,
        'Geçmiş bir güne antrenman planlanamaz.',
      );
      expect(
        TrainingRepository.failure(
          const PostgrestException(message: 'x', code: '42501'),
        ).message,
        'Bu işlem için yetkin yok.',
      );
    });
  });

  group('işaretleme zamanı (BR-14)', () {
    final now = DateTime(2026, 12, 25, 12);

    TrainingSession at(DateTime time, {String status = 'planned'}) =>
        TrainingSession(
          id: 's',
          version: 1,
          fighterId: 'u2',
          type: 'striking',
          title: 'Pad',
          scheduledAt: time,
          durationMin: 60,
          status: status,
        );

    test('bitmeden işaretlenemez; bittiği an ve sonrası olur', () {
      // Süre 60 dk, şimdi 12.00.
      expect(at(DateTime(2026, 12, 26)).canBeReported(now), isFalse);
      expect(at(DateTime(2026, 12, 25, 18)).canBeReported(now), isFalse);
      expect(at(DateTime(2026, 12, 25, 11, 1)).canBeReported(now), isFalse);
      expect(at(DateTime(2026, 12, 25, 11)).canBeReported(now), isTrue);
      expect(at(DateTime(2026, 11, 1)).canBeReported(now), isTrue);
      expect(
        at(DateTime(2026, 12, 1), status: 'cancelled').canBeReported(now),
        isFalse,
      );
    });

    test('gece yarısını aşan antrenman bitmeden "İşaretlenmedi" olmaz', () {
      final late = at(DateTime(2026, 12, 24, 23, 30));
      expect(late.statusLabel(DateTime(2026, 12, 25, 0, 10)), 'Planlı');
      expect(late.statusLabel(DateTime(2026, 12, 25, 0, 30)), 'İşaretlenmedi');
    });

    test('yalnız günü geçmiş planlı kayıt "İşaretlenmedi" olur', () {
      expect(at(DateTime(2026, 12, 24, 23)).statusLabel(now), 'İşaretlenmedi');
      expect(at(DateTime(2026, 12, 25, 8)).statusLabel(now), 'Planlı');
      expect(at(DateTime(2026, 12, 26)).statusLabel(now), 'Planlı');
      expect(
        at(DateTime(2026, 12, 1), status: 'missed').statusLabel(now),
        'Kaçırıldı',
      );
    });

    testWidgets('yarınki antrenmanda dövüşçü form görmez', (tester) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        userId: 'u2',
        sessions: [_daysFromToday(1)],
      );
      expect(find.textContaining('Antrenman bitince ('), findsOneWidget);
      expect(find.text('Antrenmanı değerlendir'), findsNothing);
      expect(find.text('Kaydet'), findsNothing);
      expect(find.text('Planlı'), findsOneWidget);
    });

    testWidgets('dünkü antrenman "İşaretlenmedi" yazar ve işaretlenebilir', (
      tester,
    ) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        userId: 'u2',
        sessions: [_daysFromToday(-1)],
      );
      expect(find.text('İşaretlenmedi'), findsOneWidget);
      expect(find.text('Antrenmanı değerlendir'), findsOneWidget);
    });

    testWidgets('takvimde antrenör işaretlenmeyeni ve sayısını görür', (
      tester,
    ) async {
      await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training?fighter=u2',
        sessions: [_daysFromToday(-1)],
      );
      expect(find.textContaining('· İşaretlenmedi'), findsOneWidget);
      expect(find.textContaining('İşaretlenmedi: 1'), findsOneWidget);
      expect(find.byIcon(Icons.help_outline), findsOneWidget);
    });
  });

  group('S22 takvim', () {
    testWidgets('boş hafta', (tester) async {
      await _open(tester, role: TeamRole.fighter, path: '/training');
      expect(find.text('Bu hafta antrenman yok'), findsOneWidget);
      expect(find.text('Plan ekle'), findsNothing);
    });

    testWidgets('dövüşçü: antrenmanlar, uyum ve yük; plan ekleyemez', (
      tester,
    ) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training',
        userId: 'u2',
        sessions: [
          _session(status: 'completed', rpe: 6),
          _session(id: 's2', type: 'wrestling', title: 'Güreş drili', day: 2),
        ],
      );
      expect(find.text('Pad çalışması'), findsOneWidget);
      expect(find.text('Güreş drili'), findsOneWidget);
      expect(find.text('Uyum: %100'), findsOneWidget);
      // Güne göre ikinci satır ("İşaretlenmedi: 1") da olabilir.
      expect(
        find.textContaining('Haftalık yük (RPE × dk): 360'),
        findsOneWidget,
      );
      expect(find.text('Plan ekle'), findsNothing);
    });

    testWidgets('Baş Antrenör takımın tümünü dövüşçü adıyla görür', (
      tester,
    ) async {
      await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training',
        sessions: [_session()],
      );
      expect(find.textContaining('Ali Yılmaz'), findsOneWidget);
      expect(find.text('Plan ekle'), findsOneWidget);
      // Takımın tümünde özet gösterilmez.
      expect(find.textContaining('Uyum'), findsNothing);
    });

    testWidgets('S15 "Antrenmanlar" düğmesi o dövüşçünün takvimini açar', (
      tester,
    ) async {
      await _open(tester, role: TeamRole.headCoach, path: '/fighters/u2');
      await tester.tap(find.text('Antrenmanlar'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Antrenman takvimi'), findsOneWidget);
      expect(find.text('Dövüşçü: Ali Yılmaz'), findsOneWidget);
    });
  });

  group('S23', () {
    testWidgets('dövüşçü tamamlandı + RPE + not girer', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        userId: 'u2',
        sessions: [_daysFromToday(-1)],
      );
      expect(find.text('Planı değiştir'), findsNothing);

      await tester.tap(find.text('Tamamlandı'));
      await tester.pumpAndSettle();
      // RPE seçilmeden kaydedilmez.
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Ne kadar zorlandığını (RPE) seç.'), findsOneWidget);
      expect(app.trainings.reports, isEmpty);

      await tester.tap(find.widgetWithText(ChoiceChip, '7'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Notun'),
        'Sol omuz yoruldu',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.trainings.reports.single, (
        id: 's1',
        status: 'completed',
        rpe: 7,
        note: 'Sol omuz yoruldu',
      ));
    });

    testWidgets('kaçırıldı seçilirse RPE gönderilmez', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.fighter,
        path: '/training/s1',
        userId: 'u2',
        sessions: [_daysFromToday(-1, rpe: 5, status: 'completed')],
      );
      await tester.tap(find.text('Kaçırıldı'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.trainings.reports.single.status, 'missed');
      expect(app.trainings.reports.single.rpe, isNull);
    });

    testWidgets('Branş Antrenörü kondisyonu yalnız okur', (tester) async {
      await _open(
        tester,
        role: TeamRole.assistantCoach,
        path: '/training/s1',
        sessions: [_session(type: 'conditioning')],
      );
      expect(find.text('Pad çalışması'), findsOneWidget);
      expect(find.text('Planı değiştir'), findsNothing);
      expect(find.text('Antrenmanı değerlendir'), findsNothing);
      expect(find.text('Antrenmanı iptal et'), findsNothing);
    });

    testWidgets('fizyo antrenmanı yalnız okur', (tester) async {
      await _open(
        tester,
        role: TeamRole.physio,
        path: '/training/s1',
        sessions: [_session(type: 'conditioning')],
      );
      expect(find.text('Pad çalışması'), findsOneWidget);
      expect(find.text('Planı değiştir'), findsNothing);
      expect(find.text('Antrenmanı iptal et'), findsNothing);
      expect(find.text('Antrenmanı değerlendir'), findsNothing);
    });

    testWidgets('fizyo takvimi görür, "Plan ekle" yok', (tester) async {
      await _open(
        tester,
        role: TeamRole.physio,
        path: '/training',
        sessions: [_session()],
      );
      expect(find.text('Pad çalışması'), findsOneWidget);
      expect(find.text('Plan ekle'), findsNothing);
    });

    testWidgets('Branş Antrenörü kendi türünü değiştirir, formda yalnız '
        'teknik türler var', (tester) async {
      await _open(
        tester,
        role: TeamRole.assistantCoach,
        path: '/training/s1',
        sessions: [_session()],
      );
      expect(find.text('Planı değiştir'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await _open(tester, role: TeamRole.assistantCoach, path: '/training/new');
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<String>, 'Tür'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Güreş'), findsWidgets);
      expect(find.text('Kondisyon'), findsNothing);
      // Yalnız alt menüdeki sekme; tür listesinde yok.
      expect(
        find.widgetWithText(DropdownMenuItem<String>, 'Sparring'),
        findsNothing,
      );
    });

    testWidgets('sparring planında o günün bayrağı uyarır, engellemez', (
      tester,
    ) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training/new?fighter=u2',
      );
      final today = DateUtils.dateOnly(DateTime.now());
      app.sparrings.restrictions = [
        Restriction(
          fighterId: 'u2',
          level: noSparring,
          startsOn: today,
          endsOn: today,
        ),
      ];
      const warning = 'Bu tarihte sparring yasağı var';
      Future<void> pick(String type) async {
        await tester.tap(
          find.widgetWithText(DropdownButtonFormField<String>, 'Tür'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(type).last);
        await tester.pumpAndSettle();
      }

      await pick('Vuruş');
      expect(find.text(warning), findsNothing);
      await pick('Sparring');
      expect(find.text(warning), findsOneWidget);

      // Yasağın bitişinden sonraki güne alınınca uyarı kalkar.
      Future<void> move(DateTime day) async {
        await _openDatePicker(tester);
        Navigator.of(tester.element(find.byType(DatePickerDialog))).pop(day);
        await tester.pumpAndSettle();
      }

      await move(DateTime(today.year, today.month, today.day + 1));
      expect(find.text(warning), findsNothing);
      await move(today);
      expect(find.text(warning), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Başlık'),
        'Sparring',
      );
      // Uyarı görünürken de kaydedilir.
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.trainings.created.single.plan.type, 'sparring');
    });

    testWidgets('Baş Antrenör plan ekler; aktif kampa bağlanır', (
      tester,
    ) async {
      final now = DateTime.now();
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.headCoach)],
      );
      app.camps.camps = [
        FightCamp(
          id: 'c1',
          fighterId: 'u2',
          status: 'active',
          startDate: now.subtract(const Duration(days: 7)),
          endDate: now.add(const Duration(days: 30)),
          eventName: 'Kafes 12',
          fightDate: now.add(const Duration(days: 31)),
        ),
      ];
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await app.pump(tester);
      app.container.read(routerProvider).go('/training?fighter=u2');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan ekle'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Yeni antrenman'), findsOneWidget);

      // Başlıksız ve türsüz kaydedilmez.
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Tür seç.'), findsOneWidget);
      expect(find.text('Başlık yazmalısın.'), findsOneWidget);

      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<String>, 'Tür'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Güreş').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Başlık'),
        'Takedown savunması',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Süre (dakika)'),
        '90',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      final created = app.trainings.created.single;
      expect(created.plan.fighterId, 'u2');
      expect(created.plan.type, 'wrestling');
      expect(created.plan.title, 'Takedown savunması');
      expect(created.plan.durationMin, 90);
      expect(created.campId, 'c1');
      // Takvime döner.
      expect(find.widgetWithText(AppBar, 'Antrenman takvimi'), findsOneWidget);
    });

    testWidgets('işaretlenmiş antrenman antrenöre kilitli (BR-16)', (
      tester,
    ) async {
      for (final status in ['completed', 'missed']) {
        await _open(
          tester,
          role: TeamRole.headCoach,
          path: '/training/s1',
          sessions: [_daysFromToday(-1, status: status)],
        );
        expect(find.textContaining('artık değiştirilemez'), findsOneWidget);
        expect(find.text('Planı değiştir'), findsNothing);
        expect(find.text('Antrenmanı iptal et'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('yeni planda geçmiş gün seçilemez (BR-15)', (tester) async {
      await _open(tester, role: TeamRole.headCoach, path: '/training/new');
      final picker = await _openDatePicker(tester);
      final today = DateUtils.dateOnly(DateTime.now());
      expect(picker.firstDate, today);
      expect(picker.selectableDayPredicate!(today), isTrue);
      expect(
        picker.selectableDayPredicate!(
          DateTime(today.year, today.month, today.day - 1),
        ),
        isFalse,
      );
    });

    testWidgets('eski antrenmanda yalnız kendi günü ve bugünden sonrası', (
      tester,
    ) async {
      final old = _daysFromToday(-3);
      await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training/s1',
        sessions: [old],
      );
      final picker = await _openDatePicker(tester);
      final day = DateUtils.dateOnly(old.scheduledAt);
      final today = DateUtils.dateOnly(DateTime.now());
      expect(picker.initialDate, day);
      expect(picker.selectableDayPredicate!(day), isTrue);
      expect(
        picker.selectableDayPredicate!(
          DateTime(day.year, day.month, day.day + 1),
        ),
        isFalse,
      );
      expect(picker.selectableDayPredicate!(today), isTrue);
    });

    testWidgets('süre aralık dışındaysa kaydedilmez', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training/s1',
        sessions: [_session()],
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Süre (dakika)'),
        '5',
      );
      await tester.tap(find.text('Değişiklikleri kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Süre 10–300 dakika olmalı.'), findsOneWidget);
      expect(app.trainings.planUpdates, isEmpty);
    });

    testWidgets('Baş Antrenör iptal eder', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training/s1',
        sessions: [_session()],
      );
      await tester.ensureVisible(find.text('Antrenmanı iptal et'));
      await tester.tap(find.text('Antrenmanı iptal et'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'İptal et'));
      await tester.pumpAndSettle();
      expect(app.trainings.cancelled, ['s1']);
    });

    testWidgets('iptal edilen antrenman salt okunur', (tester) async {
      await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/training/s1',
        sessions: [_session(status: 'cancelled')],
      );
      expect(find.text('İptal'), findsOneWidget);
      expect(find.text('Planı değiştir'), findsNothing);
    });
  });
}
