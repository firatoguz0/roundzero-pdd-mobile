import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/fight_camp.dart';

import 'helpers/fakes.dart';

Future<TestApp> _open(
  WidgetTester tester, {
  void Function(TestApp app)? arrange,
}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(
    userId: 'u1',
    memberships: [membership(TeamRole.fighter)],
  );
  arrange?.call(app);
  await app.pump(tester);
  await tester.tap(find.text('Günlük giriş'));
  await tester.pumpAndSettle();
  return app;
}

FightCamp _camp() => FightCamp(
  id: 'c1',
  fighterId: 'u1',
  status: 'active',
  startDate: DateTime(2026, 12, 1),
  endDate: DateTime(2027, 1, 20),
  eventName: 'Kafes 12',
  fightDate: DateTime(2027, 1, 21),
  startKg: 80,
  targetKg: 70,
);

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  test('saate göre ön seçili dönem', () {
    expect(defaultPeriod(DateTime(2026, 1, 1, 7)), 'morning');
    expect(defaultPeriod(DateTime(2026, 1, 1, 20)), 'evening');
  });

  testWidgets('virgüllü kilo ve durum kaydedilir, ana sayfaya dönülür', (
    tester,
  ) async {
    final app = await _open(tester);
    await _tap(tester, 'Akşam');
    await tester.enterText(_field('Kilo (kg, isteğe bağlı)'), '74,6');
    await tester.enterText(_field('Uyku (saat)'), '7,5');
    await _tap(tester, '3');
    await _tap(tester, 'Kaydet');
    expect(app.weights.saved.single, (
      campId: null,
      period: 'evening',
      kg: 74.6,
    ));
    expect(app.checkins.saved.single.sleepH, 7.5);
    expect(app.checkins.saved.single.fatigue, 3);
    expect(find.widgetWithText(AppBar, 'Günlük giriş'), findsNothing);
  });

  testWidgets('yorgunluk seçilmeden ve sınır dışında kaydedilmez', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.enterText(_field('Kilo (kg, isteğe bağlı)'), '25');
    await tester.enterText(_field('Su (litre)'), '16');
    await _tap(tester, 'Kaydet');
    expect(find.text('Kilo 30–200 arasında olmalı.'), findsOneWidget);
    expect(find.text('0 ile 15 arasında olmalı.'), findsOneWidget);
    expect(find.text('Yorgunluk seç.'), findsOneWidget);
    expect(app.weights.saved, isEmpty);
  });

  testWidgets('aktif kamp varken boş kiloda "Kilo girmelisin" denir', (
    tester,
  ) async {
    final app = await _open(
      tester,
      arrange: (app) => app.camps.camps = [_camp()],
    );
    expect(find.text('Kilo (kg)'), findsOneWidget);
    await _tap(tester, '3');
    await _tap(tester, 'Kaydet');
    expect(find.text('Kilo girmelisin.'), findsOneWidget);
    expect(app.checkins.saved, isEmpty);
  });

  testWidgets('kamp yokken kilo isteğe bağlı: boşsa yalnız durum kaydedilir', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(find.text('Kilo (kg, isteğe bağlı)'), findsOneWidget);
    await _tap(tester, '4');
    await _tap(tester, 'Kaydet');
    expect(app.weights.saved, isEmpty);
    expect(app.checkins.saved.single.fatigue, 4);
    expect(find.widgetWithText(AppBar, 'Günlük giriş'), findsNothing);
  });

  testWidgets('kamp yokken yazılan kilo yine denetlenir ve kaydedilir', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.enterText(_field('Kilo (kg, isteğe bağlı)'), '25');
    await _tap(tester, '2');
    await _tap(tester, 'Kaydet');
    expect(find.text('Kilo 30–200 arasında olmalı.'), findsOneWidget);
    expect(app.weights.saved, isEmpty);

    await tester.enterText(_field('Kilo (kg, isteğe bağlı)'), '80,2');
    await _tap(tester, 'Kaydet');
    expect(app.weights.saved.single.kg, 80.2);
    expect(app.checkins.saved.single.fatigue, 2);
  });

  testWidgets('önceki giriş dolu gelir; hata olursa form kalır', (
    tester,
  ) async {
    final app = await _open(
      tester,
      arrange: (app) {
        app.weights.today = {'morning': 75, 'evening': 76.2};
        app.checkins.today = const DailyCheckin(fatigue: 2, sleepH: 8);
        app.weights.actionFailure = const AppFailure('Bağlantı yok.');
      },
    );
    await _tap(tester, 'Akşam');
    expect(find.text('76.2'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    await _tap(tester, 'Kaydet');
    expect(find.text('Bağlantı yok.'), findsOneWidget);
    expect(find.text('76.2'), findsOneWidget);
    expect(app.checkins.saved, isEmpty);
  });
}
