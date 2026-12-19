import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/team_role.dart';
import '../core/router/route_access.dart';
import '../providers/active_role_provider.dart';
import '../widgets/team_switcher.dart';

/// S06 — Ana sayfa. Şimdilik takım seçici, Baş Antrenörün "Rakipler" ve
/// dövüşçünün "Günlük giriş" düğmesi var; rol ana sayfaları (dashboard-reporting adımı) sonra eklenecek.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(activeRoleProvider);
    // Rakiplere girebilen ama alt menüsünde sekmesi olmayan rol (Baş Antrenör).
    final showOpponents =
        role != null &&
        canAccess(role, AppTab.opponents.path) &&
        !role.tabs.contains(AppTab.opponents);

    // Sağlığa girebilen ama alt menüsünde sekmesi olmayan roller (Baş Antrenör, dövüşçü).
    final showHealth =
        role != null &&
        canAccess(role, AppTab.health.path) &&
        !role.tabs.contains(AppTab.health);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TeamSwitcher(),
              const Expanded(
                child: Center(child: Text('S06 · Yapım aşamasında')),
              ),
              if (role == TeamRole.fighter)
                FilledButton.icon(
                  onPressed: () => context.push('/daily'),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: const Text('Günlük giriş'),
                ),
              if (role == TeamRole.fighter)
                OutlinedButton.icon(
                  onPressed: () => context.push('/pain/new'),
                  icon: const Icon(Icons.personal_injury_outlined),
                  label: const Text('Ağrı bildir'),
                ),
              if (showHealth)
                OutlinedButton.icon(
                  onPressed: () => context.go(AppTab.health.path),
                  icon: Icon(AppTab.health.icon),
                  label: Text(
                    role == TeamRole.fighter ? 'Sağlığım' : AppTab.health.label,
                  ),
                ),
              if (showOpponents)
                OutlinedButton.icon(
                  onPressed: () => context.go(AppTab.opponents.path),
                  icon: Icon(AppTab.opponents.icon),
                  label: Text(AppTab.opponents.label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
