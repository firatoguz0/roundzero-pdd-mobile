import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/daily_entry.dart';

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
    await tester.enterText(_field('Kilo (kg)'), '74,6');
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
    await tester.enterText(_field('Kilo (kg)'), '25');
    await tester.enterText(_field('Su (litre)'), '16');
    await _tap(tester, 'Kaydet');
    expect(find.text('Kilo 30–200 arasında olmalı.'), findsOneWidget);
    expect(find.text('0 ile 15 arasında olmalı.'), findsOneWidget);
    expect(find.text('Yorgunluk seç.'), findsOneWidget);
    expect(app.weights.saved, isEmpty);
  });

  testWidgets('boş kiloda "Kilo girmelisin" denir', (tester) async {
    await _open(tester);
    await _tap(tester, 'Kaydet');
    expect(find.text('Kilo girmelisin.'), findsOneWidget);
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
