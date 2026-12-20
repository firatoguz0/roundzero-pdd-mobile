import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/screens/home_screen.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';

import 'helpers/fakes.dart';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _type(WidgetTester tester, String label, String text) =>
    tester.enterText(_field(label), text);

Finder _button(String label) => find.widgetWithText(FilledButton, label);

void main() {
  group('S02 giriş', () {
    testWidgets('bozuk e-posta alanın altında hata verir, istek gitmez', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await app.pump(tester);

      await _type(tester, 'E-posta', 'emre');
      await _type(tester, 'Şifre', '12345678');
      await tester.tap(_button('Giriş yap'));
      await tester.pumpAndSettle();

      expect(find.text('Geçerli bir e-posta adresi gir.'), findsOneWidget);
      expect(app.auth.signInCalls, isEmpty);
    });

    testWidgets('yanlış şifrede mesaj çıkar, yazılanlar korunur, buton açılır', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      app.auth.failure = const AppFailure('E-posta veya şifre hatalı.');
      await app.pump(tester);

      await _type(tester, 'E-posta', 'emre@ornek.com');
      await _type(tester, 'Şifre', 'yanlis-sifre');
      await tester.tap(_button('Giriş yap'));
      await tester.pumpAndSettle();

      expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
      final email = tester.widget<TextFormField>(_field('E-posta'));
      expect(email.controller!.text, 'emre@ornek.com');
      expect(tester.widget<FilledButton>(_button('Giriş yap')).onPressed, isNotNull);
    });

    testWidgets('başarılı giriş takımlı kullanıcıyı ana sayfaya götürür', (tester) async {
      useTallScreen(tester);
      final app = TestApp(memberships: [membership(TeamRole.fighter)]);
      await app.pump(tester);

      await _type(tester, 'E-posta', 'emre@ornek.com');
      await _type(tester, 'Şifre', '12345678');
      await tester.tap(_button('Giriş yap'));
      await tester.pumpAndSettle();

      expect(app.auth.signInCalls, ['emre@ornek.com']);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('kayıt ve şifremi unuttum bağlantıları açılır', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await app.pump(tester);

      await tester.tap(find.text('Şifremi unuttum'));
      await tester.pumpAndSettle();
      expect(find.text('Bağlantı gönder'), findsOneWidget);

      app.container.read(routerProvider).go('/login');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Kayıt ol'));
      await tester.pumpAndSettle();
      expect(_field('Ad soyad'), findsOneWidget);
    });
  });

  group('S03 kayıt', () {
    Future<void> openRegister(WidgetTester tester, TestApp app) async {
      await app.pump(tester);
      app.container.read(routerProvider).go('/register');
      await tester.pumpAndSettle();
    }

    Future<void> fillValid(WidgetTester tester) async {
      await _type(tester, 'Ad soyad', 'Emre Kaya');
      await _type(tester, 'E-posta', 'emre@ornek.com');
      await _type(tester, 'Şifre (en az 8, harf ve rakam)', 'kafes2026');
      await _type(tester, 'Şifre (tekrar)', 'kafes2026');
    }

    testWidgets('rıza kutusu işaretsiz gelir', (tester) async {
      useTallScreen(tester);
      await openRegister(tester, TestApp());
      expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isFalse);
    });

    testWidgets('rıza verilmeden kayıt olunmaz', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await openRegister(tester, app);

      await fillValid(tester);
      await tester.tap(_button('Kayıt ol'));
      await tester.pumpAndSettle();

      expect(find.text('Kayıt için açık rıza vermen gerekiyor.'), findsOneWidget);
      expect(app.auth.signUpCalls, isEmpty);
    });

    testWidgets('rıza işaretlenince hata kalkar ve kayıt rolsüz, rızayla gider', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await openRegister(tester, app);

      await fillValid(tester);
      await tester.tap(_button('Kayıt ol'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      expect(find.text('Kayıt için açık rıza vermen gerekiyor.'), findsNothing);

      await tester.tap(_button('Kayıt ol'));
      await tester.pumpAndSettle();

      expect(app.auth.signUpCalls, hasLength(1));
      final call = app.auth.signUpCalls.single;
      expect(call.fullName, 'Emre Kaya');
      expect(call.email, 'emre@ornek.com');
      expect(call.consent, isTrue);
      // Takımsız yeni kullanıcı S05'e yönlenir.
      expect(find.text('Hoş geldin Emre'), findsOneWidget);
    });

    testWidgets('şifre kısaysa veya eşleşmezse istek gitmez', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await openRegister(tester, app);

      await _type(tester, 'Ad soyad', 'Emre Kaya');
      await _type(tester, 'E-posta', 'emre@ornek.com');
      await _type(tester, 'Şifre (en az 8, harf ve rakam)', '1234567');
      await _type(tester, 'Şifre (tekrar)', '7654321');
      await tester.tap(find.byType(CheckboxListTile));
      await tester.tap(_button('Kayıt ol'));
      await tester.pumpAndSettle();

      expect(find.text('Şifre en az 8 karakter olmalı.'), findsOneWidget);
      expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
      expect(app.auth.signUpCalls, isEmpty);
    });

    testWidgets('e-posta onayı açıksa "E-postanı doğrula" gösterilir', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      app.auth.signUpOpensSession = false;
      await openRegister(tester, app);

      await fillValid(tester);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.tap(_button('Kayıt ol'));
      await tester.pumpAndSettle();

      expect(find.text('E-postanı doğrula'), findsOneWidget);
      await tester.tap(_button('Girişe git'));
      await tester.pumpAndSettle();
      expect(_button('Giriş yap'), findsOneWidget);
    });

    testWidgets('sunucu hatası gösterilir ve form korunur', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      app.auth.failure = const AppFailure('Bu e-posta ile zaten bir hesap var. Giriş yapmayı dene.');
      await openRegister(tester, app);

      await fillValid(tester);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.tap(_button('Kayıt ol'));
      await tester.pumpAndSettle();

      expect(find.textContaining('zaten bir hesap var'), findsOneWidget);
      expect(tester.widget<TextFormField>(_field('Ad soyad')).controller!.text, 'Emre Kaya');
      expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isTrue);
    });
  });

  group('S04 şifre sıfırlama', () {
    testWidgets('e-posta gönderilir ve aynı mesaj gösterilir', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await app.pump(tester);
      app.container.read(routerProvider).go('/forgot');
      await tester.pumpAndSettle();

      await _type(tester, 'E-posta', 'emre@ornek.com');
      await tester.tap(_button('Bağlantı gönder'));
      await tester.pumpAndSettle();

      expect(app.auth.resetCalls, ['emre@ornek.com']);
      expect(find.text('E-posta gönderildi'), findsOneWidget);
    });

    testWidgets('bağlantıdan gelince yeni şifre belirlenir', (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await app.pump(tester);
      app.container.read(routerProvider).go('/forgot');
      await tester.pumpAndSettle();

      app.auth.openRecoveryLink();
      await tester.pumpAndSettle();
      expect(find.text('Yeni şifre belirle'), findsOneWidget);

      // Sıfırlama bitmeden başka ekrana geçilemez.
      app.container.read(routerProvider).go('/home');
      await tester.pumpAndSettle();
      expect(find.text('Yeni şifre belirle'), findsOneWidget);

      await _type(tester, 'Yeni şifre (en az 8, harf ve rakam)', 'yeni-sifre-1');
      await _type(tester, 'Yeni şifre (tekrar)', 'yeni-sifre-1');
      await tester.tap(_button('Şifreyi kaydet'));
      await tester.pumpAndSettle();

      expect(app.auth.passwordUpdates, ['yeni-sifre-1']);
      expect(find.text('Hoş geldin Emre'), findsOneWidget); // takımsız → S05
    });
  });
}
