// docs/01 örnek senaryosu: gerçek uygulama, gerçek Supabase projesi.
//
// Dört geçici hesap ve bir takım açar, sonunda uygulamanın kendi ekranlarıyla
// siler. Test yarıda kalırsa tearDownAll kalan hesapları siler. Uygulama
// çökerse aynı E2E_RUN / E2E_PASS değerleri ve E2E_CLEANUP=true ile yeniden
// çalıştırılır; o zaman yalnız temizlik yapar.
//
// flutter test integration_test/scenario_test.dart -d <cihaz>
//   --dart-define-from-file=env.json
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/main.dart' as app;
import 'package:roundzero/models/fight_camp.dart' show formatDate;
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/providers/sparring_provider.dart';
import 'package:roundzero/providers/team_provider.dart';
import 'package:roundzero/services/secure_session_storage.dart';
import 'package:roundzero/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _runDefine = String.fromEnvironment('E2E_RUN');
const _passDefine = String.fromEnvironment('E2E_PASS');
const _cleanupOnly = bool.fromEnvironment('E2E_CLEANUP');

const _diagnosis = 'Menisküs zorlanması';
const _event = 'E2E Fight Night';
const _opponent = 'Rakip Test';

/// Test sırasında açılan hesap.
class _Account {
  _Account(this.name, String key, String run, this.password)
    : email = 'e2e-$key-$run@example.com';

  final String name;
  final String email;
  String password;
  bool open = false;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final random = Random.secure();
  String token(int length) => List.generate(
    length,
    (_) => 'abcdefghjkmnpqrstuvwxyz'[random.nextInt(23)],
  ).join();
  final run = _runDefine.isEmpty ? token(8) : _runDefine;
  final pass = _passDefine.isEmpty ? '${token(16)}7' : _passDefine;

  final team = 'E2E Takım $run';
  final murat = _Account('Murat Test', 'murat', run, pass);
  final ece = _Account('Ece Test', 'ece', run, pass);
  final deniz = _Account('Deniz Test', 'deniz', run, pass);
  final emre = _Account('Emre Test', 'emre', run, pass);

  // Tek Baş Antrenör, takımda başkası varken silinemez: Murat en son.
  final accounts = [emre, deniz, ece, murat];

  tearDownAll(() async {
    if (_cleanupOnly) await SupabaseService.initialize();
    for (final account in accounts) {
      if (!account.open && !_cleanupOnly) continue;
      await _deleteDirectly(account, pass);
    }
  });

  if (_cleanupOnly) {
    test('yalnız temizlik', () {});
    return;
  }

