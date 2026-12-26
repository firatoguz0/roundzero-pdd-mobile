import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/route_access.dart';
import '../../models/fight_camp.dart';
import '../../providers/camp_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/opponent_provider.dart' show weightClassesProvider;
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/kg_dialog.dart';
import '../../widgets/status_tag.dart';
import '../health/camp_health_view.dart';
import '../opponents/analysis_view.dart';
import '../sparring/sparring_list_view.dart';
import '../training/training_week_view.dart';
import '../weight/weight_view.dart';

/// S17 — Kamp detayı: maç bilgisi, gün sayacı ve role göre sekmeler.
class CampDetailScreen extends ConsumerWidget {
  const CampDetailScreen({super.key, required this.campId});

  final String campId;

  /// Sekme → sekmeyi görebilen roller (docs/05 ekran tablosu).
  static const _sections = <String, Set<TeamRole>>{
    'Kilo': {TeamRole.headCoach, TeamRole.physio, TeamRole.fighter},
    'Antrenman': {...TeamRole.values},
    'Sparring': {TeamRole.headCoach, TeamRole.assistantCoach, TeamRole.fighter},
    'Sağlık': {TeamRole.headCoach, TeamRole.physio, TeamRole.fighter},
    'Analiz': {TeamRole.headCoach, TeamRole.assistantCoach, TeamRole.fighter},
  };

  static DateTimeRange _range(FightCamp camp) =>
      DateTimeRange(start: camp.startDate, end: camp.endDate);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final key = (teamId: team.teamId, id: campId);
    final sections = [
      for (final e in _sections.entries)
        if (e.value.contains(team.role)) e.key,
    ];

