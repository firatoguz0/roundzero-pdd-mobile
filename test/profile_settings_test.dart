import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/core/validators.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/repositories/team_repository.dart';

import 'helpers/fakes.dart';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<TestApp> _open(
  WidgetTester tester,
  String path, {
  TeamRole role = TeamRole.headCoach,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = TestApp(userId: 'u1', memberships: [membership(role, name: 'Kaplan MMA')]);
  await app.pump(tester);
  app.container.read(routerProvider).go(path);
  await tester.pumpAndSettle();
  return app;
}

void main() {
  test('telefon isteğe bağlı, yazılırsa 10–15 rakam', () {
    expect(Validators.phone(''), isNull);
    expect(Validators.phone('+90 532 111 22 33'), isNull);
    expect(Validators.phone('12345'), isNotNull);
    expect(Validators.phone('0532-111-22-33'), isNotNull);
    expect(Validators.phone('1' * 16), isNotNull);
  });

  test('boy ve reach sınırları, boş bırakılabilir', () {
    expect(Validators.heightCm(''), isNull);
    expect(Validators.heightCm('119'), isNotNull);
    expect(Validators.heightCm('230'), isNull);
    expect(Validators.reachCm('251'), isNotNull);
  });

  group('S07 profil', () {
    testWidgets('antrenörde dövüşçü alanları yok; boş telefon null kaydedilir', (tester) async {
      final app = await _open(tester, '/profile');
      expect(find.text('Dövüşçü bilgileri'), findsNothing);
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(app.profiles.updates.single, (fullName: 'Emre Kaya', phone: null));
      expect(app.profiles.fighterUpdates, isEmpty);
      expect(find.text('Kaydedildi'), findsOneWidget);
    });

    testWidgets('dövüşçü sportif bilgilerini kaydeder, sınır dışı boy reddedilir', (tester) async {
      final app = await _open(tester, '/profile', role: TeamRole.fighter);
      await tester.enterText(_field('Boy (cm)'), '300');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.profiles.updates, isEmpty);

      await tester.enterText(_field('Boy (cm)'), '180');
      await tester.enterText(_field('Galibiyet'), '5');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      final saved = app.profiles.fighterUpdates.single;
      expect(saved.heightCm, 180);
      expect(saved.wins, 5);
      expect(saved.reachCm, isNull);
    });

    testWidgets('form açıkken işlenen maç sonucu eski rekorla ezilmez', (tester) async {
      final app = await _open(tester, '/profile', role: TeamRole.fighter);
      // Baş Antrenör bu arada galibiyet işledi.
      app.profiles.fighter = const FighterProfile(userId: 'u1', wins: 1);
      await tester.enterText(_field('Boy (cm)'), '180');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      final sent = app.profiles.fighterChanges.single;
      expect(sent['height_cm'], 180);
      expect(sent.keys, isNot(anyElement(isIn(['wins', 'losses', 'draws']))));
      // Form yeni rekoru gösterir ve elle değiştirilen alan yine kaydedilir.
      final wins = tester.widget<TextFormField>(_field('Galibiyet'));
      expect(wins.controller!.text, '1');
      await tester.enterText(_field('Galibiyet'), '2');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(app.profiles.fighterChanges.last['wins'], 2);
      expect(app.profiles.fighterChanges.last.containsKey('losses'), isFalse);
    });
  });

  group('S08 ayarlar', () {
    testWidgets('profilden dişliyle açılır, geri döner', (tester) async {
      await _open(tester, '/profile');
      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.text('Çıkış yap'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ayarlar'), findsOneWidget);
    });

    testWidgets('açık tema seçilir ve saklanır', (tester) async {
      final app = await _open(tester, '/settings');
      await tester.tap(find.text('Açık'));
      await tester.pumpAndSettle();
      expect(app.theme.isLight, isTrue);
      expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);
    });

    testWidgets('şifre değiştirir ve Ayarlar\'a döner', (tester) async {
      final app = await _open(tester, '/settings');
      await tester.tap(find.text('Şifre değiştir'));
      await tester.pumpAndSettle();

      Future<void> submit(String current, String next, String confirm) async {
        await tester.enterText(_field('Mevcut şifre'), current);
        await tester.enterText(
          _field('Yeni şifre (en az 8, harf ve rakam)'),
          next,
        );
        await tester.enterText(_field('Yeni şifre (tekrar)'), confirm);
        await tester.tap(find.text('Şifreyi değiştir'));
        await tester.pumpAndSettle();
      }

      await submit('', 'kaplan2027', 'kaplan2027');
      expect(find.text('Mevcut şifreni yaz.'), findsOneWidget);
      await submit('kaplan2026', 'kaplan2026', 'kaplan2026');
      expect(find.text('Yeni şifre eskisinden farklı olmalı.'), findsOneWidget);
      await submit('kaplan2026', 'kaplan2027', 'kaplan2028');
      expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
      expect(app.auth.passwordChanges, isEmpty);

      await submit('kaplan2026', 'kaplan2027', 'kaplan2027');
      expect(app.auth.passwordChanges.single, (
        current: 'kaplan2026',
        next: 'kaplan2027',
      ));
      expect(find.textContaining('Şifren değişti.'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Ayarlar'), findsOneWidget);
    });

    testWidgets('mevcut şifre yanlışsa ekran açık kalır', (tester) async {
      final app = await _open(tester, '/settings/password');
      app.auth.failure = const AppFailure('Mevcut şifre hatalı.');
      await tester.enterText(_field('Mevcut şifre'), 'yanlis123');
      await tester.enterText(
        _field('Yeni şifre (en az 8, harf ve rakam)'),
        'kaplan2027',
      );
      await tester.enterText(_field('Yeni şifre (tekrar)'), 'kaplan2027');
      await tester.tap(find.text('Şifreyi değiştir'));
      await tester.pumpAndSettle();
      expect(find.text('Mevcut şifre hatalı.'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Şifre değiştir'), findsOneWidget);
      expect(app.auth.signOutCount, 0);
    });

    testWidgets('çıkış yapınca giriş ekranı gelir', (tester) async {
      final app = await _open(tester, '/settings');
      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      expect(app.auth.signOutCount, 1);
      expect(find.text('Şifremi unuttum'), findsOneWidget);
    });

    testWidgets('ayrılma onay ister; son takımdan ayrılınca S05 gelir', (tester) async {
      final app = await _open(tester, '/settings');
      await tester.tap(find.text('Kaplan MMA takımından ayrıl'));
      await tester.pumpAndSettle();
      expect(app.teams.leftTeams, isEmpty);
      await tester.tap(find.text('Ayrıl'));
      await tester.pumpAndSettle();
      expect(app.teams.leftTeams, ['t1']);
      expect(find.text('Davet kodun var mı?'), findsOneWidget);
    });

    testWidgets('hesap silme iki onay ister, sonra giriş ekranı gelir', (tester) async {
      final app = await _open(tester, '/settings');
      await tester.tap(find.text('Hesabı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
      expect(app.profiles.deleteCount, 0);
      await tester.tap(find.text('Hesabımı sil'));
      await tester.pumpAndSettle();
      expect(app.profiles.deleteCount, 1);
      expect(app.auth.signOutCount, 1);
      expect(find.text('Şifremi unuttum'), findsOneWidget);
    });

    testWidgets('silme reddedilirse hata yazılır, oturum açık kalır', (tester) async {
      final app = await _open(tester, '/settings');
      app.profiles.deleteFailure = const AppFailure('Önce başka bir Baş Antrenör ata.');
      await tester.tap(find.text('Hesabı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hesabımı sil'));
      await tester.pumpAndSettle();
      expect(find.text('Önce başka bir Baş Antrenör ata.'), findsOneWidget);
      expect(app.auth.signOutCount, 0);
    });

    testWidgets('kimsenin olmadığı takımda silme uyarısı çıkar', (tester) async {
      final app = await _open(tester, '/settings');
      app.teams.outcome = LeaveOutcome.deleteTeam;
      await tester.tap(find.text('Kaplan MMA takımından ayrıl'));
      await tester.pumpAndSettle();
      expect(find.textContaining('kalıcı olarak silinecek'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Takımı sil'));
      await tester.pumpAndSettle();
      expect(app.teams.leftTeams, ['t1']);
    });

    testWidgets('tek Baş Antrenör ayrılamaz, hata yazılır', (tester) async {
      final app = await _open(tester, '/settings');
      app.teams.actionFailure = const AppFailure('Önce başka bir Baş Antrenör ata.');
      await tester.tap(find.text('Kaplan MMA takımından ayrıl'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ayrıl'));
      await tester.pumpAndSettle();
      expect(find.text('Önce başka bir Baş Antrenör ata.'), findsOneWidget);
    });
  });
}
