import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/pain_report.dart' show canWriteRestriction;
import '../../models/sparring.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';

/// S28 — Kısıtlama bayrakları. Fizyo ve Baş Antrenör koyar ve bitirir;
/// Branş Antrenörü ve dövüşçü yalnız görür. Teşhis bilgisi içermez.
class RestrictionsScreen extends ConsumerWidget {
  const RestrictionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Kısıtlama bayrakları'));
    if (team == null) return Scaffold(appBar: appBar);
    final canWrite = canWriteRestriction(team.role);

    // Dövüşçü yalnız kendi bayraklarını görür; adını yazmaya gerek yok.
    final Map<String, String> names = {
      if (team.role != TeamRole.fighter)
        for (final f
            in ref.watch(teamFightersProvider(team.teamId)).value ?? const [])
          f.userId: f.fullName,
    };
    final restrictions = restrictionsProvider(team.teamId);

    return Scaffold(
      appBar: appBar,
      floatingActionButton: canWrite
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push('/health/restrictions/new'),
              icon: const Icon(Icons.add),
              label: const Text('Bayrak ekle'),
            )
          : null,
      body: AsyncView<List<Restriction>>(
        value: ref.watch(restrictions),
        onRetry: () => ref.invalidate(restrictions),
        data: (list) {
          final today = DateTime.now();
          final open = [
            for (final r in list)
              if (!r.endedBy(today)) r,
          ];
          final past = [
            for (final r in list)
              if (r.endedBy(today)) r,
          ];
          final titles = Theme.of(context).textTheme.titleMedium;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              if (open.isEmpty) const Text('Aktif bayrak yok'),
              for (final r in open)
                RestrictionCard(
                  key: ValueKey(r.id),
                  restriction: r,
                  name: names[r.fighterId],
                  canWrite: canWrite,
                ),
              if (past.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Biten bayraklar', style: titles),
                const SizedBox(height: 8),
                for (final r in past)
                  RestrictionCard(
                    key: ValueKey(r.id),
                    restriction: r,
                    name: names[r.fighterId],
                    canWrite: false,
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class RestrictionCard extends ConsumerStatefulWidget {
  const RestrictionCard({
    super.key,
    required this.restriction,
    required this.name,
    required this.canWrite,
  });

  final Restriction restriction;
  final String? name;
  final bool canWrite;

  @override
  ConsumerState<RestrictionCard> createState() => _RestrictionCardState();
}

class _RestrictionCardState extends ConsumerState<RestrictionCard> {
  bool _busy = false;

  /// Son gün seçilir; o gün yasağa dahildir.
  Future<void> _end() async {
    final r = widget.restriction;
    final today = DateUtils.dateOnly(DateTime.now());
    final suggested = r.endsOn ?? today;
    final initial = suggested.isBefore(r.startsOn) ? r.startsOn : suggested;
    final latest = DateTime(today.year + 2);
    final picked = await showDatePicker(
      context: context,
      helpText: 'Bayrağın son günü',
      initialDate: initial,
      firstDate: r.startsOn,
      lastDate: initial.isAfter(latest) ? initial : latest,
    );
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(healthActionsProvider).endRestriction(r.id, picked);
      messenger.showSnackBar(
        SnackBar(content: Text('Son gün: ${formatDate(picked)}')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(error).message)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restriction;
    final ends = r.endsOn;
    final notStarted = DateUtils.dateOnly(DateTime.now()).isBefore(r.startsOn);
    return Card(
      child: ListTile(
        title: Text(
          [?widget.name, restrictionLabels[r.level] ?? r.level].join(' · '),
        ),
        subtitle: Text(
          [
            '${formatDate(r.startsOn)} – '
                '${ends == null ? 'süresiz' : formatDate(ends)}',
            if (notStarted) 'Henüz başlamadı',
            ?r.publicNote,
          ].join('\n'),
        ),
        isThreeLine: notStarted || r.publicNote != null,
        trailing: widget.canWrite
            ? TextButton(
                onPressed: _busy ? null : _end,
                child: Text(ends == null ? 'Bitir' : 'Bitişi değiştir'),
              )
            : null,
      ),
    );
  }
}
