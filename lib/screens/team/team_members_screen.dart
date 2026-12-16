import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../models/team_member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';

/// S10 — Takım ve üyeler. Üyeler role göre gruplanır.
///
/// Dövüşçü yalnız ekibi ve kendini görür; bunu veritabanı (RLS) sağlar.
class TeamMembersScreen extends ConsumerWidget {
  const TeamMembersScreen({super.key});

  /// Branş ve telefon; ikisi de yoksa alt satır çizilmez.
  static Widget? _subtitle(TeamMember member) {
    final parts = [
      if (member.discipline != null) disciplineLabels[member.discipline]!,
      ?member.phone,
    ];
    return parts.isEmpty ? null : Text(parts.join(' · '));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final permissions = ref.watch(permissionsProvider).value;
    final canInvite = permissions?.can('invites', 'create') ?? false;
    final canManage = permissions?.can('members', 'update') ?? false;
    final userId = ref.watch(authUserIdProvider);
    final members = ref.watch(teamMembersProvider(team.teamId));

    return Scaffold(
      appBar: AppBar(
        // Alt menüde "Takım" sekmesi olmayan roller ana sayfaya buradan döner.
        leading: team.role.tabs.contains(AppTab.team)
            ? null
            : BackButton(onPressed: () => context.go('/home')),
        title: const Text('Takım ve üyeler'),
        actions: [
          if (canInvite)
            IconButton(
              tooltip: 'Davet kodları',
              icon: const Icon(Icons.person_add_alt),
              onPressed: () => context.go('/team/invites'),
            ),
        ],
      ),
      body: AsyncView<List<TeamMember>>(
        value: members,
        onRetry: () => ref.invalidate(teamMembersProvider(team.teamId)),
        isEmpty: (list) => list.isEmpty,
        emptyMessage: 'Henüz üye yok.',
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(teamMembersProvider(team.teamId).future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final role in TeamRole.values)
                if (list.any((m) => m.role == role)) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Text(
                      role.label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  for (final member in list.where((m) => m.role == role))
                    Card(
                      child: ListTile(
                        minTileHeight: 56,
                        title: Text(
                          member.userId == userId
                              ? '${member.fullName} (sen)'
                              : member.fullName,
                        ),
                        subtitle: _subtitle(member),
                        trailing: canManage
                            ? const Icon(Icons.chevron_right)
                            : null,
                        onTap: canManage
                            ? () => context.go('/team/members/${member.id}')
                            : null,
                      ),
                    ),
                ],
              if (canInvite && list.length <= 1) ...[
                const SizedBox(height: 16),
                const Text(
                  'Henüz başka üye yok. Davet kodu üret.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => context.go('/team/invites'),
                  child: const Text('Davet kodu üret'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
