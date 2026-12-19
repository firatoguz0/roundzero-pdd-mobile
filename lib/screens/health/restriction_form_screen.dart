import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/fighter.dart';
import '../../models/pain_report.dart' show canWriteRestriction;
import '../../models/sparring.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

/// S28 için yeni bayrak (`/health/restrictions/new`). Fizyo ve Baş Antrenör.
class RestrictionFormScreen extends ConsumerWidget {
  const RestrictionFormScreen({super.key, this.fighterId});

  /// Sakatlık detayından gelindiyse seçili dövüşçü.
  final String? fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Yeni bayrak'));
    if (team == null) return Scaffold(appBar: appBar);
    if (!canWriteRestriction(team.role)) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(
          message: 'Bayrağı Fizyo veya Baş Antrenör koyar.',
        ),
      );
    }
    final fighters = teamFightersProvider(team.teamId);

    return Scaffold(
      appBar: appBar,
      body: AsyncView<List<Fighter>>(
        value: ref.watch(fighters),
        onRetry: () => ref.invalidate(fighters),
        isEmpty: (list) => list.isEmpty,
        emptyMessage: 'Takımda dövüşçü yok.',
        data: (list) => _RestrictionForm(
          key: ValueKey(team.teamId),
          teamId: team.teamId,
          fighters: list,
          fighterId: list.any((f) => f.userId == fighterId) ? fighterId : null,
        ),
      ),
    );
  }
}

class _RestrictionForm extends ConsumerStatefulWidget {
  const _RestrictionForm({
    super.key,
    required this.teamId,
    required this.fighters,
    required this.fighterId,
  });

  final String teamId;
  final List<Fighter> fighters;
  final String? fighterId;

  @override
  ConsumerState<_RestrictionForm> createState() => _RestrictionFormState();
}

class _RestrictionFormState extends ConsumerState<_RestrictionForm> {
  final _note = TextEditingController();
  late String? _fighterId = widget.fighterId;
  String? _level;
  DateTime _start = DateUtils.dateOnly(DateTime.now());
  DateTime? _end;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      helpText: 'Başlangıç günü',
      initialDate: _start,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 1, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = picked;
      // Bitiş başlangıçtan önce kalamaz.
      if (_end != null && _end!.isBefore(picked)) _end = null;
    });
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      helpText: 'Bayrağın son günü',
      initialDate: _end ?? _start,
      firstDate: _start,
      lastDate: DateTime(_start.year + 2, 12, 31),
    );
    if (picked != null && mounted) setState(() => _end = picked);
  }

  Future<void> _save() async {
    if (_busy) return;
    final missing = _fighterId == null
        ? 'Dövüşçü seç.'
        : _level == null
        ? 'Seviyeyi seç.'
        : null;
    setState(() => _error = missing);
    if (missing != null) return;

    final note = _note.text.trim();
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref
          .read(healthActionsProvider)
          .createRestriction(
            teamId: widget.teamId,
            fighterId: _fighterId!,
            level: _level!,
            startsOn: _start,
            endsOn: _end,
            publicNote: note.isEmpty ? null : note,
          );
      messenger.showSnackBar(const SnackBar(content: Text('Bayrak eklendi')));
      router.canPop() ? router.pop() : router.go('/health/restrictions');
    } catch (error) {
      // Form korunur (NFR-08); tekrar "Kaydet" denenebilir.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme.titleSmall;
    final end = _end;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _fighterId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Dövüşçü'),
            items: [
              for (final f in widget.fighters)
                DropdownMenuItem(value: f.userId, child: Text(f.fullName)),
            ],
            onChanged: _busy ? null : (v) => setState(() => _fighterId = v),
          ),
          const SizedBox(height: 20),
          Text('Seviye', style: titles),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in restrictionLabels.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _level == e.key,
                  onSelected: _busy
                      ? null
                      : (on) => setState(() => _level = on ? e.key : null),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _note,
            enabled: !_busy,
            maxLength: restrictionNoteLimit,
            minLines: 2,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Açıklama (isteğe bağlı)',
              helperText: 'Tıbbi detay yazma: bu notu tüm ekip görür.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickStart,
            icon: const Icon(Icons.event),
            label: Text('Başlangıç: ${formatDate(_start)}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickEnd,
            icon: const Icon(Icons.event_available),
            label: Text(
              'Bitiş: ${end == null ? 'yok (süresiz)' : formatDate(end)}',
            ),
          ),
          if (end != null)
            TextButton(
              onPressed: _busy ? null : () => setState(() => _end = null),
              child: const Text('Bitiş tarihini kaldır'),
            ),
          const SizedBox(height: 16),
          FormError(_error),
          SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
