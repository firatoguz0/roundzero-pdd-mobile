import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../models/fight_camp.dart';
import '../../providers/auth_provider.dart';
import '../../providers/camp_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import 'weight_view.dart';

/// S19 — Kilo takibi. [campId] verilmezse dövüşçünün Kilo sekmesidir: aktif
/// kampı varsa o, yoksa tüm tartıları gösterilir.
class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key, this.campId});

  final String? campId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final userId = ref.watch(authUserIdProvider);
    final appBar = AppBar(
      title: Text(campId == null ? 'Kilo takibi' : 'Kilo takibi (kamp)'),
    );
    if (team == null || userId == null) return Scaffold(appBar: appBar);

    final Widget body;
    if (campId != null) {
      final key = (teamId: team.teamId, id: campId!);
      body = AsyncView<FightCamp?>(
        value: ref.watch(campProvider(key)),
        onRetry: () => ref.invalidate(campProvider(key)),
        data: (camp) => camp == null
            ? const EmptyState(message: 'Kamp bulunamadı.')
            : WeightView(
                fighter: (teamId: team.teamId, fighterId: camp.fighterId),
                role: team.role,
                camp: camp,
              ),
      );
    } else if (team.role != TeamRole.fighter) {
      body = const EmptyState(
        message: 'Kilo grafiğine kamp detayından ulaşılır.',
      );
    } else {
      final fighter = (teamId: team.teamId, fighterId: userId);
      final provider = activeCampProvider(fighter);
      body = AsyncView<FightCamp?>(
        value: ref.watch(provider),
        onRetry: () => ref.invalidate(provider),
        data: (active) {
          if (active == null) {
            return WeightView(fighter: fighter, role: team.role);
          }
          // Hedefler yalnız detay sorgusunda gelir.
          final key = (teamId: team.teamId, id: active.id);
          return Consumer(
            builder: (context, ref, _) => AsyncView<FightCamp?>(
              value: ref.watch(campProvider(key)),
              onRetry: () => ref.invalidate(campProvider(key)),
              data: (camp) =>
                  WeightView(fighter: fighter, role: team.role, camp: camp),
            ),
          );
        },
      );
    }
    return Scaffold(appBar: appBar, body: body);
  }
}
