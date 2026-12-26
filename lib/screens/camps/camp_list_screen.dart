import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/router/back_navigation.dart';
import '../../models/fight_camp.dart';
import '../../providers/camp_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';

/// S16 — Dövüş kampı listesi, durum süzgeciyle.
class CampListScreen extends ConsumerStatefulWidget {
  const CampListScreen({super.key});

  @override
  ConsumerState<CampListScreen> createState() => _CampListScreenState();
}

class _CampListScreenState extends ConsumerState<CampListScreen> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final canCreate =
        ref.watch(permissionsProvider).value?.can('camps', 'create') ?? false;
    final list = campListProvider((teamId: team.teamId, status: _status));
    // Dövüşçü yalnız kendi kamplarını görür; adını tekrar yazmaya gerek yok.
    final showNames = team.role != TeamRole.fighter;
    final names = {
      if (showNames)
        for (final f
            in ref.watch(teamFightersProvider(team.teamId)).value ?? const [])
          f.userId: f.fullName,
    };

    return Scaffold(
      appBar: AppBar(
        leading: tabLeading(context, team.role, AppTab.camps),
        title: const Text('Dövüş kampları'),
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push('/camps/edit'),
              icon: const Icon(Icons.add),
              label: const Text('Kamp aç'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: DropdownButtonFormField<String?>(
              initialValue: _status,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Durum'),
              items: [
                const DropdownMenuItem(child: Text('Tümü')),
                for (final e in campStatusLabels.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (value) => setState(() => _status = value),
            ),
          ),
          Expanded(
            child: AsyncView<CampPage>(
              value: ref.watch(list),
              onRetry: () => ref.invalidate(list),
              data: (page) {
                if (page.items.isEmpty) {
                  return const EmptyState(message: 'Kamp yok');
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(list.future),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    children: [
                      for (final camp in page.items)
                        Card(
                          child: ListTile(
                            minTileHeight: 56,
                            title: Text(
                              showNames
                                  ? '${names[camp.fighterId] ?? 'Ayrılmış dövüşçü'}'
                                        ' · ${camp.eventName}'
                                  : camp.eventName,
                            ),
                            subtitle: Text(
                              [
                                if (camp.opponentName != null)
                                  'vs. ${camp.opponentName}',
                                formatDate(camp.fightDate),
                                campStatusLabels[camp.status] ?? camp.status,
                                ?camp.resultText,
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/camps/${camp.id}'),
                          ),
                        ),
                      if (page.moreError != null)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            page.moreError!,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      if (page.hasMore)
                        OutlinedButton(
                          onPressed: page.loadingMore
                              ? null
                              : () => ref.read(list.notifier).loadMore(),
                          child: Text(
                            page.loadingMore
                                ? 'Yükleniyor…'
                                : 'Daha fazla yükle',
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
