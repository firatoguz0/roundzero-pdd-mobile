import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/screens/home_screen.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/models/team_invite.dart';
import 'package:roundzero/models/team_member.dart';

import 'helpers/fakes.dart';

const _me = TeamMember(id: 'm1', userId: 'u1', fullName: 'Emre Kaya', role: TeamRole.headCoach);
const _coach = TeamMember(id: 'm2', userId: 'u2', fullName: 'Ali Demir', role: TeamRole.assistantCoach, discipline: 'bjj', phone: '5550001122');
const _fighter = TeamMember(id: 'm3', userId: 'u3', fullName: 'Can Ak', role: TeamRole.fighter);

Future<TestApp> _open(
  WidgetTester tester,
  String path, {
  TeamRole role = TeamRole.headCoach,
  List<TeamMember> members = const [_me, _coach, _fighter],
}) async {
  useTallScreen(tester);
  final app = TestApp(userId: 'u1', memberships: [membership(role, name: 'Kaplan MMA')]);
  app.teams.members = members;
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

void main() {
  group('S10 takım ve üyeler', () {
    testWidgets('üyeler role göre gruplanır, branş ve "(sen)" yazar', (tester) async {
      await _open(tester, '/team');
      expect(find.text('Emre Kaya (sen)'), findsOneWidget);
      expect(find.text('Branş Antrenörü'), findsOneWidget);
      expect(find.text('BJJ · 5550001122'), findsOneWidget);
      expect(find.byTooltip('Davet kodları'), findsOneWidget);
    });

    testWidgets('dövüşçü seçiciden açar; davet ve yönetim yok', (tester) async {
      await _open(tester, '/home', role: TeamRole.fighter);
      await tester.tap(find.text('Kaplan MMA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Takım üyeleri'));
      await tester.pumpAndSettle();

      expect(find.text('Ali Demir'), findsOneWidget);
      expect(find.text('BJJ · 5550001122'), findsOneWidget); // telefon görünür
      expect(find.byTooltip('Davet kodları'), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('S11 üye detayı', () {
    testWidgets('rol değiştirince branş gönderilmez', (tester) async {
      final app = await _open(tester, '/team/members/m2');
      await tester.tap(find.text('Branş Antrenörü'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fizyoterapist').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      final call = app.teams.manageCalls.single;
      expect(call.role, TeamRole.physio);
      expect(call.discipline, isNull);
      expect(call.remove, isFalse);
    });

    testWidgets('branş seçilip kaydedilir; "Kondisyon" listede yok', (tester) async {
      final app = await _open(tester, '/team/members/m2');
      await tester.tap(find.text('BJJ'));
      await tester.pumpAndSettle();
      expect(find.text('Kondisyon'), findsNothing);
      await tester.tap(find.text('Güreş').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      final call = app.teams.manageCalls.single;
      expect(call.role, TeamRole.assistantCoach);
      expect(call.discipline, 'wrestling');
    });

    testWidgets('kaldırılmış branşı olan üye listede ve detayda açılır', (tester) async {
      const old = TeamMember(id: 'm4', userId: 'u4', fullName: 'Ece Su', role: TeamRole.assistantCoach, discipline: 'conditioning');
      await _open(tester, '/team', members: const [_me, old]);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Ece Su'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Branş'), findsOneWidget);
    });

    testWidgets('çıkarma onay ister', (tester) async {
      final app = await _open(tester, '/team/members/m3');
      await tester.tap(find.text('Takımdan çıkar'));
      await tester.pumpAndSettle();
      expect(app.teams.manageCalls, isEmpty);

      await tester.tap(find.text('Çıkar'));
      await tester.pumpAndSettle();
      expect(app.teams.manageCalls.single.remove, isTrue);
      expect(find.text('Can Ak'), findsNothing);
    });

    testWidgets('dövüşçünün rolü değiştirilemez, kendini çıkaramaz', (tester) async {
      await _open(tester, '/team/members/m3');
      expect(find.text('Kaydet'), findsNothing);
      expect(find.text('Takımdan çıkar'), findsOneWidget);
    });

    testWidgets('kendini çıkarma düğmesi yok', (tester) async {
      await _open(tester, '/team/members/m1');
      expect(find.text('Kaydet'), findsOneWidget);
      expect(find.text('Takımdan çıkar'), findsNothing);
    });

    testWidgets('son Baş Antrenör hatası ekranda yazar', (tester) async {
      final app = await _open(tester, '/team/members/m2');
      app.teams.actionFailure = const AppFailure('Önce başka bir Baş Antrenör ata.');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Önce başka bir Baş Antrenör ata.'), findsOneWidget);
    });
  });

  group('S12 davet kodları', () {
    testWidgets('boş durum, kod üretme ve sınır dışı değer', (tester) async {
      final app = await _open(tester, '/team/invites');
      expect(find.text('Aktif davet kodu yok.'), findsOneWidget);

      final days = find.widgetWithText(TextFormField, 'Süre (1–30 gün)');
      await tester.enterText(days, '31');
      await tester.tap(find.text('Kod üret'));
      await tester.pumpAndSettle();
      expect(find.text('1 ile 30 arasında bir sayı gir.'), findsOneWidget);
      expect(app.invites.created, isEmpty);

      await tester.enterText(days, '14');
      await tester.tap(find.text('Kod üret'));
      await tester.pumpAndSettle();
      expect(app.invites.created.single, (role: TeamRole.fighter, days: 14, maxUses: 1));
      expect(find.text('KOD0000001'), findsOneWidget);
    });

    testWidgets('Kopyala, Paylaş ve onaylı iptal', (tester) async {
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      final app = await _open(tester, '/team/invites');
      await tester.tap(find.text('Kod üret'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kopyala'));
      await tester.pumpAndSettle();
      expect(clipboard, 'KOD0000001');
      expect(find.text('Kopyalandı'), findsOneWidget);

      await tester.tap(find.text('Paylaş'));
      await tester.pumpAndSettle();
      expect(app.shared.single, contains('Kaplan MMA takımına Dövüşçü olarak davetlisin. Davet kodun: KOD0000001'));

      await tester.tap(find.text('İptal et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İptal et').last);
      await tester.pumpAndSettle();
      expect(app.invites.revoked, ['i1']);
      expect(find.text('Aktif davet kodu yok.'), findsOneWidget);
    });

    test('süresi dolmuş, tükenmiş ve iptal edilmiş kod aktif sayılmaz', () {
      final now = DateTime(2026, 12, 16);
      TeamInvite invite({int used = 0, DateTime? revoked, int days = 1}) => TeamInvite(
        id: 'i',
        code: 'X',
        role: TeamRole.fighter,
        expiresAt: now.add(Duration(days: days)),
        maxUses: 1,
        usedCount: used,
        revokedAt: revoked,
      );
      expect(invite().isActive(now), isTrue);
      expect(invite(used: 1).isActive(now), isFalse);
      expect(invite(days: -1).isActive(now), isFalse);
      expect(invite(revoked: now).isActive(now), isFalse);
    });
  });
}
