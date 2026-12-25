import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/sparring.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/sparring_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import 'round_card.dart';
import 'sparring_form.dart';

/// S25 — Sparring detayı ve rauntlar. Antrenörler düzenler; dövüşçü okur.
class SparringDetailScreen extends ConsumerStatefulWidget {
  const SparringDetailScreen({super.key, required this.sparringId});

  final String sparringId;

  @override
  ConsumerState<SparringDetailScreen> createState() =>
      _SparringDetailScreenState();
}

class _SparringDetailScreenState extends ConsumerState<SparringDetailScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(error).message)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(SparringSession session) async {
    final ok = await confirmAction(
      context,
      title: 'Sparring kaydı silinsin mi?',
      message: 'Kayıt ve rauntları silinir. Bu işlem geri alınamaz.',
      confirmLabel: 'Sil',
    );
    if (!ok || !mounted) return;
    final router = GoRouter.of(context);
    await _run(() async {
      await ref.read(sparringActionsProvider).delete(session.id);
      router.canPop() ? router.pop() : router.go('/sparring');
    });
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Sparring rauntları'));
    if (team == null) return Scaffold(appBar: appBar);
    final key = (teamId: team.teamId, id: widget.sparringId);
    final canEdit = canEditSparring(team.role);

    return Scaffold(
      appBar: appBar,
      body: AsyncView<SparringSession?>(
        value: ref.watch(sparringSessionProvider(key)),
        onRetry: () => ref.invalidate(sparringSessionProvider(key)),
        data: (session) {
          if (session == null) {
            return const EmptyState(message: 'Sparring kaydı bulunamadı.');
          }
          final fighterName = canEdit
              ? ref
                    .watch(teamFightersProvider(team.teamId))
                    .value
                    ?.where((f) => f.userId == session.fighterId)
                    .firstOrNull
                    ?.fullName
              : null;
          final upcoming = session.isUpcoming(DateTime.now());
          final next = nextRoundNo(session.rounds);
          // ListView değil: ekran dışına kayan rauntların kaydedilmemiş
          // sayaçları kaybolmasın.
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: ListTile(
                    title: Text('Partner: ${session.partnerName}'),
                    subtitle: Text(
                      [
                        ?fighterName,
                        formatDate(session.date),
                        intensityLabels[session.intensity] ?? session.intensity,
                        ?session.note,
                      ].join(' · '),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Vuruş farkı (vurulan − yenilen): '
                    '${signed(strikeDiff(session.rounds))}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (upcoming || session.rounds.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      upcoming
                          ? 'Rauntlar sparring günü girilir.'
                          : 'Henüz raunt yok',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final round in session.rounds)
                  RoundCard(
                    // Kayıt yenilenince kart yeni sürümle kurulur.
                    key: ValueKey('${round.id}-${round.version}'),
                    round: round,
                    editable: canEdit && !upcoming,
                  ),
                if (canEdit) ...[
                  const SizedBox(height: 8),
                  if (!upcoming)
                    OutlinedButton.icon(
                      onPressed: _busy || next > maxRounds
                          ? null
                          : () => _run(
                              () => ref
                                  .read(sparringActionsProvider)
                                  .addRound(session.id, next),
                            ),
                      icon: const Icon(Icons.add),
                      label: const Text('Raunt ekle'),
                    ),
                  ExpansionTile(
                    title: const Text('Kaydı düzenle'),
                    maintainState: true,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: SparringPlanForm(
                          key: ValueKey('${session.id}-${session.version}'),
                          teamId: team.teamId,
                          session: session,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _delete(session),
                    child: const Text('Kaydı sil'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
