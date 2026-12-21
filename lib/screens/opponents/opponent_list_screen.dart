import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../models/fighter_profile.dart';
import '../../providers/opponent_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';

/// S29 — Rakip listesi: ada göre arama, sıklet ve duruş süzgeci.
class OpponentListScreen extends ConsumerWidget {
  const OpponentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final canCreate =
        ref.watch(permissionsProvider).value?.can('opponents', 'create') ??
        false;

    return Scaffold(
      appBar: AppBar(
        // Alt menüde "Rakipler" sekmesi olmayan rol ana sayfaya buradan döner.
        leading: team.role.tabs.contains(AppTab.opponents)
            ? null
            : BackButton(onPressed: () => context.go('/home')),
        title: const Text('Rakipler'),
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.go('/opponents/new'),
              icon: const Icon(Icons.add),
              label: const Text('Rakip ekle'),
            )
          : null,
      // Takım değişince arama ve süzgeç sıfırlanır.
      body: _OpponentSearch(
        key: ValueKey(team.teamId),
        teamId: team.teamId,
        canCreate: canCreate,
      ),
    );
  }
}

class _OpponentSearch extends ConsumerStatefulWidget {
  const _OpponentSearch({
    super.key,
    required this.teamId,
    required this.canCreate,
  });

  final String teamId;
  final bool canCreate;

  @override
  ConsumerState<_OpponentSearch> createState() => _OpponentSearchState();
}

class _OpponentSearchState extends ConsumerState<_OpponentSearch> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  int? _weightClassId;
  String? _stance;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Her tuşta değil, yazma kısa süre durunca arar.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final filter = (
      teamId: widget.teamId,
      query: _query,
      weightClassId: _weightClassId,
      stance: _stance,
    );
    final filtered =
        _query.isNotEmpty || _weightClassId != null || _stance != null;
    final weightClasses =
        ref.watch(weightClassesProvider).value ?? const <WeightClass>[];
    final list = opponentListProvider(filter);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _search,
                onChanged: _onSearchChanged,
                decoration: const InputDecoration(
                  labelText: 'Ada göre ara',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: _weightClassId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Sıklet'),
                      items: [
                        const DropdownMenuItem(child: Text('Tümü')),
                        for (final w in weightClasses)
                          DropdownMenuItem(value: w.id, child: Text(w.name)),
                      ],
                      onChanged: (v) => setState(() => _weightClassId = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _stance,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Duruş'),
                      items: [
                        const DropdownMenuItem(child: Text('Tümü')),
                        for (final e in stanceLabels.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      onChanged: (v) => setState(() => _stance = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<OpponentPage>(
            value: ref.watch(list),
            onRetry: () => ref.invalidate(list),
            data: (page) {
              if (page.items.isEmpty) {
                return filtered
                    ? const EmptyState(message: 'Aramaya uyan rakip yok.')
                    : EmptyState(
                        message: 'Rakip eklenmemiş',
                        onAdd: widget.canCreate
                            ? () => context.go('/opponents/new')
                            : null,
                      );
              }
              return RefreshIndicator(
                onRefresh: () => ref.refresh(list.future),
                child: ListView(
                  // Alttaki boşluk: "Rakip ekle" düğmesi son kartı örtmesin.
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: [
                    for (final opponent in page.items)
                      Card(
                        child: ListTile(
                          minTileHeight: 56,
                          title: Text(opponent.fullName),
                          subtitle: _subtitle([
                            weightClasses
                                .where((w) => w.id == opponent.weightClassId)
                                .firstOrNull
                                ?.name,
                            stanceLabels[opponent.stance],
                            opponent.record,
                          ]),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/opponents/${opponent.id}'),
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
                          page.loadingMore ? 'Yükleniyor…' : 'Daha fazla yükle',
                        ),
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
