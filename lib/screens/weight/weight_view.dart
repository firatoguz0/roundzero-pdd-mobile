import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/daily_entry.dart';
import '../../models/fight_camp.dart';
import '../../models/weight_log.dart';
import '../../providers/camp_provider.dart' show FighterKey;
import '../../providers/weight_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/kg_dialog.dart';
import '../../widgets/status_tag.dart';
import 'weight_chart.dart';

/// S19'un gövdesi; hem Kilo sekmesinde hem kamp detayında kullanılır.
/// [camp] verilirse kampın tarih aralığı ve hedefleri gösterilir.
class WeightView extends ConsumerStatefulWidget {
  const WeightView({
    super.key,
    required this.fighter,
    required this.role,
    this.camp,
  });

  final FighterKey fighter;
  final TeamRole role;
  final FightCamp? camp;

  @override
  ConsumerState<WeightView> createState() => _WeightViewState();
}

class _WeightViewState extends ConsumerState<WeightView> {
  int _shown = 20;

  /// Baş Antrenör yalnız sabah/akşam tartısının kilosunu düzeltir; resmi tartı
  /// kamp detayından düzeltilir.
  Future<void> _correct(WeightLog log) async {
    final kg = await showDialog<double>(
      context: context,
      builder: (_) => KgDialog(title: 'Tartıyı düzelt', initial: log.kg),
    );
    if (kg == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(dailyActionsProvider).correct(log.id, kg);
      messenger.showSnackBar(const SnackBar(content: Text('Düzeltildi')));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(error).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = weightLogsProvider(widget.fighter);
    final isFighter = widget.role == TeamRole.fighter;
    return AsyncView<List<WeightLog>>(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (all) {
        final camp = widget.camp;
        final logs = camp == null
            ? all
            : [
                for (final l in all)
                  if (!l.date.isBefore(camp.startDate) &&
                      !l.date.isAfter(camp.endDate))
                    l,
              ];
        if (logs.isEmpty) {
          return EmptyState(
            message: 'Henüz tartı yok',
            onAdd: isFighter ? () => context.push('/daily') : null,
          );
        }
        final newest = [...logs]
          ..sort((a, b) {
            final byDate = b.date.compareTo(a.date);
            // Aynı gün: resmi tartı, akşam, sabah.
            return byDate != 0 ? byDate : b.period.compareTo(a.period);
          });
        final warning = weightWarning(camp, all);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (warning != null) _WarningCard(warning, isFighter: isFighter),
            _Summary(logs: newest, camp: camp),
            const SizedBox(height: 16),
            WeightChart(logs: logs, camp: camp),
            const SizedBox(height: 16),
            if (isFighter)
              OutlinedButton.icon(
                onPressed: () => context.push('/daily'),
                icon: const Icon(Icons.edit_calendar_outlined),
                label: const Text('Günlük giriş'),
              ),
            for (final log in newest.take(_shown))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${formatDate(log.date)} · '
                  '${periodLabels[log.period] ?? 'Resmi tartı'}',
                ),
                trailing: Text(
                  '${formatKg(log.kg)} kg',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                onTap:
                    widget.role == TeamRole.headCoach &&
                        periodLabels.containsKey(log.period)
                    ? () => _correct(log)
                    : null,
              ),
            if (newest.length > _shown)
              TextButton(
                onPressed: () => setState(() => _shown += 20),
                child: const Text('Daha fazla'),
              ),
          ],
        );
      },
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard(this.warning, {required this.isFighter});

  final WeightWarning warning;
  final bool isFighter;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = StatusTone.warning.tag(
      Theme.of(context).brightness,
    );
    final reasons = [
      if (warning.overTarget) 'Sabah tartısı günün hedefinin %2 üstünde.',
      if (warning.fastDrop) '7 günde %1,5\'ten fazla düşüş var.',
    ].join(' ');
    return Card(
      color: background,
      child: ListTile(
        leading: Icon(Icons.warning_amber, color: foreground),
        title: Text(
          isFighter
              ? 'Kilon planın dışında. Antrenörün ve sağlık uzmanınla görüş.'
              : 'Dövüşçünün kilosu planın dışında.',
          style: TextStyle(color: foreground),
        ),
        subtitle: Text(reasons, style: TextStyle(color: foreground)),
      ),
    );
  }
}

/// Güncel kilo, günün hedefiyle fark, tartıya kalan kilo ve gün.
class _Summary extends StatelessWidget {
  const _Summary({required this.logs, this.camp});

  /// Yeniden eskiye sıralı, en az bir kayıt.
  final List<WeightLog> logs;
  final FightCamp? camp;

  static String _signed(double kg) {
    final rounded = (kg * 10).round() / 10;
    return '${rounded > 0 ? '+' : ''}${formatKg(rounded)} kg';
  }

  @override
  Widget build(BuildContext context) {
    final camp = this.camp;
    // Güncel kilo son sabah tartısıdır; hiç yoksa son kayıt.
    final current =
        logs.where((l) => l.period == 'morning').firstOrNull ?? logs.first;
    final target = camp == null ? null : targetFor(camp.targets, current.date);
    final now = DateTime.now();
    final days = camp == null || camp.status != 'active'
        ? null
        : DateTime.utc(
            camp.endDate.year,
            camp.endDate.month,
            camp.endDate.day,
          ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

    final rows = {
      'Güncel kilo': '${formatKg(current.kg)} kg',
      if (target != null) ...{
        'Günün hedefi': '${formatKg(target)} kg',
        'Hedefle fark': _signed(current.kg - target),
      },
      if (camp != null)
        'Tartı hedefine kalan': _signed(current.kg - camp.targetKg),
      'Tartıya kalan gün': ?(days == null || days < 0 ? null : '$days'),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final row in rows.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(row.key)),
                    Text(
                      row.value,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
