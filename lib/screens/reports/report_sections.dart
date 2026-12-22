import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../models/daily_entry.dart';
import '../../models/fight_camp.dart';
import '../../models/pain_report.dart';
import '../../models/report.dart';
import '../../models/sparring.dart' show signed;
import '../../models/weight_log.dart';
import '../../providers/camp_provider.dart' show FighterKey;
import '../../providers/health_provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/weight_provider.dart';
import '../home/widgets/dashboard_card.dart';
import '../home/widgets/status_tag.dart';
import '../weight/weight_chart.dart';
import 'report_charts.dart';

/// Raporu yenilemek için: kamp listesi dışındaki kaynakları geçersiz kılar.
void invalidateReport(WidgetRef ref) {
  ref.invalidate(weightLogsProvider);
  ref.invalidate(injuriesProvider);
  ref.invalidate(trainingReportProvider);
  ref.invalidate(sparringReportProvider);
  ref.invalidate(checkinReportProvider);
}

/// Seçilen kampın bölümleri. Rolün izni olmayan bölüm hiç gösterilmez ve
/// sorgulanmaz. Bütün bölümler kampın tarih aralığına göre sayılır.
class ReportSections extends ConsumerWidget {
  const ReportSections({
    super.key,
    required this.role,
    required this.teamId,
    required this.camp,
    this.showTeam = false,
  });

  final TeamRole role;

  /// Kampın takımı (sorgular bununla yapılır).
  final String teamId;
  final FightCamp camp;

  /// Ayrılınan takımın kampında takım adı başlıkta yazar.
  final bool showTeam;

  bool _inCamp(DateTime date) =>
      !date.isBefore(camp.startDate) && !date.isAfter(camp.endDate);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: 12);
    final FighterKey fighter = (teamId: teamId, fighterId: camp.fighterId);
    final CampKey campKey = (teamId: teamId, campId: camp.id);
    final sections = <Widget>[_CampHeader(camp: camp, showTeam: showTeam)];

    if (canSeeBodyReport(role)) {
      final weights = weightLogsProvider(fighter);
      List<WeightLog> inCamp(List<WeightLog> all) => [
        for (final l in all)
          if (_inCamp(l.date)) l,
      ];
      sections.add(
        DashboardCard<List<WeightLog>>(
          title: 'Kilo',
          value: ref.watch(weights),
          onRetry: () => ref.invalidate(weights),
          isEmpty: (all) => inCamp(all).isEmpty,
          emptyMessage: 'Kamp döneminde tartı yok.',
          data: (all) => WeightChart(logs: inCamp(all), camp: camp),
        ),
      );

      final checkins = checkinReportProvider((
        teamId: teamId,
        fighterId: camp.fighterId,
        from: camp.startDate,
        to: camp.endDate,
      ));
      sections.add(
        DashboardCard<List<DatedCheckin>>(
          title: 'Günlük durum',
          value: ref.watch(checkins),
          onRetry: () => ref.invalidate(checkins),
          isEmpty: (list) => list.isEmpty,
          emptyMessage: 'Kamp döneminde günlük durum yok.',
          data: (list) => CheckinTrend(entries: list, camp: camp),
        ),
      );
    }

    final training = trainingReportProvider(campKey);
    sections.add(
      DashboardCard<TrainingSummary>(
        title: 'Antrenman',
        value: ref.watch(training),
        onRetry: () => ref.invalidate(training),
        isEmpty: (summary) => summary.weeks.isEmpty,
        emptyMessage: 'Kamp döneminde antrenman yok.',
        data: (summary) => _Training(summary: summary),
      ),
    );

    if (canSeeSparringReport(role)) {
      final sparring = sparringReportProvider(campKey);
      sections.add(
        DashboardCard<SparringSummary?>(
          title: 'Sparring',
          value: ref.watch(sparring),
          onRetry: () => ref.invalidate(sparring),
          isEmpty: (summary) => summary == null,
          emptyMessage: 'Kamp döneminde sparring yok.',
          data: (summary) => _Sparring(summary: summary!),
        ),
      );
    }

    if (canSeeBodyReport(role)) {
      final injuries = injuriesProvider(teamId);
      sections.add(
        DashboardCard<List<Injury>>(
          title: 'Sağlık',
          value: ref.watch(injuries),
          onRetry: () => ref.invalidate(injuries),
          data: (all) {
            final count = all
                .where(
                  (i) => i.fighterId == camp.fighterId && _inCamp(i.occurredOn),
                )
                .length;
            return Text(
              count == 0
                  ? 'Kamp döneminde sakatlık kaydı yok.'
                  : 'Kamp döneminde $count sakatlık kaydı.',
            );
          },
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, section) in sections.indexed) ...[
          if (i > 0) gap,
          section,
        ],
      ],
    );
  }
}

/// Maç, rakip, tarih aralığı, varsa takım ve sonuç.
class _CampHeader extends StatelessWidget {
  const _CampHeader({required this.camp, required this.showTeam});

  final FightCamp camp;
  final bool showTeam;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final result = resultLabels[camp.result];
    final method = methodLabels[camp.method];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          camp.opponentName == null
              ? camp.eventName
              : '${camp.eventName} · vs ${camp.opponentName}',
          style: text.titleMedium,
        ),
        Text(
          '${formatDate(camp.startDate)} – ${formatDate(camp.endDate)}',
          style: text.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        if (showTeam) Text('Takım: ${camp.teamName}'),
        if (result != null)
          Text('Maç sonucu: $result${method == null ? '' : ' · $method'}'),
      ],
    );
  }
}

/// Yan yana büyük sayılar ve altlarında açıklaması.
class _Stats extends StatelessWidget {
  const _Stats(this.items);

  final List<({String value, String label, StatusTone? tone})> items;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;
    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: Semantics(
              label: '${item.label}: ${item.value}',
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(
                    item.value,
                    style: text.titleLarge?.copyWith(
                      color: item.tone?.tag(brightness).$2,
                    ),
                  ),
                  Text(
                    item.label,
                    style: text.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Training extends StatelessWidget {
  const _Training({required this.summary});

  final TrainingSummary summary;

  @override
  Widget build(BuildContext context) {
    final compliance = summary.compliance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Stats([
          (
            value: compliance == null ? '–' : '%$compliance',
            label: 'uyum',
            tone: null,
          ),
          (
            value: '${summary.completed}',
            label: 'tamamlanan',
            tone: StatusTone.success,
          ),
          (
            value: '${summary.missed}',
            label: 'kaçırılan',
            tone: summary.missed == 0 ? null : StatusTone.danger,
          ),
        ]),
        const SizedBox(height: 16),
        WeeklyLoadChart(weeks: summary.weeks),
      ],
    );
  }
}

class _Sparring extends StatelessWidget {
  const _Sparring({required this.summary});

  final SparringSummary summary;

  @override
  Widget build(BuildContext context) => _Stats([
    (value: '${summary.roundCount}', label: 'raunt', tone: null),
    (value: formatDecimal(summary.avgRating), label: 'ort. puan', tone: null),
    (
      value: signed(summary.strikeDiff),
      label: 'vuruş farkı',
      tone: summary.strikeDiff > 0
          ? StatusTone.success
          : summary.strikeDiff < 0
          ? StatusTone.danger
          : null,
    ),
  ]);
}
