import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/app_router.dart';
import 'package:roundzero/core/router/screens.dart';
import 'package:roundzero/main.dart';
import 'package:roundzero/providers/active_role_provider.dart';

void main() {
  testWidgets('her ekranın rotası açılıyor', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RoundZeroApp(),
      ),
    );

    for (final screen in screens) {
      container.read(routerProvider).go(screen.example);
      await tester.pumpAndSettle();
      expect(
        find.text('${screen.id} · Yapım aşamasında'),
        findsOneWidget,
        reason: screen.example,
      );
    }
  });

  testWidgets('alt menü role göre değişiyor', (tester) async {
    // 360 dp genişlikte taşma olmamalı (NFR-02)
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RoundZeroApp(),
      ),
    );
    container.read(routerProvider).go('/home');
    await tester.pumpAndSettle();

    for (final role in TeamRole.values) {
      container.read(activeRoleProvider.notifier).preview(role);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      for (final tab in role.tabs) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tab.label),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }
  });
}