  testWidgets('docs/01 örnek senaryosu', (tester) async {
    // Emülatörde açık kalan oturum yalnız bu cihazdan silinir; sunucudaki
    // oturumlara dokunulmaz.
    await const SecureSessionStorage().removePersistedSession();
    await app.main();
    final t = _Robot(tester);
    await t.see(find.text('Zaten hesabım var').or(find.text('Kayıt ol')));

    t.log('1-3: kayıt, takım, davet kodları');
    await t.register(murat);
    await t.enter('Yeni takımın adı', team);
    await t.tap(find.text('Yeni takım kur'));
    await t.seeHome();

    final codes = <String, String>{};
    for (final role in ['Branş Antrenörü', 'Fizyoterapist', 'Dövüşçü']) {
      await t.go('/team/invites');
      await t.choose('Rol', role);
      await t.tapButton('Kod üret');
      final card = find.ancestor(
        of: find.textContaining('$role · 0/'),
        matching: find.byType(Card),
      );
      await t.see(card);
      codes[role] = tester
          .widget<SelectableText>(
            find.descendant(of: card, matching: find.byType(SelectableText)),
          )
          .data!;
      await t.go('/home');
    }
    await t.signOut();

    for (final (account, role) in [
      (ece, 'Branş Antrenörü'),
      (deniz, 'Fizyoterapist'),
      (emre, 'Dövüşçü'),
    ]) {
      await t.register(account);
      await t.enter('Davet kodu', codes[role]!);
      await t.tapButton('Takıma katıl');
      await t.seeHome();
      // Rol koddan gelir.
      await t.go('/team');
      await t.see(find.text('${account.name} (sen)'));
      await t.see(find.text(role));
      expect(t.container.read(activeTeamProvider).value!.role.label, role);
      await t.signOut();
    }

    t.log('4: branş, rakip, maç ve 8 haftalık kamp');
    await t.signIn(murat);
    await t.go('/team');
    await t.tap(find.text(ece.name));
    await t.choose('Branş', 'Güreş');
    await t.tapButton('Kaydet');
    await t.see(find.text('Güreş'));

    await t.go('/opponents/new');
    await t.enter('Ad soyad', _opponent);
    await t.tapButton('Kaydet');
    await t.see(find.byType(SnackBar));
    await t.go('/opponents');
    await t.see(find.text(_opponent));

    final today = DateUtils.dateOnly(DateTime.now());
    DateTime day(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    await t.go('/camps/edit');
    await t.choose('Dövüşçü', emre.name);
    await t.choose('Rakip', _opponent);
    await t.enter('Organizasyon adı', _event);
    await t.pickDate(find.textContaining('Maç tarihi:'), day(56));
    await t.pickDate(find.textContaining('Bitiş (tartı günü):'), day(55));
    await t.choose('Sıklet', 'Lightweight (70.3 kg)');
    await t.enter('Başlangıç kilosu (kg)', '77');
    await t.tapButton('Kampı aç');
    await t.see(find.text('Kamp açıldı'));
    await t.openCamp();
    await t.see(find.text('Maça 56 gün'));
    await t.see(find.text('77 kg'));
    await t.see(find.text('70.3 kg'));
    await t.signOut();

    t.log('5-6: tartı, günlük durum, ağrı bildirimi');
    await t.signIn(emre);
    await t.see(find.text('MAÇA 56 GÜN'));
    // Seçili yorgunluğa yeniden dokunmak seçimi kaldırır; akşam başka değer.
    for (final (period, kg, fatigue) in [
      ('Sabah', '76,8', '2'),
      ('Akşam', '77,4', '3'),
    ]) {
      await t.go('/daily');
      await t.tap(find.text(period));
      await t.enter('Kilo (kg)', kg);
      await t.enter('Uyku (saat)', '7,5');
      await t.tap(find.text(fatigue));
      await t.tapButton('Kaydet');
      await t.seeHome();
    }
    await t.see(find.textContaining('76.8'));
    await t.go('/pain/new');
    await t.tap(find.text('Diz'));
    await t.tap(find.text('6'));
    await t.enter('Not (isteğe bağlı)', 'Sol diz');
    await t.tapButton('Gönder');
    await t.seeHome();
    await t.signOut();

    t.log('6-7: bildirimler, sakatlık ve "Sparring Yasak"');
    await t.signIn(murat);
    await t.go('/notifications');
    await t.see(find.text('Yeni ağrı bildirimi'));
    await t.signOut();

    await t.signIn(deniz);
    await t.go('/notifications');
    await t.see(find.text('Yeni ağrı bildirimi'));
    await t.go('/health/injuries/new');
    await t.choose('Dövüşçü', emre.name);
    await t.tap(find.text('Diz'));
    await t.tap(find.text('3'));
    await t.enter('Teşhis notu (isteğe bağlı)', _diagnosis);
    await t.tapButton('Kaydet');
    await t.see(find.text('Güncelleme ekle'));
    await t.see(find.textContaining(_diagnosis));
    // Zaman ileri alınamadığı için bayrak iki hafta önce başlamış girilir.
    await t.addFlag('Sparring Yasak', emre, from: day(-14));
    await t.signOut();

    t.log('8: Ece bayrağı görür, teşhisi görmez; sparring reddedilir');
    await t.signIn(ece);
    await t.go('/health/restrictions');
    await t.see(find.textContaining('Sparring Yasak'));
    expect(find.textContaining(_diagnosis), findsNothing);
    final client = const SupabaseService().client;
    expect(await client.from('injuries').select(), isEmpty);
    expect(await client.from('pain_reports').select(), isEmpty);

    await t.go('/sparring/new');
    await t.choose('Dövüşçü', emre.name);
    await t.see(find.text('Dövüşçüde sparring yasağı var'));
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Kaydet'))
          .onPressed,
      isNull,
    );
    // Düğme aşılsa da sunucu reddeder (BR-08).
    final membership = await client
        .from('team_members')
        .select('team_id, user_id, roles!inner(code)')
        .eq('roles.code', 'fighter')
        .single();
    await expectLater(
      t.container
          .read(sparringActionsProvider)
          .create(
            SparringPlan(
              teamId: membership['team_id'] as String,
              fighterId: membership['user_id'] as String,
              date: today,
              partnerName: 'Partner Test',
              intensity: 'light',
            ),
          ),
      throwsA(isA<AppFailure>()),
    );
    expect(await client.from('sparring_sessions').select(), isEmpty);
    await t.signOut();

    t.log('9: bayrak "Hafif Temas"a çekilir');
    await t.signIn(deniz);
    await t.go('/health/restrictions');
    await t.pickDate(find.text('Bitir'), day(-1));
    await t.see(find.text('Biten bayraklar'));
    await t.addFlag('Hafif Temas', emre);
    await t.signOut();

    t.log('9-10: hafif sparring açılır, raunt analizi yazılır');
    await t.signIn(ece);
    await t.go('/sparring/new');
    await t.choose('Dövüşçü', emre.name);
    await t.see(find.text('Hafif temas: yalnız hafif sparring'));
    await t.enter('Partner', 'Partner Test');
    await t.tapButton('Kaydet');
    await t.see(find.text('Raunt ekle'));

    await t.openCamp(tab: 'Analiz');
    await t.enter('Özet', 'Uzun mesafede etkili');
    await t.enter('Eğilimleri', 'İlk dakikada takedown dener');
    await t.tapButton('Kaydet');
    await t.see(find.text('Taslak'));
    await t.signOut();

    await t.signIn(emre);
    await t.openCamp(tab: 'Analiz');
    await t.see(find.text('Henüz analiz yok.')); // taslak görünmez
    await t.signOut();

    await t.signIn(murat);
    await t.openCamp(tab: 'Analiz');
    await t.see(find.text('Uzun mesafede etkili')); // Ece'nin yazdığı
    await t.enter('Bu raundun planı', 'Mesafeyi koru, kafese yaslanma');
    await t.tap(find.text('Yayınla'));
    await t.tapButton('Yayınla');
    await t.see(find.text('Yayınlandı'));
    await t.signOut();

    await t.signIn(emre);
    await t.openCamp(tab: 'Analiz');
    await t.see(find.text('İlk dakikada takedown dener'));
    await t.see(find.text('Mesafeyi koru, kafese yaslanma'));
    await t.signOut();

    // Maç ileride olduğundan sonuç girilemez (BR-18); sonuç girmeyi SEC-31,
    // SEC-48 ve camp_detail_test dener. Burada kamp iptalle kapanır.
    t.log('11: maç gününden önce sonuç düğmesi yok, kamp iptal edilir');
    await t.signIn(murat);
    await t.openCamp();
    await t.see(find.text('Kampı iptal et'));
    await t.gone(find.text('Sonuç gir'));
    await t.tap(find.text('Kampı iptal et'));
    await t.tapButton('İptal et');
    await t.see(find.text('İptal'));
    await t.signOut();

    t.log('FR-03: şifre değişir, eskisi geçmez, yenisi geçer');
    await t.signIn(emre);
    await t.see(find.text('Şu an kampın yok'));
    await t.go('/settings/password');
    final old = emre.password;
    final next = '${token(16)}8';
    await t.enter('Mevcut şifre', old);
    await t.enter('Yeni şifre (en az 8, harf ve rakam)', next);
    await t.enter('Yeni şifre (tekrar)', next);
    // Yarıda kalırsa temizlik iki şifreyi de dener.
    emre.password = next;
    await t.tapButton('Şifreyi değiştir');
    await t.see(find.textContaining('Şifren değişti'));
    await t.signOut();
    await t.trySignIn(emre.email, old);
    await t.see(find.text('E-posta veya şifre hatalı.'));
    await t.signIn(emre);

    t.log('hesaplar uygulamadan silinir');
    await t.deleteAccount(emre);
    for (final account in [deniz, ece]) {
      await t.signIn(account);
      await t.deleteAccount(account);
    }
    await t.signIn(murat);
    await t.go('/settings');
    await t.tap(find.text('$team takımından ayrıl'));
    // Takımda kimse kalmadı: takım ve kayıtları kalıcı silinir.
    await t.see(find.textContaining('kalıcı olarak silinecek'));
    await t.tapButton('Takımı sil');
    await t.see(find.text('Yeni takım kur'));
    await t.deleteAccount(murat);

    for (final account in accounts) {
      await t.trySignIn(account.email, account.password);
      await t.see(find.text('E-posta veya şifre hatalı.'));
    }
    t.log('BİTTİ: 4 hesap ve takım silindi');
  }, timeout: const Timeout(Duration(minutes: 15)));
}

