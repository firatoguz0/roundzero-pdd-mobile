import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart';
import '../../providers/active_role_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import 'report_sections.dart';
import 'download_report_button.dart';

/// S32 — Kamp raporu. Takım rolleri dövüşçü ve kamp seçer; dövüşçü yalnız
/// kendi kamplarını (ayrıldığı takımlar dahil, FR-35) görür. Takımsız kullanıcı
/// S05'ten buraya girer. Salt okunur, her bölüm ayrı yüklenir.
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
    final teamless = ref.watch(membershipsProvider).value?.isEmpty ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(teamless ? 'Geçmiş kayıtlarım' : 'Raporlar')),
      body: SafeArea(
        child: userId != null && (teamless || role == TeamRole.fighter)
            ? _ownCamps(userId, teamId)
            : teamId == null || role == null
            ? const Center(child: CircularProgressIndicator())
            : _forTeam(role, teamId),
      ),
    );
  }

  /// Dövüşçünün kendi kampları, hangi takımda olursa olsun.
  Widget _ownCamps(String userId, String? currentTeamId) => _camps(
    role: TeamRole.fighter,
    provider: ownCampsProvider(userId),
    currentTeamId: currentTeamId,
    emptyMessage: 'Henüz kampın yok.',
  );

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
        return _camps(
          role: role,
          provider: reportCampsProvider((teamId: teamId, fighterId: selected)),
          currentTeamId: teamId,
          emptyMessage: 'Bu dövüşçünün kampı yok.',
          header: [picker],
          fighterName: fighters
              .firstWhere((f) => f.userId == selected)
              .fullName,
        );
      },
    );
  }

  /// [header] kamp seçiminin üstünde kalan alanlardır (dövüşçü seçimi).
  /// [fighterName] yoksa rapor oturum açık dövüşçünündür.
  Widget _camps({
    required TeamRole role,
    required FutureProvider<List<FightCamp>> provider,
    required String? currentTeamId,
    required String emptyMessage,
    List<Widget> header = const [],
    String? fighterName,
  }) {
    const gap = SizedBox(height: 12);
    final camps = ref.watch(provider);
    // Ayrılınan takımın kampında takım adı da yazılır.
    bool other(FightCamp c) => c.teamName != null && c.teamId != currentTeamId;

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
        return [EmptyState(message: emptyMessage)];
      }
      final camp = _selectedCamp(list, currentTeamId);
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
                  [
                    c.eventName,
                    campStatusLabels[c.status] ?? c.status,
                    if (other(c)) c.teamName!,
                  ].join(' · '),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => setState(() => _campId = value),
        ),
        gap,
        DownloadReportButton(
          key: ValueKey('pdf-${camp.id}'),
          role: role,
          teamId: camp.teamId ?? currentTeamId!,
          camp: camp,
          fighterName: fighterName,
        ),
        gap,
        ReportSections(
          role: role,
          // Sorgular kampın kendi takımıyla yapılır.
          teamId: camp.teamId ?? currentTeamId!,
          camp: camp,
          showTeam: other(camp),
        ),
      ];
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(provider);
        invalidateReport(ref);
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

  /// Seçilen kamp; yoksa şu anki takımın aktif kampı, o da yoksa en yeni kamp.
  /// (Ayrılınan takımda aktif kalmış bir kamp öne geçmez.)
  FightCamp _selectedCamp(List<FightCamp> camps, String? currentTeamId) {
    for (final c in camps) {
      if (c.id == _campId) return c;
    }
    for (final c in camps) {
      if (c.status == 'active' &&
          (c.teamId ?? currentTeamId) == currentTeamId) {
        return c;
      }
    }
    return camps.first;
  }
}
