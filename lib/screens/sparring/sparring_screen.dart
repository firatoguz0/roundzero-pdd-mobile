import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/router/back_navigation.dart';
import '../../providers/team_provider.dart';
import 'sparring_list_view.dart';

/// S24 — Sparring listesi. [fighterId] verilirse yalnız o dövüşçü
/// (S15'teki "Sparring" düğmesi).
class SparringScreen extends ConsumerWidget {
  const SparringScreen({super.key, this.fighterId});

  final String? fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    const title = Text('Sparring listesi');
    if (team == null) return Scaffold(appBar: AppBar(title: title));
    return Scaffold(
      appBar: AppBar(
        leading: tabLeading(context, team.role, AppTab.sparring),
        title: title,
      ),
      body: SparringListView(
        // Takım veya dövüşçü değişince süzgeçler sıfırlanır.
        key: ValueKey('${team.teamId}-$fighterId'),
        teamId: team.teamId,
        role: team.role,
        fighterId: fighterId,
      ),
    );
  }
}