/// Uygulama ekranı kullanılamadığında hesabı doğrudan siler.
Future<void> _deleteDirectly(_Account account, String firstPassword) async {
  final client = Supabase.instance.client;
  for (final password in {account.password, firstPassword}) {
    try {
      await client.auth.signInWithPassword(
        email: account.email,
        password: password,
      );
      await client.functions.invoke('delete-account');
      account.open = false;
      debugPrint('E2E temizlik: ${account.name} silindi');
      break;
    } catch (error) {
      debugPrint('E2E temizlik: ${account.name} silinemedi: $error');
    }
  }
  await const SecureSessionStorage().removePersistedSession();
}

extension on Finder {
  Finder or(Finder other) => find.byWidgetPredicate(
    (w) =>
        evaluate().any((e) => e.widget == w) ||
        other.evaluate().any((e) => e.widget == w),
  );
}

/// Ekrandaki işlemleri yapar; her adımda aranan şeyin gelmesini bekler.
class _Robot {
  _Robot(this.tester);

  final WidgetTester tester;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(app.RoundZeroApp)));

  void log(String message) => debugPrint('E2E: $message');

  Future<void> _wait(bool Function() done, String what) async {
    final end = DateTime.now().add(const Duration(seconds: 25));
    while (!done()) {
      if (DateTime.now().isAfter(end)) {
        final texts = find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data)
            .nonNulls
            .take(60);
        fail('Beklenen gelmedi: $what\nEkranda: ${texts.join(' | ')}');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Uzun listelerde ekran dışındaki satırlar kurulmaz; gerekirse kaydırılır.
  Future<void> see(Finder finder) async {
    var tries = 0;
    await _wait(() {
      if (finder.evaluate().isNotEmpty) return true;
      if (++tries % 15 == 0) {
        for (final s in find.byType(Scrollable).evaluate()) {
          final position =
              ((s as StatefulElement).state as ScrollableState).position;
          if (position.axis != Axis.vertical ||
              !position.hasContentDimensions) {
            continue;
          }
          final next = position.pixels + position.viewportDimension * 0.7;
          position.jumpTo(
            position.pixels >= position.maxScrollExtent
                ? 0
                : min(next, position.maxScrollExtent),
          );
        }
      }
      return false;
    }, finder.describeMatch(Plurality.one));
  }

  Future<void> gone(Finder finder) => _wait(
    () => finder.evaluate().isEmpty,
    'kaybolmalı: ${finder.describeMatch(Plurality.one)}',
  );

  Future<void> _settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder finder) async {
    await see(finder);
    await tester.ensureVisible(finder.last);
    await _settle();
    await _wait(
      () => finder.hitTestable().evaluate().isNotEmpty,
      'dokunulabilir olmalı: ${finder.describeMatch(Plurality.one)}',
    );
    await tester.tap(finder.hitTestable().last);
    await _settle();
  }

  Future<void> tapButton(String label) =>
      tap(find.widgetWithText(FilledButton, label));

  Future<void> enter(String label, String value) async {
    final field = find.widgetWithText(TextField, label);
    await see(field);
    await tester.ensureVisible(field.last);
    await _settle();
    await tester.enterText(field.last, value);
    // Klavye kapanmazsa sayfa kayar ve sonraki dokunuş yanına gelir.
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle();
  }

  Future<void> choose(String label, String option) async {
    await tap(
      find.byWidgetPredicate(
        (w) => w is InputDecorator && w.decoration.labelText == label,
      ),
    );
    await tap(find.text(option));
    await _settle();
  }

  Future<void> pickDate(Finder button, DateTime date) async {
    await tap(button);
    await tap(find.byTooltip('Switch to input'));
    final field = find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    );
    await see(field);
    String two(int n) => '$n'.padLeft(2, '0');
    await tester.enterText(
      field,
      '${two(date.month)}/${two(date.day)}/${date.year}',
    );
    await _settle();
    await tap(find.text('OK'));
    await gone(find.byType(DatePickerDialog));
  }

  Future<void> go(String path) async {
    container.read(routerProvider).go(path);
    await _settle();
  }

  Future<void> seeHome() async {
    await see(find.byType(NavigationBar));
    await _settle();
  }

  Future<void> openCamp({String? tab}) async {
    await go('/camps');
    await tap(find.textContaining(_event));
    await see(find.text('Kamp detayı'));
    if (tab != null) await tap(find.widgetWithText(Tab, tab));
  }

  Future<void> addFlag(String level, _Account fighter, {DateTime? from}) async {
    await go('/health/restrictions/new');
    await choose('Dövüşçü', fighter.name);
    await tap(find.text(level));
    if (from != null) {
      await pickDate(find.textContaining('Başlangıç:'), from);
      await see(find.text('Başlangıç: ${formatDate(from)}'));
    }
    await tapButton('Kaydet');
    await see(find.text('${fighter.name} · $level'));
  }

  Future<void> register(_Account account) async {
    await go('/register');
    await enter('Ad soyad', account.name);
    await enter('E-posta', account.email);
    await enter('Şifre (en az 8, harf ve rakam)', account.password);
    await enter('Şifre (tekrar)', account.password);
    await tap(find.byType(Checkbox));
    account.open = true;
    await tapButton('Kayıt ol');
    await see(find.text('Davet kodun var mı?'));
  }

  Future<void> trySignIn(String email, String password) async {
    await go('/login');
    await enter('E-posta', email);
    await enter('Şifre', password);
    await tapButton('Giriş yap');
  }

  Future<void> signIn(_Account account) async {
    await trySignIn(account.email, account.password);
    await _wait(
      () =>
          find.byType(NavigationBar).evaluate().isNotEmpty ||
          find.text('Davet kodun var mı?').evaluate().isNotEmpty,
      '${account.name} girişi',
    );
  }

  Future<void> signOut() async {
    await go('/settings');
    await tap(find.text('Çıkış yap'));
    await see(find.widgetWithText(FilledButton, 'Giriş yap'));
  }

  Future<void> deleteAccount(_Account account) async {
    await go('/settings');
    await tap(find.text('Hesabı sil'));
    await tapButton('Devam');
    await tapButton('Hesabımı sil');
    await see(find.widgetWithText(FilledButton, 'Giriş yap'));
    account.open = false;
  }
}
