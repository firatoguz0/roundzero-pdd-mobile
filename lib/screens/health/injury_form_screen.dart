import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/fighter.dart';
import '../../models/pain_report.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

typedef _FormData = ({List<Fighter> fighters, List<InjuryCategory> categories});

/// S27 için yeni sakatlık kaydı (`/health/injuries/new`). Yalnız Fizyo.
class InjuryFormScreen extends ConsumerWidget {
  const InjuryFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Yeni sakatlık'));
    if (team == null) return Scaffold(appBar: appBar);
    if (!canWriteInjury(team.role)) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(message: 'Sakatlık kaydını Fizyo açar.'),
      );
    }

    final fighters = ref.watch(teamFightersProvider(team.teamId));
    final categories = ref.watch(injuryCategoriesProvider);
    final error = fighters.error ?? categories.error;
    final AsyncValue<_FormData> data = error != null
        ? AsyncError(error, StackTrace.empty)
        : fighters.value == null || categories.value == null
        ? const AsyncLoading()
        : AsyncData((fighters: fighters.value!, categories: categories.value!));

    return Scaffold(
      appBar: appBar,
      body: AsyncView<_FormData>(
        value: data,
        onRetry: () {
          ref.invalidate(teamFightersProvider(team.teamId));
          ref.invalidate(injuryCategoriesProvider);
        },
        isEmpty: (d) => d.fighters.isEmpty,
        emptyMessage: 'Takımda dövüşçü yok.',
        data: (d) => _InjuryForm(
          key: ValueKey(team.teamId),
          teamId: team.teamId,
          fighters: d.fighters,
          categories: d.categories,
        ),
      ),
    );
  }
}

class _InjuryForm extends ConsumerStatefulWidget {
  const _InjuryForm({
    super.key,
    required this.teamId,
    required this.fighters,
    required this.categories,
  });

  final String teamId;
  final List<Fighter> fighters;
  final List<InjuryCategory> categories;

  @override
  ConsumerState<_InjuryForm> createState() => _InjuryFormState();
}

class _InjuryFormState extends ConsumerState<_InjuryForm> {
  final _diagnosis = TextEditingController();
  String? _fighterId;
  int? _categoryId;
  int? _severity;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _diagnosis.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 2),
      lastDate: today,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_busy) return;
    final missing = _fighterId == null
        ? 'Dövüşçü seç.'
        : _categoryId == null
        ? 'Sakatlığın bölgesini seç.'
        : _severity == null
        ? 'Şiddeti seç.'
        : null;
    setState(() => _error = missing);
    if (missing != null) return;

    final note = _diagnosis.text.trim();
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final id = await ref
          .read(healthActionsProvider)
          .createInjury(
            teamId: widget.teamId,
            fighterId: _fighterId!,
            categoryId: _categoryId!,
            severity: _severity!,
            occurredOn: _date,
            diagnosisNote: note.isEmpty ? null : note,
          );
      messenger.showSnackBar(const SnackBar(content: Text('Sakatlık kaydedildi')));
      router.pushReplacement('/health/injuries/$id');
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
          Text('Bölge', style: titles),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in widget.categories)
                ChoiceChip(
                  label: Text(c.name),
                  selected: _categoryId == c.id,
                  onSelected: _busy
                      ? null
                      : (on) => setState(() => _categoryId = on ? c.id : null),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Şiddet ($minSeverity hafif, $maxSeverity ağır)',
            style: titles,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var i = minSeverity; i <= maxSeverity; i++)
                ChoiceChip(
                  label: Text('$i'),
                  selected: _severity == i,
                  onSelected: _busy
                      ? null
                      : (on) => setState(() => _severity = on ? i : null),
                ),
            ],
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickDate,
            icon: const Icon(Icons.event),
            label: Text('Olay tarihi: ${formatDate(_date)}'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _diagnosis,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Teşhis notu (isteğe bağlı)',
              helperText:
                  'Yalnız sağlık ekibi ve dövüşçü görür; Branş Antrenörü görmez.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 16),
          FormError(_error),
          SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
