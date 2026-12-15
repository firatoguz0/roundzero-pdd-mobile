import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/active_role_provider.dart';

/// Alt menülü çatı. Gösterilen sekmeler aktif role göre değişir.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(activeRoleProvider);
    // Yönlendirme rolsüz kullanıcıyı buraya almaz; yine de menüsüz çizilir.
    if (role == null) return Scaffold(body: shell);

    final tabs = role.tabs;
    final selected = tabs.indexWhere((tab) => tab.branch == shell.currentIndex);

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        // Menüde olmayan bir sayfadaysak (ör. Raporlar) ilk sekme işaretli kalır.
        selectedIndex: selected < 0 ? 0 : selected,
        onDestinationSelected: (i) => shell.goBranch(
          tabs[i].branch,
          initialLocation: tabs[i].branch == shell.currentIndex,
        ),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}
