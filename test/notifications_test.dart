import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/app_notification.dart';
import 'package:roundzero/widgets/notification_bell.dart';

import 'helpers/fakes.dart';

AppNotification _note(
  String id, {
  String title = 'Yeni antrenman',
  String? body = 'Güç',
  String team = 't1',
  bool read = false,
}) => AppNotification(
  id: id,
  userId: 'u1',
  teamId: team,
  type: 'training',
  title: title,
  body: body,
  createdAt: DateTime(2026, 12, 20, 9, 30),
  readAt: read ? DateTime(2026, 12, 20, 10) : null,
);

Future<TestApp> _home(
  WidgetTester tester, {
  List<AppNotification> items = const [],
  AppFailure? fetchError,
}) async {
  useTallScreen(tester);
  final app = TestApp(
    userId: 'u1',
    memberships: [
      membership(TeamRole.fighter, name: 'Kafes'),
      membership(TeamRole.physio, team: 't2', name: 'Sekizgen'),
    ],
  );
  app.notifications.items = [...items];
  app.notifications.fetchError = fetchError;
  await app.pump(tester);
  return app;
}

Future<void> _openList(WidgetTester tester) async {
  await tester.tap(find.byType(NotificationBell));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// Zilin üzerindeki sayı.
Finder _badge(String text) => find.descendant(
  of: find.byType(NotificationBell),
  matching: find.text(text),
);

void main() {
  test('satır modele çevrilir; read_at yoksa okunmamıştır', () {
    final n = AppNotification.fromJson({
      'id': 'n1',
      'user_id': 'u1',
      'team_id': 't1',
      'type': 'pain',
      'title': 'Yeni ağrı bildirimi',
      'body': 'Ağrı: 7/10',
      'related_id': 'p1',
      'read_at': null,
      'created_at': '2026-12-20T09:30:00+00:00',
    });
    expect(n.isUnread, isTrue);
    expect(n.relatedId, 'p1');
    expect(n.markedRead(DateTime(2026)).isUnread, isFalse);
  });

  group('zil', () {
    testWidgets('okunmamış sayısı görünür ve canlı artar', (tester) async {
      final app = await _home(
        tester,
        items: [_note('1'), _note('2'), _note('3', read: true)],
      );
      expect(_badge('2'), findsOneWidget);

      app.notifications.push(_note('4'));
      await tester.pumpAndSettle();
      expect(_badge('3'), findsOneWidget);
    });

    testWidgets('okunmamış yoksa sayı gösterilmez', (tester) async {
      await _home(tester, items: [_note('1', read: true)]);
      expect(_badge('0'), findsNothing);
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    });

    testWidgets('yüz ve üstü "99+" yazar', (tester) async {
      await _home(tester, items: [for (var i = 0; i < 100; i++) _note('$i')]);
      expect(_badge('99+'), findsOneWidget);
    });
  });

  group('S09 bildirimler', () {
    testWidgets('satırda başlık, metin, takım adı ve zaman var', (
      tester,
    ) async {
      await _home(
        tester,
        items: [_note('1', title: 'Yeni ağrı bildirimi', team: 't2')],
      );
      await _openList(tester);

      expect(find.text('Yeni ağrı bildirimi'), findsOneWidget);
      expect(find.text('Güç\nSekizgen · 20.12.2026 09:30'), findsOneWidget);
      expect(find.byIcon(Icons.circle), findsOneWidget);
    });

    testWidgets('satıra dokununca okundu olur, sayaç azalır', (tester) async {
      final app = await _home(
        tester,
        items: [
          _note('1', title: 'Birinci'),
          _note('2', title: 'İkinci'),
        ],
      );
      await _openList(tester);
      await _tap(tester, 'Birinci');

      expect(app.notifications.items.first.isUnread, isFalse);
      expect(app.notifications.items.last.isUnread, isTrue);
      expect(find.byIcon(Icons.circle), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_badge('1'), findsOneWidget);
    });

    testWidgets('"Tümünü okundu yap" hepsini okur ve düğme kaybolur', (
      tester,
    ) async {
      final app = await _home(tester, items: [_note('1'), _note('2')]);
      await _openList(tester);
      await _tap(tester, 'Tümünü okundu yap');

      expect(app.notifications.items.any((n) => n.isUnread), isFalse);
      expect(find.text('Tümünü okundu yap'), findsNothing);
      expect(find.byIcon(Icons.circle), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    });

    testWidgets('okundu yazılamazsa hata gösterilir, satır okunmamış kalır', (
      tester,
    ) async {
      final app = await _home(tester, items: [_note('1')]);
      app.notifications.markError = const AppFailure('Bağlantı yok.');
      await _openList(tester);
      await _tap(tester, 'Yeni antrenman');

      expect(find.text('Bağlantı yok.'), findsOneWidget);
      expect(find.byIcon(Icons.circle), findsOneWidget);
    });

    testWidgets('boş liste', (tester) async {
      await _home(tester);
      await _openList(tester);
      expect(find.text('Bildirim yok'), findsOneWidget);
    });

    testWidgets('hata ve tekrar dene', (tester) async {
      final app = await _home(
        tester,
        items: [_note('1')],
        fetchError: const AppFailure('İşlem tamamlanamadı.'),
      );
      await _openList(tester);
      expect(find.text('İşlem tamamlanamadı.'), findsOneWidget);

      app.notifications.fetchError = null;
      await _tap(tester, 'Tekrar dene');
      expect(find.text('Yeni antrenman'), findsOneWidget);
    });

    testWidgets('20şer yüklenir', (tester) async {
      await _home(
        tester,
        items: [for (var i = 1; i <= 25; i++) _note('$i', title: 'Sıra $i')],
      );
      await _openList(tester);
      expect(find.text('Sıra 21', skipOffstage: false), findsNothing);

      await tester.scrollUntilVisible(find.text('Daha fazla göster'), 500);
      await _tap(tester, 'Daha fazla göster');
      await tester.scrollUntilVisible(find.text('Sıra 25'), 500);
      expect(find.text('Sıra 25'), findsOneWidget);
      expect(find.text('Daha fazla göster'), findsNothing);
    });
  });
}
