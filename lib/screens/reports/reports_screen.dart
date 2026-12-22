import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart';
import '../../providers/active_role_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/camp_provider.dart' show FighterKey;
import '../../providers/fighter_provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import 'report_sections.dart';

/// S32 — Kamp raporu. Takım rolleri dövüşçü ve kamp seçer; dövüşçü yalnız
/// kendi kamplarını görür. Salt okunur, her bölüm ayrı yüklenir.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key, this.fighterId});

  /// Dövüşçü detayından gelindiyse ön seçim.
  final String? fighterId;

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _fighterId;
  String? _campId;

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(activeTeamProvider);
    final role = ref.watch(activeRoleProvider);
    final userId = ref.watch(authUserIdProvider);
    final teamId = team.value?.teamId;

    return Scaffold(
      appBar: AppBar(title: const Text('Raporlar')),
      body: SafeArea(
        child: teamId == null || role == null || userId == null
            ? Center(
                child: team.isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Takım yok.'),
              )
            : role == TeamRole.fighter
            ? _camps(role, (teamId: teamId, fighterId: userId), const [])
            : _forTeam(role, teamId),
      ),
    );
  }

  Widget _forTeam(TeamRole role, String teamId) {
    final provider = teamFightersProvider(teamId);
    return AsyncView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (fighters) {
        if (fighters.isEmpty) {
          return const EmptyState(message: 'Takımda dövüşçü yok.');
        }
        final wanted = _fighterId ?? widget.fighterId;
        final selected = fighters.any((f) => f.userId == wanted)
            ? wanted!
            : fighters.first.userId;
        final picker = DropdownButtonFormField<String>(
          key: ValueKey('fighter-$selected'),
          initialValue: selected,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Dövüşçü'),
          items: [
            for (final f in fighters)
              DropdownMenuItem(value: f.userId, child: Text(f.fullName)),
          ],
          onChanged: (value) => setState(() {
            _fighterId = value;
            _campId = null;
          }),
        );
        return _camps(role, (teamId: teamId, fighterId: selected), [picker]);
      },
    );
  }

  /// [header] kamp seçiminin üstünde kalan alanlardır (dövüşçü seçimi).
  Widget _camps(TeamRole role, FighterKey key, List<Widget> header) {
    const gap = SizedBox(height: 12);
    final provider = reportCampsProvider(key);
    final camps = ref.watch(provider);

    List<Widget> body() {
      final list = camps.value;
      if (list == null) {
        // `AsyncView` kendi listesini kurar; burada zaten listedeyiz.
        return [
          if (camps.hasError) ...[
            Text(
              AppFailure.from(camps.error!).message,
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: () => ref.invalidate(provider),
              child: const Text('Tekrar dene'),
            ),
          ] else
            const Center(child: CircularProgressIndicator()),
        ];
      }
      if (list.isEmpty) {
        return const [EmptyState(message: 'Bu dövüşçünün kampı yok.')];
      }
      final camp = _selectedCamp(list);
      return [
        DropdownButtonFormField<String>(
          key: ValueKey('camp-${camp.id}'),
          initialValue: camp.id,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Kamp'),
          items: [
            for (final c in list)
              DropdownMenuItem(
                value: c.id,
                child: Text(
                  '${c.eventName} · ${campStatusLabels[c.status] ?? c.status}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => setState(() => _campId = value),
        ),
        gap,
        ReportSections(role: role, teamId: key.teamId, camp: camp),
      ];
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(provider);
        invalidateReport(ref, key);
        await ref.read(provider.future).catchError((_) => <FightCamp>[]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          for (final widget in header) ...[widget, gap],
          ...body(),
        ],
      ),
    );
  }

  /// Seçilen kamp; yoksa aktif kamp, o da yoksa en yeni kamp.
  FightCamp _selectedCamp(List<FightCamp> camps) {
    for (final c in camps) {
      if (c.id == _campId) return c;
    }
    for (final c in camps) {
      if (c.status == 'active') return c;
    }
    return camps.first;
  }
}
