import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/fighter.dart';
import '../../models/fighter_profile.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/opponent_provider.dart' show weightClassesProvider;
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';

/// S14 — Dövüşçü listesi: ada göre arama ve sıklet süzgeci.
class FighterListScreen extends ConsumerWidget {
  const FighterListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();

    return Scaffold(
      appBar: AppBar(title: const Text('Dövüşçüler')),
      // Takım değişince arama ve süzgeç sıfırlanır.
      body: _FighterSearch(key: ValueKey(team.teamId), teamId: team.teamId),
    );
  }
}

class _FighterSearch extends ConsumerStatefulWidget {
  const _FighterSearch({super.key, required this.teamId});

  final String teamId;

  @override
  ConsumerState<_FighterSearch> createState() => _FighterSearchState();
}

class _FighterSearchState extends ConsumerState<_FighterSearch> {
  String _query = '';
  int? _weightClassId;
  int _visible = fighterPageSize;

  @override
  Widget build(BuildContext context) {
    final weightClasses =
        ref.watch(weightClassesProvider).value ?? const <WeightClass>[];
    final fighters = teamFightersProvider(widget.teamId);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              TextField(
                onChanged: (value) => setState(() {
                  _query = value.trim();
                  _visible = fighterPageSize;
                }),
                decoration: const InputDecoration(
                  labelText: 'Ada veya lakaba göre ara',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: _weightClassId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Sıklet'),
                items: [
                  const DropdownMenuItem(child: Text('Tümü')),
                  for (final w in weightClasses)
                    DropdownMenuItem(value: w.id, child: Text(w.name)),
                ],
                onChanged: (value) => setState(() {
                  _weightClassId = value;
                  _visible = fighterPageSize;
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<List<Fighter>>(
            value: ref.watch(fighters),
            onRetry: () => ref.invalidate(fighters),
            isEmpty: (list) => list.isEmpty,
            emptyMessage: 'Takımda dövüşçü yok',
            data: (list) {
              final query = searchKey(_query);
              final found = [
                for (final f in list)
                  if ((_weightClassId == null ||
                          f.profile.weightClassId == _weightClassId) &&
                      (searchKey(f.fullName).contains(query) ||
                          searchKey(f.profile.nickname ?? '').contains(query)))
                    f,
              ];
              if (found.isEmpty) {
                return const EmptyState(message: 'Aramaya uyan dövüşçü yok.');
              }
              return RefreshIndicator(
                onRefresh: () => ref.refresh(fighters.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    for (final fighter in found.take(_visible))
                      Card(
                        child: ListTile(
                          minTileHeight: 56,
                          title: Text(fighter.fullName),
                          subtitle: _subtitle([
                            fighter.profile.nickname,
                            weightClasses
                                .where(
                                  (w) => w.id == fighter.profile.weightClassId,
                                )
                                .firstOrNull
                                ?.name,
                          ]),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              context.push('/fighters/${fighter.userId}'),
                        ),
                      ),
                    if (found.length > _visible)
                      OutlinedButton(
                        onPressed: () =>
                            setState(() => _visible += fighterPageSize),
                        child: const Text('Daha fazla yükle'),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static Widget? _subtitle(List<String?> values) {
    final parts = values.nonNulls;
    return parts.isEmpty ? null : Text(parts.join(' · '));
  }
}
