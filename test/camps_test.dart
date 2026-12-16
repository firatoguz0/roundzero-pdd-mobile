import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/opponent.dart';
import 'package:roundzero/repositories/camp_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'helpers/fakes.dart';

const _fighter = Fighter(
  fullName: 'Can Ak',
  profile: FighterProfile(userId: 'u3', weightClassId: 1),
);
const _opponent = Opponent(
  id: 'o1',
  version: 1,
  teamId: 't1',
  fullName: 'Kerem Aydın',
);
final _camp = FightCamp(
  id: 'c1',
  fighterId: 'u3',
  status: 'active',
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2027, 1, 20),
  eventName: 'Kafes 12',
  fightDate: DateTime(2027, 1, 20),
  opponentName: 'Kerem Aydın',
);

Future<TestApp> _open(
  WidgetTester tester,
  String path, {
  TeamRole role = TeamRole.headCoach,
  List<FightCamp> camps = const [],
}) async {
  // Kamp formu uzun; tamamı kaydırmadan sığsın.
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final app = TestApp(userId: 'u1', memberships: [membership(role)]);
  app.fighters.fighters = const [_fighter];
  app.opponents.opponents = const [_opponent];
  app.camps.camps = camps;
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

/// Tarih penceresini açıp varsayılan günü (bugün) onaylar.
Future<void> _pickToday(WidgetTester tester, String button) async {
  await tester.tap(find.textContaining(button));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  group('haftalık hedef önerisi', () {
    test('7 günde bir eşit adım, son hedef bitiş günü', () {
      final targets = suggestTargets(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 22),
        startKg: 76,
        targetKg: 70,
      );
      expect(targets.map((t) => t.date.day), [8, 15, 22]);
      expect(targets.map((t) => t.kg), [74, 72, 70]);
    });

    test('bir haftadan kısa kampta tek hedef; bitiş önceyse hiç', () {
      List<WeightTarget> of(int endDay) => suggestTargets(
        start: DateTime(2026, 12, 10),
        end: DateTime(2026, 12, endDay),
        startKg: 72,
        targetKg: 70,
      );
      expect(of(14).single.kg, 70);
      expect(of(9), isEmpty);
    });
  });

  group('S16 kamp listesi', () {
    testWidgets('dövüşçü adı, rakip, tarih ve durum görünür; süzülür', (
      tester,
    ) async {
      await _open(tester, '/camps', camps: [_camp]);
      expect(find.text('Can Ak · Kafes 12'), findsOneWidget);
      expect(
        find.text('vs. Kerem Aydın · 20.01.2027 · Aktif'),
        findsOneWidget,
      );
      expect(find.text('Kamp aç'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İptal').last);
      await tester.pumpAndSettle();
      expect(find.text('Kamp yok'), findsOneWidget);
    });

    testWidgets('fizyo okur, kamp açamaz', (tester) async {
      await _open(tester, '/camps', role: TeamRole.physio, camps: [_camp]);
      expect(find.text('Can Ak · Kafes 12'), findsOneWidget);
      expect(find.text('Kamp aç'), findsNothing);
    });
  });

  group('S15 aktif kamp', () {
    testWidgets('kamp yoksa "Kamp aç" formu dövüşçü seçili açar', (
      tester,
    ) async {
      await _open(tester, '/fighters/u3');
      expect(find.text('Aktif kamp yok'), findsOneWidget);
      await tester.tap(find.text('Kamp aç'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Kamp formu'), findsOneWidget);
      expect(find.text('Can Ak'), findsOneWidget);
      // Sıklet ve hedef kilo dövüşçünün sıkletinden gelir (BR-04).
      expect(find.text('Hafif (70.3 kg)'), findsOneWidget);
      expect(find.text('70.3'), findsOneWidget);
    });

    testWidgets('aktif kamp varsa gösterilir', (tester) async {
      await _open(tester, '/fighters/u3', camps: [_camp]);
      expect(find.text('Aktif kamp: Kafes 12'), findsOneWidget);
      expect(find.text('Kamp aç'), findsNothing);
    });
  });

  group('S18 kamp formu', () {
    testWidgets('boş form kaydedilmez', (tester) async {
      final app = await _open(tester, '/camps/edit');
      await tester.tap(find.text('Kampı aç'));
      await tester.pumpAndSettle();
      expect(find.text('Dövüşçü seç.'), findsOneWidget);
      expect(find.text('Rakip seç.'), findsOneWidget);
      expect(find.text('Maç ve bitiş tarihini seç.'), findsOneWidget);
      expect(app.camps.created, isEmpty);
    });

    testWidgets('doldurulunca hedeflerle kaydeder; hata olursa form kalır', (
      tester,
    ) async {
      final app = await _open(tester, '/camps/edit?fighter=u3');
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kerem Aydın').last);
      await tester.pumpAndSettle();
      await tester.enterText(_field('Organizasyon adı'), ' Kafes 12 ');
      await _pickToday(tester, 'Maç tarihi');
      await tester.enterText(_field('Başlangıç kilosu (kg)'), '74,5');
      await tester.pumpAndSettle();

      app.camps.actionFailure = const AppFailure(
        'Bu dövüşçünün aktif kampı var.',
      );
      await tester.tap(find.text('Kampı aç'));
      await tester.pumpAndSettle();
      expect(find.text('Bu dövüşçünün aktif kampı var.'), findsOneWidget);
      expect(find.text('74,5'), findsOneWidget);

      app.camps.actionFailure = null;
      await tester.tap(find.text('Kampı aç'));
      await tester.pumpAndSettle();
      final camp = app.camps.created.single;
      expect(camp.fighterId, 'u3');
      expect(camp.opponentId, 'o1');
      expect(camp.eventName, 'Kafes 12');
      expect(camp.startKg, 74.5);
      expect(camp.targetKg, 70.3);
      expect(camp.rounds, 3);
      expect(camp.targets.single.kg, 70.3);
      expect(camp.toParams()['p_end'], isoDate(camp.fightDate));
      expect(find.widgetWithText(AppBar, 'Dövüş kampları'), findsOneWidget);
    });
  });

  testWidgets('form açıkken eklenen rakip seçim listesine gelir', (
    tester,
  ) async {
    await _open(tester, '/camps');
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    // Form açık bırakılıp başka sekmeden rakip eklenir.
    await tap(find.text('Kamp aç'));
    await tap(tab('Ana Sayfa'));
    await tap(find.widgetWithText(OutlinedButton, 'Rakipler'));
    await tap(find.text('Rakip ekle'));
    await tester.enterText(_field('Ad soyad'), 'Yeni Rakip');
    await tap(find.text('Kaydet'));
    await tap(tab('Kamplar'));

    await tap(find.byType(DropdownButtonFormField<String>).last);
    expect(find.text('Yeni Rakip'), findsWidgets);
  });

  test('veritabanı hata kodları modül mesajlarına çevrilir', () {
    String message(String code) => CampRepository.failure(
      PostgrestException(message: 'x', code: code),
    ).message;

    expect(message('23505'), 'Bu dövüşçünün aktif kampı var.');
    expect(message('42501'), 'Bu işlem için yetkin yok.');
  });
}
