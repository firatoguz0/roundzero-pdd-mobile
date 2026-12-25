import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/sparring.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/sparring_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/fist_mark.dart';

/// S24'ün gövdesi: partner araması, yoğunluk ve tarih süzgeci, 20'şer yükleme.
/// Kamp detayının "Sparring" sekmesinde de (o dövüşçü, o kampın tarihleri
/// için) kullanılır.
class SparringListView extends ConsumerStatefulWidget {
  const SparringListView({
    super.key,
    required this.teamId,
    required this.role,
    this.fighterId,
    this.within,
    this.readOnly = false,
  });

  final String teamId;
  final TeamRole role;
  final String? fighterId;

  /// Verilirse yalnız bu tarihlerdeki kayıtlar; tarih süzgeci bu aralıkla
  /// sınırlıdır (kamp detayı).
  final DateTimeRange? within;

  /// Biten veya iptal edilen kampta "Sparring ekle" gösterilmez.
  final bool readOnly;

  @override
  ConsumerState<SparringListView> createState() => _SparringListViewState();
}

class _SparringListViewState extends ConsumerState<SparringListView> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _intensity;
  DateTimeRange? _range;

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

  Future<void> _pickRange() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final within = widget.within;
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: within?.start ?? DateTime(today.year - 3),
      lastDate: within?.end ?? DateTime(today.year + 1),
    );
    if (picked != null && mounted) setState(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final fighter = widget.fighterId;
    // Kamp görünümünde süzgeç seçilmemişse kampın tüm tarihleri.
    final dates = _range ?? widget.within;
    final list = sparringListProvider((
      teamId: widget.teamId,
      fighterId: fighter,
      query: _query,
      intensity: _intensity,
      from: dates?.start,
      to: dates?.end,
    ));
    final filtered = _query.isNotEmpty || _intensity != null || _range != null;
    // Dövüşçü yalnız kendini görür; adlara gerek yok.
    final names = widget.role == TeamRole.fighter
        ? const <String, String>{}
        : {
            for (final f
                in ref.watch(teamFightersProvider(widget.teamId)).value ??
                    const [])
              f.userId: f.fullName,
          };
    final canEdit = !widget.readOnly && canEditSparring(widget.role);
    final range = _range;

    return Scaffold(
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push(
                fighter == null
                    ? '/sparring/new'
                    : '/sparring/new?fighter=$fighter',
              ),
              icon: const Icon(Icons.add),
              label: const Text('Sparring ekle'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
                if (fighter != null && names[fighter] != null)
                  Text('Dövüşçü: ${names[fighter]}'),
                TextField(
                  controller: _search,
                  onChanged: _onSearchChanged,
                  decoration: const InputDecoration(
                    labelText: 'Partner ara',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _intensity,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Yoğunluk',
                        ),
                        items: [
                          const DropdownMenuItem(child: Text('Tümü')),
                          for (final e in intensityLabels.entries)
                            DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            ),
                        ],
                        onChanged: (v) => setState(() => _intensity = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickRange,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          range == null
                              ? 'Tarih'
                              : '${range.start.day}.${range.start.month} – '
                                    '${range.end.day}.${range.end.month}',
                        ),
                      ),
                    ),
                    if (range != null)
                      IconButton(
                        tooltip: 'Tarih süzgecini kaldır',
                        onPressed: () => setState(() => _range = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<SparringPage>(
              value: ref.watch(list),
              onRetry: () => ref.invalidate(list),
              data: (page) {
                if (page.items.isEmpty) {
                  return filtered
                      ? const EmptyState(message: 'Aramaya uyan kayıt yok.')
                      : EmptyState(
                          art: const FistMark(height: 130),
                          message: 'Sparring kaydı yok',
                          hint: canEdit ? 'İlk kaydı ekleyerek başla.' : null,
                        );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(list.future),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    children: [
                      for (final s in page.items)
                        Card(
                          child: ListTile(
                            minTileHeight: 56,
                            title: Text(s.partnerName),
                            subtitle: Text(
                              [
                                formatDate(s.date),
                                intensityLabels[s.intensity] ?? s.intensity,
                                '${s.rounds.length} raunt',
                                if (s.rounds.isNotEmpty)
                                  'fark ${signed(strikeDiff(s.rounds))}',
                                ?names[s.fighterId],
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/sparring/${s.id}'),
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
