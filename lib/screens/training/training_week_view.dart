import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/team_role.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/training_session.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/training_provider.dart';
import '../../widgets/async_view.dart';

/// Tür simgeleri (S22 takvimi ve S23).
const trainingTypeIcons = <String, IconData>{
  'striking': Icons.sports_mma,
  'wrestling': Icons.sports_kabaddi,
  'bjj': Icons.self_improvement,
  'sparring': Icons.sports_martial_arts,
  'conditioning': Icons.directions_run,
  'strength': Icons.fitness_center,
  'recovery': Icons.spa_outlined,
};

const trainingStatusIcons = <String, IconData>{
  'planned': Icons.schedule,
  'completed': Icons.check_circle,
  'missed': Icons.cancel_outlined,
  'cancelled': Icons.block,
};

const _dayNames = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

/// S22'nin gövdesi: haftalık antrenmanlar. Kamp detayının "Antrenman"
/// sekmesinde de (o dövüşçü için) kullanılır.
class TrainingWeekView extends ConsumerStatefulWidget {
  const TrainingWeekView({
    super.key,
    required this.teamId,
    required this.role,
    this.fighterId,
  });

  final String teamId;
  final TeamRole role;

  /// Verilirse yalnız bu dövüşçünün antrenmanları.
  final String? fighterId;

  @override
  ConsumerState<TrainingWeekView> createState() => _TrainingWeekViewState();
}

class _TrainingWeekViewState extends ConsumerState<TrainingWeekView> {
  DateTime _start = weekStart(DateTime.now());

  void _move(int weeks) => setState(() => _start = addWeeks(_start, weeks));

  @override
  Widget build(BuildContext context) {
    final key = (
      teamId: widget.teamId,
      fighterId: widget.fighterId,
      start: _start,
    );
    final isFighter = widget.role == TeamRole.fighter;
    // Dövüşçü yalnız kendini görür; adlara gerek yok.
    final names = isFighter
        ? const <String, String>{}
        : {
            for (final f
                in ref.watch(teamFightersProvider(widget.teamId)).value ??
                    const [])
              f.userId: f.fullName,
          };
    final canPlan = plannableTypes(widget.role).isNotEmpty;
    final fighter = widget.fighterId;

    return Scaffold(
      floatingActionButton: canPlan
          ? FloatingActionButton.extended(
              onPressed: () => context.go(
                fighter == null
                    ? '/training/new'
                    : '/training/new?fighter=$fighter',
              ),
              icon: const Icon(Icons.add),
              label: const Text('Plan ekle'),
            )
          : null,
      body: Column(
        children: [
          _WeekHeader(start: _start, onMove: _move),
          if (fighter != null && names[fighter] != null)
            Text('Dövüşçü: ${names[fighter]}'),
          Expanded(
            child: AsyncView<List<TrainingSession>>(
              value: ref.watch(trainingWeekProvider(key)),
              onRetry: () => ref.invalidate(trainingWeekProvider(key)),
              isEmpty: (list) => list.isEmpty,
              emptyMessage: 'Bu hafta antrenman yok',
              data: (list) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                children: [
                  // Takımın tümünde uyum ve yük karışır; tek dövüşçüde gösterilir.
                  if (fighter != null || isFighter) _Summary(list),
                  for (final day in _byDay(list).entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        '${_dayNames[day.key.weekday - 1]} '
                        '${DateFormat('dd.MM').format(day.key)}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    for (final s in day.value)
                      TrainingTile(session: s, fighterName: names[s.fighterId]),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Gün → o günün antrenmanları (liste zaten saate göre sıralı gelir).
  static Map<DateTime, List<TrainingSession>> _byDay(
    List<TrainingSession> list,
  ) {
    final days = <DateTime, List<TrainingSession>>{};
    for (final s in list) {
      final day = DateUtils.dateOnly(s.scheduledAt);
      (days[day] ??= []).add(s);
    }
    return days;
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader({required this.start, required this.onMove});

  final DateTime start;
  final void Function(int weeks) onMove;

  @override
  Widget build(BuildContext context) {
    final end = DateTime(start.year, start.month, start.day + 6);
    return Row(
      children: [
        IconButton(
          tooltip: 'Önceki hafta',
          onPressed: () => onMove(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            '${DateFormat('dd.MM').format(start)} – ${formatDate(end)}',
            textAlign: TextAlign.center,
          ),
        ),
        IconButton(
          tooltip: 'Sonraki hafta',
          onPressed: () => onMove(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

/// Haftanın uyumu ve yükü (docs/modules/training-sparring.md, bölüm 5).
class _Summary extends StatelessWidget {
  const _Summary(this.list);

  final List<TrainingSession> list;

  @override
  Widget build(BuildContext context) {
    final rate = adherence(list);
    return Card(
      child: ListTile(
        title: Text(
          'Uyum: ${rate == null ? '–' : '%${(rate * 100).round()}'}',
        ),
        subtitle: Text('Haftalık yük (RPE × dk): ${trainingLoad(list)}'),
      ),
    );
  }
}

class TrainingTile extends StatelessWidget {
  const TrainingTile({super.key, required this.session, this.fighterName});

  final TrainingSession session;
  final String? fighterName;

  @override
  Widget build(BuildContext context) {
    final s = session;
    return Card(
      child: ListTile(
        leading: Icon(trainingTypeIcons[s.type]),
        title: Text(
          s.title,
          style: s.isCancelled
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: Text(
          [
            DateFormat('HH:mm').format(s.scheduledAt),
            '${s.durationMin} dk',
            trainingTypeLabels[s.type] ?? s.type,
            ?fighterName,
          ].join(' · '),
        ),
        trailing: Icon(
          trainingStatusIcons[s.status],
          semanticLabel: trainingStatusLabels[s.status],
        ),
        onTap: () => context.go('/training/${s.id}'),
      ),
    );
  }
}
