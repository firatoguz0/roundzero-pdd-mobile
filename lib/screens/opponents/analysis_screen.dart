import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/fight_camp.dart';
import '../../providers/camp_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import 'analysis_view.dart';

/// S31 — `/fights/:id/analysis`: "Maç planı yayınlandı" bildirimi burayı açar.
/// İçerik kamp detayındaki "Analiz" sekmesiyle aynıdır.
class AnalysisScreen extends ConsumerWidget {
  const AnalysisScreen({super.key, required this.fightId});

  final String fightId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Raunt analizi'));
    if (team == null) return Scaffold(appBar: appBar);
    final provider = campByFightProvider((teamId: team.teamId, id: fightId));

    return Scaffold(
      appBar: appBar,
      body: AsyncView<FightCamp?>(
        value: ref.watch(provider),
        onRetry: () => ref.invalidate(provider),
        data: (camp) {
          if (camp == null) {
            return const EmptyState(message: 'Maç bulunamadı.');
          }
          final opponent = camp.opponentName;
          return Column(
            children: [
              ListTile(
                title: Text(camp.eventName),
                subtitle: Text(
                  [
                    if (opponent != null) 'vs. $opponent',
                    formatDate(camp.fightDate),
                  ].join(' · '),
                ),
              ),
              Expanded(
                child: AnalysisView(
                  fightId: fightId,
                  rounds: camp.rounds,
                  campStatus: camp.status,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
