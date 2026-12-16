import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';

import 'helpers/fakes.dart';

const _can = Fighter(
  fullName: 'Can Ak',
  profile: FighterProfile(userId: 'u3', wins: 5, losses: 1, heightCm: 178),
);
const _ilker = Fighter(
  fullName: 'İlker Demir',
  profile: FighterProfile(userId: 'u4', nickname: 'Kaya', weightClassId: 1),
);

Future<TestApp> _open(
  WidgetTester tester,
  String path, {
  List<Fighter> fighters = const [_ilker, _can],
}) async {
  useTallScreen(tester);
  final app = TestApp(
    userId: 'u1',
    memberships: [membership(TeamRole.physio)],
  );
  app.fighters.fighters = fighters;
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('ada göre sıralar; Türkçe harfle ve lakapla arar', (
    tester,
  ) async {
    await _open(tester, '/fighters');
    expect(
      tester.getTopLeft(find.text('Can Ak')).dy,
      lessThan(tester.getTopLeft(find.text('İlker Demir')).dy),
    );

    await tester.enterText(find.byType(TextField), 'ilker');
    await tester.pumpAndSettle();
    expect(find.text('İlker Demir'), findsOneWidget);
    expect(find.text('Can Ak'), findsNothing);

    await tester.enterText(find.byType(TextField), 'kaya');
    await tester.pumpAndSettle();
    expect(find.text('İlker Demir'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'yok');
    await tester.pumpAndSettle();
    expect(find.text('Aramaya uyan dövüşçü yok.'), findsOneWidget);
  });

  testWidgets('sıklete göre süzer', (tester) async {
    await _open(tester, '/fighters');
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hafif').last);
    await tester.pumpAndSettle();
    expect(find.text('İlker Demir'), findsOneWidget);
    expect(find.text('Can Ak'), findsNothing);
  });

  testWidgets('boş liste', (tester) async {
    await _open(tester, '/fighters', fighters: []);
    expect(find.text('Takımda dövüşçü yok'), findsOneWidget);
  });

  testWidgets('yüklenemezse "Tekrar dene" çalışır', (tester) async {
    useTallScreen(tester);
    final app = TestApp(
      userId: 'u1',
      memberships: [membership(TeamRole.headCoach)],
    );
    app.fighters.failure = const AppFailure('Bağlantı yok.');
    await app.pump(tester);
    app.container.read(routerProvider).go('/fighters');
    await tester.pumpAndSettle();
    expect(find.text('Bağlantı yok.'), findsOneWidget);

    app.fighters
      ..failure = null
      ..fighters = [_can];
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Can Ak'), findsOneWidget);
  });

  testWidgets('dokununca detay açılır: bilgiler ve rekor', (tester) async {
    await _open(tester, '/fighters');
    await tester.tap(find.text('Can Ak'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Dövüşçü detayı'), findsOneWidget);
    expect(find.text('5-1-0'), findsOneWidget);
    expect(find.text('178'), findsOneWidget);
    expect(find.text('Belirtilmedi'), findsWidgets);
  });

  testWidgets('takımda olmayan kimlik "bulunamadı" yazar', (tester) async {
    await _open(tester, '/fighters/baska');
    expect(find.text('Dövüşçü bulunamadı.'), findsOneWidget);
  });

  test('veritabanı satırı: sportif bilgi nesne, liste veya boş gelebilir', () {
    Fighter parse(Object? sport) => Fighter.fromJson({
      'user_id': 'u9',
      'profiles': {'full_name': 'Ali', 'fighter_profiles': sport},
    });
    const row = {
      'user_id': 'u9',
      'nickname': 'Bal',
      'wins': 2,
      'losses': 0,
      'draws': 0,
    };

    expect(parse(row).profile.nickname, 'Bal');
    expect(parse([row]).profile.wins, 2);
    expect(parse(null).userId, 'u9');
    expect(parse([]).profile.wins, 0);
  });
}
