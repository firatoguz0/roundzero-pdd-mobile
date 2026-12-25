import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/sparring.dart';
import '../../models/training_session.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/sparring_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/training_provider.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/restriction_banner.dart';

/// S23 — Yeni antrenman planı (`/training/new`).
class TrainingFormScreen extends ConsumerWidget {
  const TrainingFormScreen({super.key, this.fighterId});

  final String? fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Yeni antrenman'));
    if (team == null) return Scaffold(appBar: appBar);
    if (plannableTypes(team.role, team.discipline).isEmpty) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(message: 'Antrenmanı antrenörler planlar.'),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: TrainingPlanForm(
          teamId: team.teamId,
          role: team.role,
          discipline: team.discipline,
          fighterId: fighterId,
        ),
      ),
    );
  }
}

/// Plan alanları: yeni kayıt veya var olan planı ([session]) değiştirme.
class TrainingPlanForm extends ConsumerStatefulWidget {
  const TrainingPlanForm({
    super.key,
    required this.teamId,
    required this.role,
    this.discipline,
    this.fighterId,
    this.session,
  });

  final String teamId;
  final TeamRole role;
  final String? discipline;
  final String? fighterId;
  final TrainingSession? session;

  @override
  ConsumerState<TrainingPlanForm> createState() => _TrainingPlanFormState();
}

class _TrainingPlanFormState extends ConsumerState<TrainingPlanForm> {
  final _formKey = GlobalKey<FormState>();
  late final _session = widget.session;
  late final _allowed = [
    for (final type in trainingTypeLabels.keys)
      if (plannableTypes(widget.role, widget.discipline).contains(type)) type,
  ];
  late final _title = TextEditingController(text: _session?.title ?? '');
  late final _duration = TextEditingController(
    text: '${_session?.durationMin ?? 60}',
  );
  late final _note = TextEditingController(text: _session?.coachNote ?? '');
  late String? _fighterId = _session?.fighterId ?? widget.fighterId;
  late String? _type =
      _session?.type ?? (_allowed.length == 1 ? _allowed.first : null);
  late DateTime _when = _session?.scheduledAt ?? _defaultTime();
  bool _busy = false;
  String? _error;

  /// Varsayılan: bugün 18.00.
  static DateTime _defaultTime() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 18);
  }

  @override
  void dispose() {
    for (final c in [_title, _duration, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    // Geçmiş güne plan yapılmaz ve taşınmaz (BR-15). Eski antrenman
    // düzenlenirken yalnız kendi günü seçili kalabilir.
    final original = _session == null
        ? null
        : DateUtils.dateOnly(_session.scheduledAt);
    bool allowed(DateTime day) => !day.isBefore(today) || day == original;
    final day = DateUtils.dateOnly(_when);
    final picked = await showDatePicker(
      context: context,
      initialDate: allowed(day) ? day : today,
      firstDate: original != null && original.isBefore(today)
          ? original
          : today,
      lastDate: DateTime(today.year + 2),
      selectableDayPredicate: allowed,
    );
    if (picked == null || !mounted) return;
    setState(
      () => _when = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _when.hour,
        _when.minute,
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _when = DateTime(
        _when.year,
        _when.month,
        _when.day,
        picked.hour,
        picked.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final note = _note.text.trim();
    final plan = TrainingPlan(
      teamId: widget.teamId,
      fighterId: _fighterId!,
      type: _type!,
      title: _title.text.trim(),
      scheduledAt: _when,
      durationMin: int.parse(_duration.text.trim()),
      coachNote: note.isEmpty ? null : note,
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(trainingActionsProvider);
    try {
      final session = _session;
      if (session == null) {
        await actions.create(plan);
        messenger.showSnackBar(const SnackBar(content: Text('Plan eklendi')));
        router.canPop() ? router.pop() : router.go('/training');
      } else {
        await actions.updatePlan(session, plan);
        messenger.showSnackBar(const SnackBar(content: Text('Kaydedildi')));
      }
    } catch (error) {
      // Form korunur; tekrar denenebilir.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    final chooseFighter = _session == null && widget.fighterId == null;
    final fighters = chooseFighter
        ? ref.watch(teamFightersProvider(widget.teamId)).value ?? const []
        : const [];
    // Yalnız uyarır, planı engellemez: yasak o güne kadar kalkabilir.
    final fighter = _fighterId;
    final restriction = _type != 'sparring' || fighter == null
        ? null
        : restrictionOn(
            ref
                    .watch(
                      fighterRestrictionsProvider((
                        teamId: widget.teamId,
                        fighterId: fighter,
                      )),
                    )
                    .value ??
                const [],
            _when,
          );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chooseFighter) ...[
            DropdownButtonFormField<String>(
              key: ValueKey('fighters-${fighters.length}'),
              initialValue: _fighterId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Dövüşçü'),
              validator: (v) => v == null ? 'Dövüşçü seç.' : null,
              items: [
                for (final f in fighters)
                  DropdownMenuItem(value: f.userId, child: Text(f.fullName)),
              ],
              onChanged: _busy ? null : (v) => setState(() => _fighterId = v),
            ),
            gap,
          ],
          DropdownButtonFormField<String>(
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tür'),
            validator: (v) => v == null ? 'Tür seç.' : null,
            items: [
              for (final type in _allowed)
                DropdownMenuItem(
                  value: type,
                  child: Text(trainingTypeLabels[type]!),
                ),
            ],
            onChanged: _busy ? null : (v) => setState(() => _type = v),
          ),
          gap,
          if (restriction != null) ...[
            RestrictionBanner(
              restriction,
              title: restriction.level == noSparring
                  ? 'Bu tarihte sparring yasağı var'
                  : 'Hafif temas: yalnız hafif sparring',
            ),
            gap,
          ],
          TextFormField(
            controller: _title,
            enabled: !_busy,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Başlık yazmalısın.' : null,
            decoration: const InputDecoration(
              labelText: 'Başlık',
              hintText: 'Örn. Takedown savunması',
            ),
          ),
          gap,
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickDate,
                  icon: const Icon(Icons.event),
                  label: Text(formatDate(_when)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickTime,
                  icon: const Icon(Icons.access_time),
                  label: Text(DateFormat('HH:mm').format(_when)),
                ),
              ),
            ],
          ),
          gap,
          TextFormField(
            controller: _duration,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            validator: validateDuration,
            decoration: const InputDecoration(labelText: 'Süre (dakika)'),
          ),
          gap,
          TextFormField(
            controller: _note,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Antrenör notu'),
          ),
          const SizedBox(height: 16),
          FormError(_error),
          SubmitButton(
            label: _session == null ? 'Kaydet' : 'Değişiklikleri kaydet',
            busy: _busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
