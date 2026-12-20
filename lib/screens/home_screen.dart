import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/team_role.dart';
import '../core/router/route_access.dart';
import '../providers/active_role_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/team_provider.dart';
import '../widgets/notification_bell.dart';
import '../widgets/team_switcher.dart';
import 'home/fighter_dashboard.dart';

/// S06 — Ana sayfa. Dövüşçü varyantı kartlarla (`FighterDashboard`) çalışır;
/// diğer rollerin kartları sonraki parçada eklenecek, onlarda şimdilik
/// bildirim zili, takım seçici ve rolün alt menüde olmayan ekranlarına
/// düğmeler var.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(activeRoleProvider);
    final team = ref.watch(activeTeamProvider).value;
    final userId = ref.watch(authUserIdProvider);
    final isFighter = role == TeamRole.fighter;

    // Rakiplere girebilen ama alt menüsünde sekmesi olmayan rol (Baş Antrenör).
    final showOpponents =
        role != null &&
        canAccess(role, AppTab.opponents.path) &&
        !role.tabs.contains(AppTab.opponents);

    // Sağlığa girebilen ama alt menüsünde sekmesi olmayan rol (Baş Antrenör).
    // Dövüşçünün "Sağlığım" düğmesi kendi kart listesindedir.
    final showHealth =
        !isFighter &&
        role != null &&
        canAccess(role, AppTab.health.path) &&
        !role.tabs.contains(AppTab.health);

    // Branş Antrenörü Sağlık'a giremez; bayrakları buradan açar.
    final showFlags = role != null && !canAccess(role, AppTab.health.path);

    return Scaffold(
      appBar: AppBar(
        title: const TeamSwitcher(),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const UserBadge(),
              const Divider(height: 24),
              Expanded(
                child: isFighter && team != null && userId != null
                    ? FighterDashboard(
                        fighter: (teamId: team.teamId, fighterId: userId),
                      )
                    : const Center(child: Text('S06 · Yapım aşamasında')),
              ),
              if (isFighter)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => context.push('/daily'),
                        icon: const Icon(Icons.edit_calendar_outlined),
                        label: const Text('Günlük giriş'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/pain/new'),
                        icon: const Icon(Icons.personal_injury_outlined),
                        label: const Text('Ağrı bildir'),
                      ),
                    ),
                  ],
                ),
              if (showHealth)
                OutlinedButton.icon(
                  onPressed: () => context.go(AppTab.health.path),
                  icon: Icon(AppTab.health.icon),
                  label: Text(AppTab.health.label),
                ),
              if (showFlags)
                OutlinedButton.icon(
                  onPressed: () => context.push('/health/restrictions'),
                  icon: const Icon(Icons.flag_circle_outlined),
                  label: const Text('Kısıtlama bayrakları'),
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
