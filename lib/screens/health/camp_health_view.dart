import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/fight_camp.dart';
import '../../models/pain_report.dart';
import '../../models/sparring.dart' show Restriction;
import '../../providers/health_provider.dart';
import '../../widgets/async_view.dart';
import 'health_screen.dart';
import 'restrictions_screen.dart';

typedef _CampHealth = ({
  List<Restriction> restrictions,
  List<Injury> injuries,
  List<PainReport> reports,
});

/// S17'nin "Sağlık" sekmesi: kampın dövüşçüsünün, kamp tarihlerine ait
/// bayrakları, sakatlıkları ve ağrı bildirimleri (BR-04). Yalnız görüntüleme;
/// ekleme ve "İncelendi" Sağlık ekranlarındadır.
class CampHealthView extends ConsumerWidget {
  const CampHealthView({super.key, required this.teamId, required this.camp});

  final String teamId;
  final FightCamp camp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restrictions = restrictionsProvider(teamId);
    final injuries = injuriesProvider(teamId);
    final reports = campPainReportsProvider((
      teamId: teamId,
      fighterId: camp.fighterId,
      from: camp.startDate,
      to: camp.endDate,
    ));

    final r = ref.watch(restrictions);
    final i = ref.watch(injuries);
    final p = ref.watch(reports);
    final error = r.error ?? i.error ?? p.error;
    final AsyncValue<_CampHealth> data = error != null
        ? AsyncError(error, StackTrace.empty)
        : r.value == null || i.value == null || p.value == null
        ? const AsyncLoading()
        : AsyncData((
            restrictions: [
              for (final flag in r.value!)
                if (flag.fighterId == camp.fighterId &&
                    flag.overlaps(camp.startDate, camp.endDate))
                  flag,
            ],
            injuries: [
              for (final injury in i.value!)
                if (injury.fighterId == camp.fighterId &&
                    _inCamp(injury, camp))
                  injury,
            ],
            reports: p.value!,
          ));

    return AsyncView<_CampHealth>(
      value: data,
      onRetry: () {
        ref.invalidate(restrictions);
        ref.invalidate(injuries);
        ref.invalidate(reports);
      },
      data: (d) {
        final titles = Theme.of(context).textTheme.titleMedium;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Bayraklar', style: titles),
            const SizedBox(height: 8),
            if (d.restrictions.isEmpty) const Text('Bu kampta bayrak yok'),
            for (final flag in d.restrictions)
              RestrictionCard(
                key: ValueKey(flag.id),
                restriction: flag,
                name: null,
                canWrite: false,
              ),
            const SizedBox(height: 24),
            Text('Sakatlıklar', style: titles),
            const SizedBox(height: 8),
            if (d.injuries.isEmpty) const Text('Bu kampta sakatlık yok'),
            for (final injury in d.injuries)
              InjuryCard(injury: injury, name: null),
            const SizedBox(height: 24),
            Text('Ağrı bildirimleri', style: titles),
            const SizedBox(height: 8),
            if (d.reports.isEmpty) const Text('Bu kampta ağrı bildirimi yok'),
            for (final report in d.reports)
              PainCard(report: report, fighterName: null, canReview: false),
          ],
        );
      },
    );
  }
}

/// Kamp tarihlerinde olan sakatlık; açık kampta, öncesinden kalıp henüz
/// iyileşmemiş olan da. Biten kampa sonraki durum karışmaz.
bool _inCamp(Injury injury, FightCamp camp) {
  final day = isoDate(injury.occurredOn);
  if (day.compareTo(isoDate(camp.endDate)) > 0) return false;
  if (day.compareTo(isoDate(camp.startDate)) >= 0) return true;
  return camp.isOpen && !injury.isHealed;
}
