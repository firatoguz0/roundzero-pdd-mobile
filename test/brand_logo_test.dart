import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/core/theme/app_theme.dart';
import 'package:roundzero/main.dart';
import 'package:roundzero/providers/theme_provider.dart';
import 'package:roundzero/widgets/brand_logo.dart';

import 'helpers/fakes.dart';

/// "Round" yazısının rengi.
Color? _roundColor(WidgetTester tester) =>
    tester.widget<Text>(find.text('RoundZero')).style!.color;

/// "Zero" yazısının rengi.
Color? _zeroColor(WidgetTester tester) {
  final span = tester.widget<Text>(find.text('RoundZero')).textSpan!;
  return ((span as TextSpan).children!.single as TextSpan).style!.color;
}

/// Uygulamayı açar ama yüklemenin bitmesini beklemez (S01 görünür).
Future<TestApp> _pumpSplash(WidgetTester tester) async {
  final app = TestApp(
    userId: 'u1',
    memberships: [membership(TeamRole.fighter)],
  );
  addTearDown(app.container.dispose);
  await app.container.read(themeModeProvider.notifier).select(ThemeMode.light);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: app.container,
      child: const RoundZeroApp(),
    ),
  );
  return app;
}

void main() {
  testWidgets('girişte başlığın yerinde logo ve ad vardır', (tester) async {
    useTallScreen(tester);
    await TestApp().pump(tester);

    expect(find.byType(ZeroMark), findsOneWidget);
    expect(_roundColor(tester), Colors.white);
    expect(_zeroColor(tester), AppColors.accent);
    // "Giriş yap" yalnız düğmede yazar.
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('açık temada "Round" koyu, "Zero" kırmızıdır', (tester) async {
    useTallScreen(tester);
    final app = TestApp();
    await app.pump(tester);
    await app.container
        .read(themeModeProvider.notifier)
        .select(ThemeMode.light);
    await tester.pumpAndSettle();

    expect(_roundColor(tester), AppColors.background);
    expect(_zeroColor(tester), AppColors.accent);
  });

  testWidgets('kayıtta küçük logo ve "Kayıt ol" başlığı vardır', (
    tester,
  ) async {
    useTallScreen(tester);
    final app = TestApp();
    await app.pump(tester);
    app.container.read(routerProvider).go('/register');
    await tester.pumpAndSettle();

    expect(find.byType(BrandHeaderSmall), findsOneWidget);
    expect(find.text('Kayıt ol'), findsWidgets);
  });

  testWidgets('açılış, açık tema seçiliyken de koyudur ve logo ortadadır', (
    tester,
  ) async {
    await _pumpSplash(tester);

    final context = tester.element(find.byType(ZeroMark));
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.background);
    expect(_roundColor(tester), Colors.white);
    expect(
      tester.getCenter(find.byType(ZeroMark)),
      tester.getCenter(find.byType(RoundZeroApp)),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('açılış, yan çevrilmiş küçük telefona sığar', (tester) async {
    tester.view.physicalSize = const Size(640, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpSplash(tester);

    // Taşma olsaydı test hata verirdi.
    expect(find.byType(ZeroMark), findsOneWidget);
  });
}
