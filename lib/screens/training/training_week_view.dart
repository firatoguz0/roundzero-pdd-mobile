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
import '../../widgets/empty_state.dart';
import '../../widgets/fist_mark.dart';
import '../../widgets/status_tag.dart';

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

/// [day] günü [range] içine çeker (ilk veya son güne).
DateTime clampDay(DateTime day, DateTimeRange range) =>
    day.isBefore(range.start)
    ? range.start
    : day.isAfter(range.end)
    ? range.end
    : day;

/// Gün [range] içinde mi (uçlar dahil, saat yok sayılır)?
bool dayWithin(DateTime time, DateTimeRange range) {
  final day = DateUtils.dateOnly(time);
  return !day.isBefore(range.start) && !day.isAfter(range.end);
}

/// S22'nin gövdesi: haftalık antrenmanlar. Kamp detayının "Antrenman"
/// sekmesinde de (o dövüşçü, o kampın tarihleri için) kullanılır.
class TrainingWeekView extends ConsumerStatefulWidget {
  const TrainingWeekView({
    super.key,
    required this.teamId,
    required this.role,
    this.fighterId,
    this.within,
    this.readOnly = false,
  });

  final String teamId;
  final TeamRole role;

  /// Verilirse yalnız bu dövüşçünün antrenmanları.
  final String? fighterId;

  /// Verilirse yalnız bu tarihlerdeki antrenmanlar; hafta gezinme bu
  /// aralığın dışına çıkmaz (kamp detayı).
  final DateTimeRange? within;

  /// Biten veya iptal edilen kampta "Plan ekle" gösterilmez.
  final bool readOnly;

  @override
  ConsumerState<TrainingWeekView> createState() => _TrainingWeekViewState();
}

class _TrainingWeekViewState extends ConsumerState<TrainingWeekView> {
  // Kamp görünümünde bugün kamp dışındaysa kampın ilk veya son haftası.
  late DateTime _start = weekStart(
    widget.within == null
        ? DateTime.now()
        : clampDay(DateUtils.dateOnly(DateTime.now()), widget.within!),
  );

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
    final canPlan = !widget.readOnly && plannableTypes(widget.role).isNotEmpty;
    final fighter = widget.fighterId;
    final within = widget.within;
    final canPrev = within == null || _start.isAfter(within.start);
    final canNext = within == null || !addWeeks(_start, 1).isAfter(within.end);

    return Scaffold(
      floatingActionButton: canPlan
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => context.push(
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
          _WeekHeader(
            start: _start,
            onPrev: canPrev ? () => _move(-1) : null,
            onNext: canNext ? () => _move(1) : null,
          ),
          if (fighter != null && names[fighter] != null)
            Text('Dövüşçü: ${names[fighter]}'),
          Expanded(
            child: AsyncView<List<TrainingSession>>(
              // Hafta kampın sınırını aşabilir; kamp dışındaki günler gizlenir.
              value: ref
                  .watch(trainingWeekProvider(key))
                  .whenData(
                    (list) => within == null
                        ? list
                        : [
                            for (final s in list)
                              if (dayWithin(s.scheduledAt, within)) s,
                          ],
                  ),
              onRetry: () => ref.invalidate(trainingWeekProvider(key)),
              isEmpty: (list) => list.isEmpty,
              empty: EmptyState(
                art: const FistMark(height: 130),
                message: 'Bu hafta antrenman yok',
                hint: canPlan ? 'Haftanın ilk antrenmanını planla.' : null,
              ),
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
  const _WeekHeader({required this.start, this.onPrev, this.onNext});

  final DateTime start;

  /// `null` ise düğme kapalıdır (kamp sınırı).
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final end = DateTime(start.year, start.month, start.day + 6);
    return Row(
      children: [
        IconButton(
          tooltip: 'Önceki hafta',
          onPressed: onPrev,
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
          onPressed: onNext,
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
    final now = DateTime.now();
    final unmarked = list.where((s) => s.isUnmarked(now)).length;
    return Card(
      child: ListTile(
        title: Text('Uyum: ${rate == null ? '–' : '%${(rate * 100).round()}'}'),
        subtitle: Text(
          [
            'Haftalık yük (RPE × dk): ${trainingLoad(list)}',
            // Uyuma girmez; gizli kalmasın diye ayrıca yazılır (BR-14).
            if (unmarked > 0) '$unmarkedLabel: $unmarked',
          ].join('\n'),
        ),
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
    final now = DateTime.now();
    final unmarked = s.isUnmarked(now);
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
            if (unmarked) unmarkedLabel,
          ].join(' · '),
        ),
        trailing: Icon(
          unmarked ? Icons.help_outline : trainingStatusIcons[s.status],
          color: switch (s.status) {
            'completed' => StatusTone.success.color,
            'missed' => StatusTone.danger.color,
            _ => null,
          },
          semanticLabel: s.statusLabel(now),
        ),
        onTap: () => context.push('/training/${s.id}'),
      ),
    );
  }
}
