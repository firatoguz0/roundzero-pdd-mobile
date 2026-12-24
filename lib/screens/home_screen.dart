import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/team_role.dart';
import '../core/router/route_access.dart';
import '../models/team_member.dart';
import '../providers/active_role_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/team_provider.dart';
import '../widgets/notification_bell.dart';
import '../widgets/team_switcher.dart';
import 'home/assistant_coach_dashboard.dart';
import 'home/fighter_dashboard.dart';
import 'home/head_coach_dashboard.dart';
import 'home/physio_dashboard.dart';

/// S06 — Ana sayfa. Her rolün kendi kartları vardır (`FighterDashboard`,
/// `HeadCoachDashboard`, `PhysioDashboard`, `AssistantCoachDashboard`); altta
/// rolün hızlı işlemleri ve alt menüde olmayan ekranlarına düğmeler bulunur.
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
        actions: [
          IconButton(
            tooltip: 'Raporlar',
            icon: const Icon(Icons.assessment_outlined),
            onPressed: () => context.push('/reports'),
          ),
          const NotificationBell(),
        ],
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
                    : role == TeamRole.headCoach && team != null
                    ? HeadCoachDashboard(teamId: team.teamId)
                    : role == TeamRole.physio && team != null
                    ? PhysioDashboard(teamId: team.teamId)
                    : role == TeamRole.assistantCoach && team != null
                    ? AssistantCoachDashboard(teamId: team.teamId)
                    : const Center(child: CircularProgressIndicator()),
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
              if (role == TeamRole.headCoach) ...[
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => context.go('/camps/edit'),
                        icon: const Icon(Icons.add),
                        label: const Text('Kamp aç'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.go('/team/invites'),
                        icon: const Icon(Icons.vpn_key_outlined),
                        label: const Text('Davet kodu'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (showHealth)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go(AppTab.health.path),
                          icon: Icon(AppTab.health.icon),
                          label: Text(AppTab.health.label),
                        ),
                      ),
                    if (showHealth && showOpponents) const SizedBox(width: 12),
                    if (showOpponents)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.go(AppTab.opponents.path),
                          icon: Icon(AppTab.opponents.icon),
                          label: Text(AppTab.opponents.label),
                        ),
                      ),
                  ],
                ),
              ],
              if (role == TeamRole.physio)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            context.push('/health/restrictions/new'),
                        icon: const Icon(Icons.flag_circle_outlined),
                        label: const Text('Bayrak ekle'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.go('/health/injuries/new'),
                        icon: const Icon(Icons.healing),
                        label: const Text('Sakatlık ekle'),
                      ),
                    ),
                  ],
                ),
              if (role == TeamRole.assistantCoach)
                Row(
                  children: [
                    // Oran: uzun etiket 360 dp'de tek satıra sığsın.
                    Expanded(
                      flex: 7,
                      child: team?.discipline == conditioningDiscipline
                          ? FilledButton.icon(
                              onPressed: () => context.push('/training/new'),
                              icon: const Icon(Icons.event_outlined),
                              label: const Text('Antrenman planla'),
                            )
                          : FilledButton.icon(
                              onPressed: () => context.go('/sparring/new'),
                              icon: const Icon(Icons.add),
                              label: const Text('Sparring ekle'),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/health/restrictions'),
                        icon: const Icon(Icons.flag_circle_outlined),
                        label: const Text('Bayraklar'),
                      ),
                    ),
                  ],
                ),
              if (showHealth && role != TeamRole.headCoach)
                OutlinedButton.icon(
                  onPressed: () => context.go(AppTab.health.path),
                  icon: Icon(AppTab.health.icon),
                  label: Text(AppTab.health.label),
                ),
              if (showFlags && role != TeamRole.assistantCoach)
                OutlinedButton.icon(
                  onPressed: () => context.push('/health/restrictions'),
                  icon: const Icon(Icons.flag_circle_outlined),
                  label: const Text('Kısıtlama bayrakları'),
                ),
              if (showOpponents && role != TeamRole.headCoach)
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
