import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/training_session.dart';

import 'helpers/fakes.dart';

final _now = DateTime.now();
final _today = DateTime(_now.year, _now.month, _now.day);

Future<TestApp> _open(
  WidgetTester tester,
  TeamRole role, [
  String path = '/home',
]) async {
  tester.view.physicalSize = const Size(400, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final userId = role == TeamRole.fighter ? 'u2' : 'u1';
  final app = TestApp(userId: userId, memberships: [membership(role)]);
  app.fighters.fighters = const [
    Fighter(
      fullName: 'Can Ak',
      profile: FighterProfile(userId: 'u2'),
    ),
  ];
  app.camps.camps = [
    FightCamp(
      id: 'c1',
      fighterId: 'u2',
      fightId: 'f1',
      status: 'active',
      startDate: _today.subtract(const Duration(days: 7)),
      endDate: _today.add(const Duration(days: 30)),
      eventName: 'Kafes 12',
      fightDate: _today.add(const Duration(days: 31)),
      opponentId: 'o1',
      opponentName: 'Kerem Aydın',
      startKg: 76,
      targetKg: 70,
    ),
  ];
  app.trainings.sessions = [
    TrainingSession(
      id: 't1',
      version: 1,
      fighterId: 'u2',
      type: 'striking',
      title: 'Pad çalışması',
      scheduledAt: _today.add(const Duration(hours: 12)),
      durationMin: 60,
      status: 'planned',
    ),
  ];
  app.sparrings.sessions = [
    SparringSession(
      id: 'p1',
      version: 1,
      fighterId: 'u2',
      date: _today,
      partnerName: 'Ali Usta',
      intensity: 'light',
    ),
  ];
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

String _path(TestApp app) =>
    app.container.read(routerProvider).state.uri.toString();

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).hitTestable());
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.text(label).hitTestable().first;
Finder _title(String title) => find.widgetWithText(AppBar, title).hitTestable();

/// docs/05 "Geri dönüş": ok gelinen sayfaya döner.
void main() {
  for (final role in [
    TeamRole.headCoach,
    TeamRole.assistantCoach,
    TeamRole.physio,
  ]) {
    testWidgets('${role.label}: dövüşçü detayından açılanlar oraya döner', (
      tester,
    ) async {
      final app = await _open(tester, role, '/fighters/u2');
      final pages = {
        'Antrenmanlar': 'Antrenman takvimi',
        if (role != TeamRole.physio) 'Sparring': 'Sparring listesi',
        'Kafes 12': 'Kamp detayı',
      };
      for (final MapEntry(key: label, value: title) in pages.entries) {
        final button = find.descendant(
          of: find.byType(ListView),
          matching: find.textContaining(label),
        );
        await _tap(tester, button.hitTestable().first);
        expect(_title(title), findsOneWidget, reason: label);
        await _back(tester);
        expect(_path(app), '/fighters/u2', reason: label);
      }
    });
  }

  testWidgets('süzülmüş takvimden antrenmana girip adım adım dönülür', (
    tester,
  ) async {
    final app = await _open(tester, TeamRole.headCoach, '/fighters/u2');
    await _tap(tester, _button('Antrenmanlar'));
    await _tap(tester, find.textContaining('Pad çalışması').hitTestable());
    expect(_title('Antrenman detayı'), findsOneWidget);
    // Oturum yenilenince (uygulama öne gelince) yığın bozulmaz.
    app.container.read(routerProvider).refresh();
    await tester.pumpAndSettle();
    await _back(tester);
    expect(_path(app), '/training?fighter=u2');
    await _back(tester);
    expect(_path(app), '/fighters/u2');
  });

  testWidgets('kamptan rakibe girilince kampa dönülür', (tester) async {
    final app = await _open(tester, TeamRole.headCoach, '/camps/c1');
    await _tap(tester, _button('Kerem Aydın'));
    expect(_path(app), '/opponents/o1');
    await _back(tester);
    expect(_path(app), '/camps/c1');
  });

  testWidgets('ana sayfadan açılanlar ana sayfaya döner', (tester) async {
    for (final (role, label) in [
      (TeamRole.headCoach, 'Sağlık'),
      (TeamRole.headCoach, 'Rakipler'),
      (TeamRole.headCoach, 'Kamp aç'),
      (TeamRole.headCoach, 'Davet kodu'),
      (TeamRole.fighter, 'Sağlığım'),
      (TeamRole.physio, 'Sakatlık ekle'),
      (TeamRole.assistantCoach, 'Sparring ekle'),
    ]) {
      final app = await _open(tester, role);
      await _tap(tester, _button(label));
      expect(_path(app), isNot('/home'), reason: '${role.label}: $label');
      await _back(tester);
      expect(_path(app), '/home', reason: '${role.label}: $label');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('ana sayfadaki sekme düğmesi sekmeye geçer, üstüne açmaz', (
    tester,
  ) async {
    final app = await _open(tester, TeamRole.assistantCoach);
    await _tap(tester, _button('Tümü ›'));
    expect(_path(app), '/sparring');
    expect(find.byType(BackButton).hitTestable(), findsNothing);
  });

  testWidgets('kaydedince form kapanır, geri basınca forma dönülmez', (
    tester,
  ) async {
    final app = await _open(tester, TeamRole.assistantCoach);
    app.container
        .read(routerProvider)
        .push('/sparring/new?fighter=u2')
        .ignore();
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Partner'), 'A');
    await tester.tap(find.text('Hafif'));
    await tester.pumpAndSettle();
    await _tap(tester, _button('Kaydet'));
    expect(_title('Sparring rauntları'), findsOneWidget);
    await _back(tester);
    expect(_path(app), '/home');
  });

  testWidgets(
    'sekmesi olmayan ekrana doğrudan gelinince ok ana sayfaya döner',
    (tester) async {
      for (final path in ['/training', '/sparring', '/health', '/opponents']) {
        final app = await _open(tester, TeamRole.headCoach, path);
        await _back(tester);
        expect(_path(app), '/home', reason: path);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets('kayıt sürerken geri dönülürse başka sayfa kapanmaz', (
    tester,
  ) async {
    final app = await _open(tester, TeamRole.fighter, '/profile');
    final router = app.container.read(routerProvider);
    router.push('/health').ignore();
    await tester.pumpAndSettle();
    router.push('/pain/new').ignore();
    await tester.pumpAndSettle();
    final save = app.health.holdSave = Completer<void>();
    await _tap(tester, find.text('Diz').hitTestable());
    await _tap(tester, find.text('4').hitTestable());
    // Gönderim sürerken gösterge döner; `pumpAndSettle` beklemez.
    await tester.tap(find.text('Gönder').hitTestable());
    await tester.pump();
    await _back(tester);
    expect(_path(app), '/health');
    save.complete();
    await tester.pumpAndSettle();
    expect(_path(app), '/health');
  });

  test('ekranlar alt sayfaları "go" ile açmaz', () {
    // `go` geldiği yeri unutur; yalnız sekme kökleri ve giriş akışı içindir.
    final deep = RegExp(r'''\.go\(\s*['"]/[^'"]*[/?]''');
    final bad = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            deep.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(bad, isEmpty);
  });
}
