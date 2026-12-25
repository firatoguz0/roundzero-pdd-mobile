import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../core/router/back_navigation.dart';
import '../../models/pain_report.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';

typedef _HealthData = ({List<Injury> injuries, List<PainReport> reports});

/// İki sorgudan biri yükleniyorsa yükleniyor, biri hataysa hata, ikisi de
/// geldiyse veri.
AsyncValue<_HealthData> _combine(
  AsyncValue<List<Injury>> injuries,
  AsyncValue<List<PainReport>> reports,
) {
  final error = injuries.error ?? reports.error;
  if (error != null) return AsyncError(error, StackTrace.empty);
  final i = injuries.value;
  final r = reports.value;
  if (i == null || r == null) return const AsyncLoading();
  return AsyncData((injuries: i, reports: r));
}

/// S26 — Sağlık. Fizyo ve Baş Antrenör sakatlıkları ve gelen ağrı
/// bildirimlerini görür ("İncelendi" der); Fizyo sakatlık açar. Dövüşçü
/// kendi kayıtlarını görür ve ağrı bildirir. Bayraklar sonraki parçada.
class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    const title = Text('Sağlık');
    if (team == null) return Scaffold(appBar: AppBar(title: title));
    final isFighter = team.role == TeamRole.fighter;
    final canReview = canReviewPain(team.role);

    // Dövüşçü yalnız kendi kayıtlarını görür; adını yazmaya gerek yok.
    final Map<String, String> names = {
      if (canReview)
        for (final f
            in ref.watch(teamFightersProvider(team.teamId)).value ?? const [])
          f.userId: f.fullName,
    };
    final injuries = injuriesProvider(team.teamId);
    final reports = painReportsProvider(team.teamId);

    return Scaffold(
      appBar: AppBar(
        leading: tabLeading(context, team.role, AppTab.health),
        title: title,
      ),
      floatingActionButton: isFighter
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push('/pain/new'),
              icon: const Icon(Icons.add),
              label: const Text('Ağrı bildir'),
            )
          : canWriteInjury(team.role)
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push('/health/injuries/new'),
              icon: const Icon(Icons.add),
              label: const Text('Sakatlık ekle'),
            )
          : null,
      body: AsyncView<_HealthData>(
        value: _combine(ref.watch(injuries), ref.watch(reports)),
        onRetry: () {
          ref.invalidate(injuries);
          ref.invalidate(reports);
        },
        data: (data) => _HealthList(
          data: data,
          names: names,
          isFighter: isFighter,
          canReview: canReview,
        ),
      ),
    );
  }
}

class _HealthList extends StatelessWidget {
  const _HealthList({
    required this.data,
    required this.names,
    required this.isFighter,
    required this.canReview,
  });

  final _HealthData data;
  final Map<String, String> names;
  final bool isFighter;
  final bool canReview;

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme.titleMedium;
    final active = [
      for (final i in data.injuries)
        if (!i.isHealed) i,
    ];
    final healed = [
      for (final i in data.injuries)
        if (i.isHealed) i,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.flag_circle_outlined),
            title: const Text('Kısıtlama bayrakları'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/health/restrictions'),
          ),
        ),
        const SizedBox(height: 16),
        Text('Sakatlıklar', style: titles),
        const SizedBox(height: 8),
        if (active.isEmpty) const Text('Aktif sakatlık yok'),
        for (final injury in active)
          InjuryCard(injury: injury, name: names[injury.fighterId]),
        if (healed.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('İyileşenler', style: titles),
          const SizedBox(height: 8),
          for (final injury in healed)
            InjuryCard(injury: injury, name: names[injury.fighterId]),
        ],
        const SizedBox(height: 24),
        Text(
          isFighter ? 'Ağrı bildirimlerim' : 'Ağrı bildirimleri',
          style: titles,
        ),
        const SizedBox(height: 8),
        if (data.reports.isEmpty)
          Text(isFighter ? 'Henüz ağrı bildirmedin.' : 'Ağrı bildirimi yok.'),
        for (final report in data.reports)
          PainCard(
            report: report,
            fighterName: canReview ? names[report.fighterId] : null,
            canReview: canReview,
          ),
      ],
    );
  }
}

class InjuryCard extends StatelessWidget {
  const InjuryCard({super.key, required this.injury, required this.name});

  final Injury injury;
  final String? name;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text([?name, injury.categoryName].join(' · ')),
        subtitle: Text(
          'Şiddet ${injury.severity}/$maxSeverity · '
          '${injuryStatusLabels[injury.status] ?? injury.status}\n'
          '${formatDate(injury.occurredOn)}',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/health/injuries/${injury.id}'),
      ),
    );
  }
}

class PainCard extends ConsumerStatefulWidget {
  const PainCard({
    super.key,
    required this.report,
    required this.fighterName,
    required this.canReview,
  });

  final PainReport report;
  final String? fighterName;
  final bool canReview;

  @override
  ConsumerState<PainCard> createState() => _PainCardState();
}

class _PainCardState extends ConsumerState<PainCard> {
  bool _busy = false;

  Future<void> _review() async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(healthActionsProvider).markReviewed(widget.report.id);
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
    final report = widget.report;
    final title = [
      if (widget.fighterName != null) widget.fighterName!,
      report.categoryName,
    ].join(' · ');

    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(
          [
            'Ağrı ${report.painLevel}/$maxPain',
            formatPainTime(report.createdAt),
            if (report.note != null) report.note!,
          ].join('\n'),
        ),
        isThreeLine: report.note != null,
        trailing: report.isNew
            ? (widget.canReview
                  ? FilledButton.tonal(
                      onPressed: _busy ? null : _review,
                      child: const Text('İncelendi'),
                    )
                  : const Chip(label: Text('Yeni')))
            : const Icon(Icons.check_circle_outline),
      ),
    );
  }
}
