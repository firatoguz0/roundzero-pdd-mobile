import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/training_session.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/training_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import 'training_form.dart';
import 'training_week_view.dart' show trainingTypeIcons;
import 'well_done_dialog.dart';

/// S23 — Antrenman detayı. Planlayan rol planı değiştirir veya iptal eder;
/// dövüşçü tamamlandı/kaçırıldı, RPE ve not girer; diğerleri okur.
class TrainingDetailScreen extends ConsumerWidget {
  const TrainingDetailScreen({super.key, required this.trainingId});

  final String trainingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Antrenman detayı'));
    if (team == null) return Scaffold(appBar: appBar);
    final key = (teamId: team.teamId, id: trainingId);

    return Scaffold(
      appBar: appBar,
      body: AsyncView<TrainingSession?>(
        value: ref.watch(trainingSessionProvider(key)),
        onRetry: () => ref.invalidate(trainingSessionProvider(key)),
        data: (session) {
          if (session == null) {
            return const EmptyState(message: 'Antrenman bulunamadı.');
          }
          final canPlan =
              !session.isCancelled &&
              (plannableTypes(
                    team.role,
                    team.discipline,
                  ).contains(session.type) ||
                  // Sparring türündeki eski planı iptal edebilsin.
                  team.role == TeamRole.headCoach);
          // İşaretlenmiş antrenman antrenöre kilitlidir (BR-16).
          final locked = session.isReported;
          final canReport =
              !session.isCancelled && team.role == TeamRole.fighter;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Info(session: session, teamId: team.teamId, role: team.role),
              if (canReport) ...[
                const SizedBox(height: 16),
                if (session.canBeReported(DateTime.now()))
                  _ReportForm(
                    // Kayıt yenilenince form yeni sürümle kurulur.
                    key: ValueKey('${session.id}-${session.version}'),
                    teamId: team.teamId,
                    session: session,
                  )
                else
                  Text(
                    'Antrenman bitince (${_endText(session.endsAt)}) '
                    'değerlendirebilirsin.',
                    textAlign: TextAlign.center,
                  ),
              ],
              if (canPlan && locked) ...[
                const SizedBox(height: 16),
                const Text(
                  'Dövüşçü bu antrenmanı işaretledi, artık değiştirilemez. '
                  'Tekrarı için takvimden yeni plan ekle.',
                  textAlign: TextAlign.center,
                ),
              ],
              if (canPlan && !locked) ...[
                const SizedBox(height: 16),
                Text(
                  'Planı değiştir',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TrainingPlanForm(
                  key: ValueKey('${session.id}-${session.version}'),
                  teamId: team.teamId,
                  role: team.role,
                  discipline: team.discipline,
                  session: session,
                ),
                const SizedBox(height: 8),
                _CancelButton(session: session),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Bugün bitiyorsa yalnız saat, değilse tarih ve saat.
String _endText(DateTime end) {
  final time = DateFormat('HH:mm').format(end);
  return DateUtils.isSameDay(end, DateTime.now())
      ? time
      : '${formatDate(end)} $time';
}

class _Info extends ConsumerWidget {
  const _Info({
    required this.session,
    required this.teamId,
    required this.role,
  });

  final TrainingSession session;
  final String teamId;
  final TeamRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = session;
    final fighterName = role == TeamRole.fighter
        ? null
        : ref
              .watch(teamFightersProvider(teamId))
              .value
              ?.where((f) => f.userId == s.fighterId)
              .firstOrNull
              ?.fullName;
    final rows = {
      'Dövüşçü': ?fighterName,
      'Tür': trainingTypeLabels[s.type] ?? s.type,
      'Zaman':
          '${formatDate(s.scheduledAt)} ${DateFormat('HH:mm').format(s.scheduledAt)}',
      'Süre': '${s.durationMin} dk',
      'Durum': s.statusLabel(DateTime.now()),
      if (s.rpe != null) 'RPE': '${s.rpe}',
      if (s.coachNote != null) 'Antrenör notu': s.coachNote!,
      if (s.fighterNote != null) 'Dövüşçü notu': s.fighterNote!,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(trainingTypeIcons[s.type]),
              title: Text(
                s.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final row in rows.entries)
              ListTile(
                dense: true,
                title: Text(row.key),
                subtitle: Text(row.value),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dövüşçünün değerlendirmesi: durum, RPE (yalnız tamamlandıysa) ve not.
class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({super.key, required this.teamId, required this.session});

  final String teamId;
  final TrainingSession session;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  late String? _status = switch (widget.session.status) {
    'completed' || 'missed' => widget.session.status,
    _ => null,
  };
  late int? _rpe = widget.session.rpe;
  late final _note = TextEditingController(
    text: widget.session.fighterNote ?? '',
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final status = _status;
    final missing = status == null
        ? 'Tamamlandı mı, kaçırıldı mı seç.'
        : status == 'completed' && _rpe == null
        ? 'Ne kadar zorlandığını (RPE) seç.'
        : null;
    setState(() => _error = missing);
    if (missing != null) return;

    final note = _note.text.trim();
    setState(() => _busy = true);
    // Kayıttan sonra form yeni sürümle yeniden kurulur; gerekenler önceden alınır.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final actions = ref.read(trainingActionsProvider);
    final session = widget.session;
    final teamId = widget.teamId;
    try {
      await actions.report(
        session,
        status: status!,
        rpe: _rpe,
        note: note.isEmpty ? null : note,
      );
      // Kart yalnız ilk "Tamamlandı"da; düzeltmede kısa mesaj yeter.
      if (status == 'completed' && session.status != 'completed') {
        final progress = await actions.weekProgress(teamId, session);
        if (!navigator.mounted) return;
        await showDialog<void>(
          context: navigator.context,
          builder: (_) => WellDoneDialog(progress: progress),
        );
      } else {
        messenger.showSnackBar(const SnackBar(content: Text('Kaydedildi')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Antrenmanı değerlendir',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          emptySelectionAllowed: true,
          segments: const [
            ButtonSegment(value: 'completed', label: Text('Tamamlandı')),
            ButtonSegment(value: 'missed', label: Text('Kaçırıldı')),
          ],
          selected: {?_status},
          onSelectionChanged: _busy
              ? null
              : (v) => setState(() => _status = v.firstOrNull),
        ),
        if (_status == 'completed') ...[
          const SizedBox(height: 12),
          const Text('RPE: ne kadar zorlandın? (1 çok hafif, 10 en zor)'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 1; i <= 10; i++)
                ChoiceChip(
                  label: Text('$i'),
                  selected: _rpe == i,
                  onSelected: _busy
                      ? null
                      : (on) => setState(() => _rpe = on ? i : null),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        TextFormField(
          controller: _note,
          enabled: !_busy,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Notun'),
        ),
        const SizedBox(height: 16),
        FormError(_error),
        SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
      ],
    );
  }
}

class _CancelButton extends ConsumerStatefulWidget {
  const _CancelButton({required this.session});

  final TrainingSession session;

  @override
  ConsumerState<_CancelButton> createState() => _CancelButtonState();
}

class _CancelButtonState extends ConsumerState<_CancelButton> {
  bool _busy = false;

  Future<void> _cancel() async {
    final ok = await confirmAction(
      context,
      title: 'Antrenman iptal edilsin mi?',
      message: 'İptal edilen antrenman değiştirilemez.',
      confirmLabel: 'İptal et',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(trainingActionsProvider).cancel(widget.session);
      messenger.showSnackBar(
        const SnackBar(content: Text('Antrenman iptal edildi')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(error).message)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: _busy ? null : _cancel,
    child: const Text('Antrenmanı iptal et'),
  );
}
