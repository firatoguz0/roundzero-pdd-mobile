import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/repositories/sparring_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/fakes.dart';

const _rounds = [
  SparringRound(
    id: 'r1',
    version: 1,
    roundNo: 1,
    strikesLanded: 12,
    strikesAbsorbed: 7,
  ),
  SparringRound(
    id: 'r2',
    version: 1,
    roundNo: 2,
    strikesLanded: 4,
    strikesAbsorbed: 6,
  ),
];

SparringSession _session({
  List<SparringRound> rounds = _rounds,
  DateTime? date,
}) => SparringSession(
  id: 'p1',
  version: 1,
  fighterId: 'u2',
  date: date ?? DateTime(2026, 12, 15),
  partnerName: 'Can Demir',
  intensity: 'medium',
  rounds: rounds,
);

Restriction _restriction(String level) =>
    Restriction(level: level, startsOn: DateTime(2020));

Future<TestApp> _open(
  WidgetTester tester, {
  required TeamRole role,
  required String path,
  List<SparringSession> sessions = const [],
  List<Restriction> restrictions = const [],
  List<FightCamp> camps = const [],
  String userId = 'u1',
}) async {
  tester.view.physicalSize = const Size(400, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: userId, memberships: [membership(role)]);
  app.sparrings.sessions = sessions;
  app.sparrings.restrictions = restrictions;
  app.camps.camps = camps;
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
    test('vuruş farkı = vurulan − yenilen', () {
      expect(strikeDiff(_rounds), 3);
      expect(strikeDiff(const []), 0);
      expect(signed(3), '+3');
      expect(signed(-2), '-2');
      expect(signed(0), '0');
    });

    test('sıradaki raunt numarası silinen aradan etkilenmez', () {
      expect(nextRoundNo(const []), 1);
      expect(nextRoundNo(_rounds), 3);
      expect(nextRoundNo([_rounds[1]]), 3);
    });

    test('bayrak başlangıç ve bitiş günü dahil; yasak önceliklidir', () {
      final flag = Restriction(
        level: lightContact,
        startsOn: DateTime(2026, 12, 10),
        endsOn: DateTime(2026, 12, 20),
      );
      expect(flag.activeOn(DateTime(2026, 12, 9)), isFalse);
      expect(flag.activeOn(DateTime(2026, 12, 10)), isTrue);
      expect(flag.activeOn(DateTime(2026, 12, 20)), isTrue);
      expect(flag.activeOn(DateTime(2026, 12, 21)), isFalse);
      expect(
        restrictionOn([
          flag,
          _restriction(noSparring),
        ], DateTime(2026, 12, 15))!.level,
        noSparring,
      );
    });

    test('veritabanı hataları anlaşılır mesaja çevrilir', () {
      String message(String code, [String text = 'x']) =>
          SparringRepository.failure(
            PostgrestException(message: text, code: code),
          ).message;
      expect(
        message('23514', 'dövüşçüde sparring yasağı var'),
        'Dövüşçüde sparring yasağı var.',
      );
      expect(message('23514', 'check constraint'), 'Değer aralık dışında.');
      expect(message('23505'), 'Bu raunt zaten var.');
      expect(message('PT422'), 'Rauntlar sparring günü girilir.');
      expect(
        message('PT423'),
        'Raundu girilmiş sparring ileri tarihe taşınamaz.',
      );
      expect(message('PT409'), 'Kayıt değişti, yenile.');
    });
  });

  group('S24 liste', () {
    testWidgets('boş durum; dövüşçü ekleyemez', (tester) async {
      await _open(tester, role: TeamRole.fighter, path: '/sparring');
      expect(find.text('Sparring kaydı yok'), findsOneWidget);
      expect(find.text('Sparring ekle'), findsNothing);
    });

    testWidgets('partner araması ve yoğunluk süzgeci', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.assistantCoach,
        path: '/sparring',
        sessions: [_session()],
      );
      expect(find.text('Can Demir'), findsOneWidget);
      expect(find.textContaining('fark +3'), findsOneWidget);
      expect(find.textContaining('Ali Yılmaz'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Partner ara'),
        'veli',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Aramaya uyan kayıt yok.'), findsOneWidget);
      expect(app.sparrings.filters.last.query, 'veli');
    });

    testWidgets('S15 "Sparring" düğmesi; fizyoda yok', (tester) async {
      await _open(tester, role: TeamRole.physio, path: '/fighters/u2');
      expect(find.widgetWithText(OutlinedButton, 'Sparring'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await _open(tester, role: TeamRole.headCoach, path: '/fighters/u2');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Sparring'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Sparring listesi'), findsOneWidget);
      expect(find.text('Dövüşçü: Ali Yılmaz'), findsOneWidget);
    });
  });

  group('yeni kayıt', () {
    Future<void> fill(WidgetTester tester) async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Partner'),
        'Can Demir',
      );
    }

    testWidgets('partner ve yoğunluk zorunlu; aktif kampa bağlanır', (
      tester,
    ) async {
      final now = DateTime.now();
      final app = await _open(
        tester,
        role: TeamRole.assistantCoach,
        path: '/sparring/new?fighter=u2',
        camps: [
          FightCamp(
            id: 'c1',
            fighterId: 'u2',
            status: 'active',
            startDate: now.subtract(const Duration(days: 7)),
            endDate: now.add(const Duration(days: 30)),
            eventName: 'Kafes 12',
            fightDate: now.add(const Duration(days: 31)),
          ),
        ],
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Partner adı yazmalısın.'), findsOneWidget);
      expect(find.text('Yoğunluk seç.'), findsOneWidget);
      expect(app.sparrings.created, isEmpty);

      await fill(tester);
      await tester.tap(find.text('Sert'));
      await tester.pump();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      final created = app.sparrings.created.single;
      expect(created.plan.partnerName, 'Can Demir');
      expect(created.plan.intensity, 'hard');
      expect(created.campId, 'c1');
    });

    testWidgets('sparring yasağında kaydedilemez', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/sparring/new?fighter=u2',
        restrictions: [_restriction(noSparring)],
      );
      expect(find.text('Dövüşçüde sparring yasağı var'), findsOneWidget);
      await fill(tester);
      await tester.tap(find.text('Hafif'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.sparrings.created, isEmpty);
    });

    testWidgets('hafif temas: hafif önerilir, sert seçilirse uyarır', (
      tester,
    ) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/sparring/new?fighter=u2',
        restrictions: [_restriction(lightContact)],
      );
      expect(find.text('Hafif temas: yalnız hafif sparring'), findsOneWidget);
      await tester.tap(find.text('Sert'));
      await tester.pumpAndSettle();
      expect(find.textContaining('yoğunluk yüksek'), findsOneWidget);
      // Seçim yapılmazsa hafif gider.
      await tester.tap(find.text('Sert'));
      await tester.pumpAndSettle();
      await fill(tester);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.sparrings.created.single.plan.intensity, 'light');
    });
  });

  group('S25', () {
    testWidgets('dövüşçü salt okur', (tester) async {
      await _open(
        tester,
        role: TeamRole.fighter,
        path: '/sparring/p1',
        userId: 'u2',
        sessions: [_session()],
      );
      expect(find.text('Vuruş farkı (vurulan − yenilen): +3'), findsOneWidget);
      expect(find.text('2. raunt'), findsOneWidget);
      expect(find.byIcon(Icons.add_circle_outline), findsNothing);
      expect(find.text('Raunt ekle'), findsNothing);
      expect(find.text('Kaydı sil'), findsNothing);
    });

    testWidgets('antrenör sayaçla raunt günceller', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.assistantCoach,
        path: '/sparring/p1',
        sessions: [
          _session(rounds: [_rounds.first]),
        ],
      );
      // Değişiklik yokken kaydet kapalı; sayaç 0'ın altına inmez.
      final save = find.widgetWithText(FilledButton, 'Raundu kaydet');
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(
        tester
            .widget<IconButton>(
              find
                  .widgetWithIcon(IconButton, Icons.remove_circle_outline)
                  .at(2),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byTooltip('Vurulan darbe artır'));
      await tester.tap(find.byTooltip('Yapılan takedown artır'));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      final saved = app.sparrings.updatedRounds.single;
      expect(saved.strikesLanded, 13);
      expect(saved.takedownsLanded, 1);
      expect(saved.version, 1);
    });

    testWidgets('yasak sonradan konsa da kaydın partneri düzenlenir, yasaklı güne taşınamaz', (
      tester,
    ) async {
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, 15);
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/sparring/p1',
        sessions: [_session(rounds: const [], date: day)],
        restrictions: [_restriction(noSparring)],
      );
      await tester.ensureVisible(find.text('Kaydı düzenle'));
      await tester.tap(find.text('Kaydı düzenle'));
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Değişiklikleri kaydet');
      expect(find.text('Dövüşçüde sparring yasağı var'), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);

      await tester.ensureVisible(find.byIcon(Icons.event));
      await tester.tap(find.byIcon(Icons.event));
      await tester.pumpAndSettle();
      await tester.tap(find.text('16'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(app.sparrings.created, isEmpty);
    });

    group('raunt yalnız sparring günü ve sonrası (BR-17)', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = DateTime(now.year, now.month, now.day + 1);

      Future<DateTime> lastPickable(WidgetTester tester) async {
        await tester.ensureVisible(find.text('Kaydı düzenle'));
        await tester.tap(find.text('Kaydı düzenle'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byIcon(Icons.event));
        await tester.tap(find.byIcon(Icons.event));
        await tester.pumpAndSettle();
        return tester
            .widget<DatePickerDialog>(find.byType(DatePickerDialog))
            .lastDate;
      }

      testWidgets('yarınki kayıtta raunt yok, düzenleme ve silme var', (
        tester,
      ) async {
        await _open(
          tester,
          role: TeamRole.assistantCoach,
          path: '/sparring/p1',
          sessions: [_session(rounds: const [], date: tomorrow)],
        );
        expect(find.text('Raunt ekle'), findsNothing);
        expect(find.text('Rauntlar sparring günü girilir.'), findsOneWidget);
        expect(find.text('Kaydı sil'), findsOneWidget);
        // Raundu olmayan kayıt ileri alınabilir.
        expect((await lastPickable(tester)).isAfter(tomorrow), isTrue);
      });

      testWidgets('kuraldan önce girilmiş raunt salt okunur', (tester) async {
        await _open(
          tester,
          role: TeamRole.headCoach,
          path: '/sparring/p1',
          sessions: [_session(date: tomorrow)],
        );
        expect(find.text('1. raunt'), findsOneWidget);
        expect(find.byIcon(Icons.add_circle_outline), findsNothing);
        expect(find.text('Rauntlar sparring günü girilir.'), findsOneWidget);
        // Seçili gün aralığın dışında kalıp takvimi çökertmez.
        expect(await lastPickable(tester), tomorrow);
      });

      testWidgets('bugün raunt eklenir; raundu olan kayıt ileri alınamaz', (
        tester,
      ) async {
        await _open(
          tester,
          role: TeamRole.headCoach,
          path: '/sparring/p1',
          sessions: [_session(date: today)],
        );
        expect(find.text('Raunt ekle'), findsOneWidget);
        expect(await lastPickable(tester), today);
      });
    });

    testWidgets('raunt ekler ve onayla siler', (tester) async {
      final app = await _open(
        tester,
        role: TeamRole.headCoach,
        path: '/sparring/p1',
        sessions: [_session()],
      );
      await tester.tap(find.text('Raunt ekle'));
      await tester.pumpAndSettle();
      expect(app.sparrings.addedRounds, [3]);

      await tester.tap(find.byTooltip('Raundu sil').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
      await tester.pumpAndSettle();
      expect(app.sparrings.deletedRounds, ['r1']);

      await tester.ensureVisible(find.text('Kaydı sil'));
      await tester.tap(find.text('Kaydı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
      await tester.pumpAndSettle();
      expect(app.sparrings.deleted, ['p1']);
      expect(find.widgetWithText(AppBar, 'Sparring listesi'), findsOneWidget);
    });
  });
}
