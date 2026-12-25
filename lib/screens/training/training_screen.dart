import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/router/back_navigation.dart';
import '../../providers/team_provider.dart';
import 'training_week_view.dart';

/// S22 — Antrenman takvimi. [fighterId] verilirse yalnız o dövüşçü
/// (S15'teki "Antrenmanlar" düğmesi).
class TrainingScreen extends ConsumerWidget {
  const TrainingScreen({super.key, this.fighterId});

  final String? fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    const title = Text('Antrenman takvimi');
    if (team == null) return Scaffold(appBar: AppBar(title: title));
    return Scaffold(
      appBar: AppBar(
        leading: tabLeading(context, team.role, AppTab.training),
        title: title,
      ),
      body: TrainingWeekView(
        // Takım veya dövüşçü değişince hafta baştan başlar.
        key: ValueKey('${team.teamId}-$fighterId'),
        teamId: team.teamId,
        role: team.role,
        fighterId: fighterId,
      ),
    );
  }
}
