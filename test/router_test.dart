import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/core/router/screens.dart';
import 'package:roundzero/main.dart';

import 'helpers/fakes.dart';

void main() {
  testWidgets('oturum yokken her adres giriş ekranına döner', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    expect(find.text('Giriş yap'), findsWidgets);

    for (final path in ['/home', '/team', '/onboarding', '/camps/edit']) {
      app.container.read(routerProvider).go(path);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget, reason: path);
    }
  });

  testWidgets('takımsız kullanıcı S05\'e yönlenir ve çıkış yapabilir', (tester) async {
    final app = TestApp(userId: 'u1');
    await app.pump(tester);

    expect(find.text('Hoş geldin Emre'), findsOneWidget);

    // Başka bir adrese gitmeye çalışsa da S05'te kalır.
    app.container.read(routerProvider).go('/home');
    await tester.pumpAndSettle();
    expect(find.text('Hoş geldin Emre'), findsOneWidget);

    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(app.auth.signOutCount, 1);
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
  });

  for (final role in TeamRole.values) {
    testWidgets('${role.label}: yalnız erişebildiği ekranlar açılıyor', (tester) async {
      final app = TestApp(userId: 'u1', memberships: [membership(role)]);
      await app.pump(tester);
      expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);

      for (final screen in screens) {
        app.container.read(routerProvider).go(screen.example);
        await tester.pumpAndSettle();

        final isAuthPage = const {'S02', 'S03', 'S04'}.contains(screen.id);
        final allowed = screen.roles?.contains(role) ?? true;

        if (screen.id == 'S05') {
          expect(find.text('Davet kodun var mı?'), findsOneWidget);
        } else if (isAuthPage || !allowed) {
          // Giriş ekranları ve yetkisiz ekranlar ana sayfaya döner.
          expect(
            find.text('S06 · Yapım aşamasında'),
            findsOneWidget,
            reason: '${screen.id} ${screen.example}',
          );
        } else if (const {'S07', 'S08', 'S09', 'S10', 'S11', 'S12', 'S14', 'S15', 'S16', 'S17', 'S18', 'S19', 'S20', 'S21', 'S22', 'S23', 'S24', 'S25', 'S26', 'S27', 'S28', 'S29', 'S30', 'S31'}
            .contains(screen.id)) {
          expect(
            find.widgetWithText(AppBar, screen.title),
            findsOneWidget,
            reason: '${screen.id} ${screen.example}',
          );
        } else {
          expect(
            find.text('${screen.id} · Yapım aşamasında'),
            findsOneWidget,
            reason: '${screen.id} ${screen.example}',
          );
        }
      }
    });
  }

  testWidgets('alt menü aktif takımdaki role göre kuruluyor', (tester) async {
    // 360 dp genişlikte taşma olmamalı (NFR-02)
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final role in TeamRole.values) {
      final app = TestApp(userId: 'u1', memberships: [membership(role)]);
      await app.pump(tester);

      expect(find.byType(NavigationDestination), findsNWidgets(5));
      for (final tab in role.tabs) {
        final item = find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab.label),
        );
        expect(item, findsOneWidget, reason: '${role.label} → ${tab.label}');
        await tester.tap(item);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      // Sonraki rol için uygulamayı sıfırla.
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('profil yüklenemezse S01 hata verir, "Tekrar dene" düzeltir', (tester) async {
    final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.fighter)]);
    app.profiles.failure = const AppFailure('Profil okunamadı.');
    await app.pump(tester);

    expect(find.text('Profil okunamadı.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);

    app.profiles.failure = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);
  });

  testWidgets('üyelikler yüklenemezse S01 hata verir (S05\'e düşmez), "Tekrar dene" düzeltir', (tester) async {
    final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.fighter)]);
    app.teams.failure = const AppFailure('Bağlantı yok. İnternetini kontrol et.');
    await app.pump(tester);

    expect(find.text('Bağlantı yok. İnternetini kontrol et.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
    expect(find.textContaining('Hoş geldin'), findsNothing);

    app.teams.failure = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);
  });

  testWidgets('yükleme sürerken S01 gösterilir', (tester) async {
    final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.fighter)]);
    addTearDown(app.container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: app.container,
        child: const RoundZeroApp(),
      ),
    );
    // İlk karede veri henüz gelmedi.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('RoundZero'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);
  });

  group('oturum önbelleği', () {
    testWidgets('çıkıp tekrar girişte ağ hatası eski veriyi taşımaz', (tester) async {
      final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.headCoach)]);
      await app.pump(tester);
      expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);

      await app.auth.signOut();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);

      // İkinci girişte üyelik sorgusu başarısız. Eski (çıkıştan önceki) liste
      // kullanılmamalı; kullanıcı S05'e değil "Tekrar dene"ye düşmeli.
      app.teams.failure = const AppFailure('Bağlantı yok. İnternetini kontrol et.');
      await app.auth.signIn(email: 'b@ornek.com', password: '12345678');
      await tester.pumpAndSettle();
      expect(find.text('Tekrar dene'), findsOneWidget);
      expect(find.textContaining('Hoş geldin'), findsNothing);

      app.teams.failure = null;
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);
    });

    testWidgets('çıkıp başka rolle girince menü yeni role göre kurulur', (tester) async {
      final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.headCoach)]);
      await app.pump(tester);
      expect(find.text('Takım'), findsOneWidget); // Baş Antrenör menüsü

      await app.auth.signOut();
      await tester.pumpAndSettle();

      app.teams.memberships = [membership(TeamRole.fighter, team: 't2')];
      await app.auth.signIn(email: 'b@ornek.com', password: '12345678');
      await tester.pumpAndSettle();

      expect(find.text('Kilo'), findsOneWidget); // Dövüşçü menüsü
      expect(find.text('Takım'), findsNothing);
    });

    testWidgets('çıkıp takımsız hesapla girince eski takım görünmez', (tester) async {
      final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.headCoach)]);
      await app.pump(tester);

      await app.auth.signOut();
      await tester.pumpAndSettle();

      app.teams.memberships = [];
      await app.auth.signIn(email: 'b@ornek.com', password: '12345678');
      await tester.pumpAndSettle();

      expect(find.text('Hoş geldin Emre'), findsOneWidget); // S05
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('uygulama öne gelince yenilenir; yenileme başarısızsa oturum kesilmez', (tester) async {
      final app = TestApp(userId: 'u1', memberships: [membership(TeamRole.fighter)]);
      await app.pump(tester);

      Future<void> backgroundAndBack() async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
      }

      final before = app.teams.fetchCount;
      await backgroundAndBack();
      expect(app.teams.fetchCount, greaterThan(before));
      expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);

      // Ağ yokken öne gelme: son bilinen veriyle çalışmaya devam eder.
      app.teams.failure = const AppFailure('Bağlantı yok. İnternetini kontrol et.');
      await backgroundAndBack();
      expect(find.text('S06 · Yapım aşamasında'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
    });
  });

  testWidgets('router\'daki her rota docs/05 erişim tablosunda var, tersi de doğru', (tester) async {
    final app = TestApp();
    addTearDown(app.container.dispose);
    final router = app.container.read(routerProvider);

    // `:id` gibi parametre adları farklı yazılmış olabilir; hepsi `:p` sayılır.
    String normalize(String path) => path
        .split('/')
        .map((part) => part.startsWith(':') ? ':p' : part)
        .join('/');

    final inRouter = {
      for (final path in _allPaths(router.configuration.routes)) normalize(path),
    }..remove('/'); // S01 (açılış) tabloda değil
    final inTable = {for (final s in screens) normalize(s.pattern)};

    expect(
      inRouter.difference(inTable),
      isEmpty,
      reason: 'Router\'da var ama screens.dart erişim tablosunda yok: bu rota her role açık kalır',
    );
    expect(inTable.difference(inRouter), isEmpty, reason: 'Tabloda var ama router\'da yok');
  });
}

/// Router ağacındaki tüm rotaların tam adreslerini üretir.
Iterable<String> _allPaths(List<RouteBase> routes, [String prefix = '']) sync* {
  for (final route in routes) {
    if (route is GoRoute) {
      final full = route.path.startsWith('/') ? route.path : '$prefix/${route.path}';
      yield full;
      yield* _allPaths(route.routes, full);
    } else if (route is StatefulShellRoute) {
      for (final branch in route.branches) {
        yield* _allPaths(branch.routes, prefix);
      }
    } else {
      yield* _allPaths(route.routes, prefix);
    }
  }
}