    return DefaultTabController(
      length: sections.length + 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kamp detayı'),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              const Tab(text: 'Genel'),
              for (final s in sections) Tab(text: s),
            ],
          ),
        ),
        body: AsyncView<FightCamp?>(
          value: ref.watch(campProvider(key)),
          onRetry: () => ref.invalidate(campProvider(key)),
          data: (camp) => camp == null
              ? const EmptyState(message: 'Kamp bulunamadı.')
              : TabBarView(
                  children: [
                    _Overview(camp: camp, teamId: team.teamId, role: team.role),
                    for (final s in sections)
                      if (s == 'Kilo')
                        WeightView(
                          fighter: (
                            teamId: team.teamId,
                            fighterId: camp.fighterId,
                          ),
                          role: team.role,
                          camp: camp,
                        )
                      // Kampın içeriği tarih aralığından gelir (BR-04, 0015).
                      else if (s == 'Antrenman')
                        TrainingWeekView(
                          key: ValueKey('training-${camp.id}'),
                          teamId: team.teamId,
                          role: team.role,
                          fighterId: camp.fighterId,
                          within: _range(camp),
                          readOnly: !camp.isOpen,
                        )
                      else if (s == 'Sparring')
                        SparringListView(
                          key: ValueKey('sparring-${camp.id}'),
                          teamId: team.teamId,
                          role: team.role,
                          fighterId: camp.fighterId,
                          within: _range(camp),
                          readOnly: !camp.isOpen,
                        )
                      else if (s == 'Sağlık')
                        CampHealthView(
                          key: ValueKey('health-${camp.id}'),
                          teamId: team.teamId,
                          camp: camp,
                        )
                      // Dövüşçüye yalnız yayınlanmış plan gelir (RLS); yazma
                      // yetkisi olmadığı için salt okunur gösterilir.
                      else
                        AnalysisView(
                          key: ValueKey('analysis-${camp.id}'),
                          fightId: camp.fightId,
                          rounds: camp.rounds,
                          campStatus: camp.status,
                        ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Overview extends ConsumerStatefulWidget {
  const _Overview({
    required this.camp,
    required this.teamId,
    required this.role,
  });

  final FightCamp camp;
  final String teamId;
  final TeamRole role;

  @override
  ConsumerState<_Overview> createState() => _OverviewState();
}

class _OverviewState extends ConsumerState<_Overview> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enterResult() async {
    final chosen = await showDialog<(String, String?)>(
      context: context,
      builder: (_) => const _ResultDialog(),
    );
    if (chosen == null || !mounted) return;
    await _run(
      () => ref
          .read(campActionsProvider)
          .complete(widget.camp.fightId, chosen.$1, chosen.$2),
      'Sonuç kaydedildi',
    );
  }

  Future<void> _cancel() async {
    final ok = await confirmAction(
      context,
      title: 'Kampı iptal et',
      message:
          'Maç ve kamp iptal edilecek. Kayıtlar silinmez, ama iptal geri '
          'alınamaz.',
      confirmLabel: 'İptal et',
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(campActionsProvider).cancel(widget.camp.id),
      'Kamp iptal edildi',
    );
  }

  Future<void> _enterWeighIn() async {
    final kg = await showDialog<double>(
      context: context,
      builder: (_) =>
          KgDialog(title: 'Resmi tartı', initial: widget.camp.weighInKg),
    );
    if (kg == null || !mounted) return;
    await _run(
      () => ref
          .read(campActionsProvider)
          .saveWeighIn(widget.teamId, widget.camp, kg),
      'Resmi tartı kaydedildi',
    );
  }

  /// Aktif kampta maça kalan gün.
  static String _countdown(DateTime fightDate) {
    final now = DateTime.now();
    final days = DateTime.utc(
      fightDate.year,
      fightDate.month,
      fightDate.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
    if (days > 0) return 'Maça $days gün';
    return days == 0 ? 'Maç günü' : 'Maç tarihi geçti';
  }

  @override
  Widget build(BuildContext context) {
    final camp = widget.camp;
    final text = Theme.of(context).textTheme;
    final canUpdate =
        ref.watch(permissionsProvider).value?.can('camps', 'update') ?? false;
    final weightClass = (ref.watch(weightClassesProvider).value ?? const [])
        .where((w) => w.id == camp.weightClassId)
        .firstOrNull;
    final fighterName = widget.role == TeamRole.fighter
        ? null
        : ref
              .watch(teamFightersProvider(widget.teamId))
              .value
              ?.where((f) => f.userId == camp.fighterId)
              .firstOrNull
              ?.fullName;
    final opponentPath = camp.opponentId == null
        ? null
        : '/opponents/${camp.opponentId}';
    final result = camp.resultText;
    // Branş antrenörü tartı görmez.
    final seesWeight = widget.role != TeamRole.assistantCoach;
    final over = camp.weighInOver;
    final weighInDue = !DateUtils.dateOnly(DateTime.now())
        .isBefore(camp.endDate);
    // Sonuç maç gününden önce girilemez (BR-18, 0027).
    final resultDue = !DateUtils.dateOnly(DateTime.now())
        .isBefore(DateUtils.dateOnly(camp.fightDate));
    final rows = {
      'Dövüşçü': ?fighterName,
      'Maç tarihi': formatDate(camp.fightDate),
      'Sıklet': ?weightClass?.name,
      'Raunt': '${camp.rounds}',
      'Kamp': '${formatDate(camp.startDate)} – ${formatDate(camp.endDate)}',
      'Başlangıç kilosu': '${formatKg(camp.startKg)} kg',
      'Hedef kilo': '${formatKg(camp.targetKg)} kg',
      'Son kesme': ?(!seesWeight || camp.cutStart == null
          ? null
          : '${formatDate(camp.cutStart!)} tarihinden itibaren, '
                '${formatKg(camp.cutKg!)} kg ile'),
      'Not': ?camp.notes,
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(camp.eventName, style: text.titleLarge),
        if (result != null) Text(result, style: text.headlineSmall),
        Text(
          camp.status == 'active'
              ? _countdown(camp.fightDate)
              : campStatusLabels[camp.status] ?? camp.status,
          style: result == null ? text.headlineSmall : text.titleMedium,
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Rakip'),
          subtitle: Text(camp.opponentName ?? 'Belirtilmedi'),
          trailing: opponentPath != null && canAccess(widget.role, opponentPath)
              ? const Icon(Icons.chevron_right)
              : null,
          onTap: opponentPath != null && canAccess(widget.role, opponentPath)
              ? () => context.push(opponentPath)
              : null,
        ),
        if (seesWeight && over != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              over > 0 ? Icons.cancel : Icons.check_circle,
              color: over > 0
                  ? StatusTone.danger.color
                  : StatusTone.success.color,
            ),
            title: Text(
              over > 0
                  ? 'Kilo kaçırıldı: +${formatKg(over)} kg'
                  : 'Tartıdan geçti',
            ),
            subtitle: Text('Resmi tartı: ${formatKg(camp.weighInKg!)} kg'),
          ),
        for (final row in rows.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(row.key),
            subtitle: Text(row.value),
          ),
        Text('Kilo hedefleri', style: text.titleMedium),
        if (camp.targets.isEmpty) const Text('Hedef yok'),
        for (final t in camp.targets)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(formatDate(t.date)),
            trailing: Text('${formatKg(t.kg)} kg'),
          ),
        const SizedBox(height: 16),
        FormError(_error),
        if (canUpdate && weighInDue) ...[
          OutlinedButton.icon(
            onPressed: _busy ? null : _enterWeighIn,
            icon: const Icon(Icons.monitor_weight_outlined),
            label: Text(
              camp.weighInKg == null
                  ? 'Resmi tartı gir'
                  : 'Resmi tartıyı düzelt',
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (canUpdate && camp.isOpen) ...[
          if (resultDue) ...[
            SubmitButton(
              label: 'Sonuç gir',
              busy: _busy,
              onPressed: _enterResult,
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => context.push('/camps/edit?camp=${camp.id}'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Düzenle'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _cancel,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Kampı iptal et'),
          ),
        ],
      ],
    );
  }
}

/// Sonuç ve yöntem seçimi. Onaylanırsa `(sonuç, yöntem)` döner.
class _ResultDialog extends StatefulWidget {
  const _ResultDialog();

  @override
  State<_ResultDialog> createState() => _ResultDialogState();
}

class _ResultDialogState extends State<_ResultDialog> {
  String? _result;
  String? _method;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Maç sonucu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Sonuç'),
              items: [
                for (final e in resultLabels.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _result = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Yöntem (isteğe bağlı)',
              ),
              items: [
                const DropdownMenuItem(child: Text('Belirtilmedi')),
                for (final e in methodLabels.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => _method = v,
            ),
            const SizedBox(height: 12),
            const Text('Kamp kapanır, rekor güncellenir. Geri alınamaz.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _result == null
              ? null
              : () => Navigator.of(context).pop((_result!, _method)),
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
