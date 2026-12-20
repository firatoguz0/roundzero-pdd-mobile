import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/screens/home_screen.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/repositories/team_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/fakes.dart';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('RPC hata eşlemesi', () {
    PostgrestException pg(String code) => PostgrestException(message: 'x', code: code);

    test('zaten üye / ikinci dövüşçü üyeliği', () {
      expect(
        TeamRepository.rpcFailure(pg('23505')).message,
        'Zaten bu takımdasın ya da başka bir takımda dövüşçüsün.',
      );
    });

    test('takım adı hatası yalnız ad verilen işlemde özel mesaj olur', () {
      expect(
        TeamRepository.rpcFailure(pg('23514'), invalidValue: 'Takım adı 2–60 karakter olmalı.').message,
        'Takım adı 2–60 karakter olmalı.',
      );
      expect(TeamRepository.rpcFailure(pg('23514')).message, 'Girilen değer geçerli değil.');
    });

    test('geçersiz kod ve yetki genel eşlemeden gelir', () {
      expect(TeamRepository.rpcFailure(pg('P0002')).message, 'Kod geçersiz veya süresi dolmuş.');
      expect(TeamRepository.rpcFailure(pg('42501')).message, 'Bu işlem için yetkin yok.');
    });
  });

  group('S05 takım kur / katıl', () {
    testWidgets('kısa kod alanın altında hata verir, istek gitmez', (tester) async {
      useTallScreen(tester);
      final app = TestApp(userId: 'u1');
      await app.pump(tester);

      await tester.enterText(_field('Davet kodu'), 'abc');
      await tester.tap(find.text('Takıma katıl'));
      await tester.pumpAndSettle();

      expect(find.text('Davet kodu 10 harf veya rakamdan oluşur.'), findsOneWidget);
      expect(app.teams.joinedCodes, isEmpty);
    });

    testWidgets('kod büyük harfe çevrilir; geçerli kodla katılınca ana sayfa açılır', (tester) async {
      useTallScreen(tester);
      final app = TestApp(userId: 'u1');
      await app.pump(tester);

      await tester.enterText(_field('Davet kodu'), 'abcde12345');
      await tester.tap(find.text('Takıma katıl'));
      await tester.pumpAndSettle();

      expect(app.teams.joinedCodes, ['ABCDE12345']);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(app.store.saved['u1'], 'joined-1');
    });

    testWidgets('geçersiz kod hatası alanın altında yazılır', (tester) async {
      useTallScreen(tester);
      final app = TestApp(userId: 'u1');
      app.teams.actionFailure = const AppFailure('Kod geçersiz veya süresi dolmuş.');
      await app.pump(tester);

      await tester.enterText(_field('Davet kodu'), 'ABCDE12345');
      await tester.tap(find.text('Takıma katıl'));
      await tester.pumpAndSettle();

      expect(find.text('Kod geçersiz veya süresi dolmuş.'), findsOneWidget);
      expect(find.text('Hoş geldin Emre'), findsOneWidget); // S05'te kaldı
    });

    testWidgets('takım kurunca kuran Baş Antrenör olur', (tester) async {
      useTallScreen(tester);
      final app = TestApp(userId: 'u1');
      await app.pump(tester);

      await tester.enterText(_field('Yeni takımın adı'), '  Kaplan MMA ');
      await tester.tap(find.text('Yeni takım kur'));
      await tester.pumpAndSettle();

      expect(app.teams.createdNames, ['Kaplan MMA']);
      expect(find.text('Kaplan MMA'), findsOneWidget);
      expect(find.text('Baş Antrenör'), findsOneWidget);
    });

    testWidgets('1 harfli takım adı reddedilir', (tester) async {
      useTallScreen(tester);
      final app = TestApp(userId: 'u1');
      await app.pump(tester);

      await tester.enterText(_field('Yeni takımın adı'), 'A');
      await tester.tap(find.text('Yeni takım kur'));
      await tester.pumpAndSettle();

      expect(find.text('Takım adı 2–60 karakter olmalı.'), findsOneWidget);
      expect(app.teams.createdNames, isEmpty);
    });

    testWidgets('takımsız kullanıcıda çıkış var', (tester) async {
      useTallScreen(tester);
      final app = TestApp(userId: 'u1');
      await app.pump(tester);
      expect(find.text('Çıkış yap'), findsOneWidget);
    });
  });

  testWidgets('Baş Antrenör "Takım ekle"de yalnız koda katılabilir', (tester) async {
    useTallScreen(tester);
    final app = TestApp(
      userId: 'u1',
      memberships: [membership(TeamRole.headCoach, name: 'A Takımı')],
    );
    await app.pump(tester);
    await tester.tap(find.text('A Takımı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Takım ekle'));
    await tester.pumpAndSettle();

    expect(find.text('Takıma katıl'), findsOneWidget);
    expect(find.text('Yeni takım kur'), findsNothing);
  });

  group('takım seçici', () {
    testWidgets('aktif takım adı ve rolü yazar', (tester) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.fighter, name: 'Kaplan MMA')],
      );
      await app.pump(tester);

      expect(find.text('Kaplan MMA'), findsOneWidget);
      expect(find.text('Dövüşçü'), findsWidgets);
    });

    testWidgets('ikinci takıma geçince rol ve alt menü değişir', (tester) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [
          membership(TeamRole.fighter, team: 't1', name: 'A Takımı'),
          membership(TeamRole.headCoach, team: 't2', name: 'B Takımı'),
        ],
      );
      await app.pump(tester);
      expect(find.text('Kilo'), findsOneWidget); // dövüşçü menüsü

      await tester.tap(find.text('A Takımı'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('B Takımı'));
      await tester.pumpAndSettle();

      expect(app.store.saved['u1'], 't2');
      expect(find.text('Kilo'), findsNothing);
      expect(find.text('Dövüşçüler'), findsOneWidget); // baş antrenör menüsü
    });

    testWidgets('"Takım ekle" S05\'i açar, geri oku ana sayfaya döner', (tester) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.headCoach, name: 'A Takımı')],
      );
      await app.pump(tester);

      await tester.tap(find.text('A Takımı'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Takım ekle'));
      await tester.pumpAndSettle();

      expect(find.text('Davet kodun var mı?'), findsOneWidget);
      expect(find.text('Çıkış yap'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('takımı olan kullanıcı ikinci takım kurunca o aktif olur', (tester) async {
      useTallScreen(tester);
      final app = TestApp(
        userId: 'u1',
        memberships: [membership(TeamRole.fighter, name: 'A Takımı')],
      );
      await app.pump(tester);

      await tester.tap(find.text('A Takımı'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Takım ekle'));
      await tester.pumpAndSettle();
      await tester.enterText(_field('Yeni takımın adı'), 'İkinci Takım');
      await tester.tap(find.text('Yeni takım kur'));
      await tester.pumpAndSettle();

      expect(find.text('İkinci Takım'), findsOneWidget);
      expect(find.text('Baş Antrenör'), findsOneWidget);
    });
  });
}
