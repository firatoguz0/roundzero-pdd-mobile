import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart';
import '../../providers/camp_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

/// S18 (düzenleme): kamp tarihleri, hedef kilo, not ve haftalık hedefler.
class CampEditScreen extends ConsumerWidget {
  const CampEditScreen({super.key, required this.campId});

  final String campId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final key = (teamId: team.teamId, id: campId);

    return Scaffold(
      appBar: AppBar(title: const Text('Kampı düzenle')),
      body: AsyncView<FightCamp?>(
        value: ref.watch(campProvider(key)),
        onRetry: () => ref.invalidate(campProvider(key)),
        data: (camp) {
          if (camp == null) {
            return const EmptyState(message: 'Kamp bulunamadı.');
          }
          if (!camp.isOpen) {
            return const EmptyState(message: 'Kapanmış kamp değiştirilemez.');
          }
          return _EditForm(
            // Sürüm değişirse (yenilenince) form yeni verilerle kurulur.
            key: ValueKey('${camp.id}-${camp.version}'),
            camp: camp,
            onReload: () => ref.invalidate(campProvider(key)),
          );
        },
      ),
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({super.key, required this.camp, required this.onReload});

  final FightCamp camp;
  final VoidCallback onReload;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _start = widget.camp.startDate;
  late DateTime _end = widget.camp.endDate;
  late final _targetKg = TextEditingController(
    text: formatKg(widget.camp.targetKg),
  );
  late final _notes = TextEditingController(text: widget.camp.notes ?? '');

  /// Tarih → formda yazan kilo.
  late Map<DateTime, String> _targets = {
    for (final t in widget.camp.targets) t.date: formatKg(t.kg),
  };

  /// Hedefler yeniden önerilince alanlar yeni değerle kurulsun.
  int _generation = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _targetKg.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    DateTime current,
    void Function(DateTime) onPicked,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(current.year - 1),
      lastDate: DateTime(current.year + 3),
    );
    if (picked != null && mounted) setState(() => onPicked(picked));
  }

  void _suggest() {
    final targetKg = parseKg(_targetKg.text);
    if (targetKg == null) return;
    setState(() {
      _targets = {
        for (final t in suggestTargets(
          start: _start,
          end: _end,
          startKg: widget.camp.startKg,
          targetKg: targetKg,
        ))
          t.date: formatKg(t.kg),
      };
      _generation++;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    final valid = _formKey.currentState!.validate();
    final dateError = _end.isBefore(_start)
        ? 'Bitiş tarihi başlangıçtan önce olamaz.'
        : null;
    setState(() => _error = dateError);
    if (!valid || dateError != null) return;

    final notes = _notes.text.trim();
    final changes = CampChanges(
      campId: widget.camp.id,
      version: widget.camp.version,
      startDate: _start,
      endDate: _end,
      targetKg: parseKg(_targetKg.text)!,
      notes: notes.isEmpty ? null : notes,
      targets: [
        for (final e in _targets.entries)
          WeightTarget(e.key, parseKg(e.value)!),
      ],
    );
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref.read(campActionsProvider).update(changes);
      messenger.showSnackBar(const SnackBar(content: Text('Kaydedildi')));
      router.go('/camps/${widget.camp.id}');
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dateButton('Başlangıç', _start, (d) => _start = d),
            gap,
            _dateButton('Bitiş', _end, (d) => _end = d),
            gap,
            TextFormField(
              controller: _targetKg,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: validateKg,
              decoration: const InputDecoration(labelText: 'Hedef kilo (kg)'),
            ),
            gap,
            TextFormField(
              controller: _notes,
              enabled: !_busy,
              minLines: 2,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Not'),
            ),
            const SizedBox(height: 24),
            Text(
              'Haftalık hedefler',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TextButton.icon(
              onPressed: _busy ? null : _suggest,
              icon: const Icon(Icons.refresh),
              label: const Text('Hedefleri yeniden öner'),
            ),
            for (final date in _targets.keys)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextFormField(
                  key: ValueKey('$_generation-${isoDate(date)}'),
                  initialValue: _targets[date],
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: validateKg,
                  onChanged: (v) => _targets[date] = v,
                  decoration: InputDecoration(
                    labelText: '${formatDate(date)} (kg)',
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FormError(_error),
            if (_error == 'Kayıt değişti, yenile.')
              TextButton.icon(
                onPressed: widget.onReload,
                icon: const Icon(Icons.refresh),
                label: const Text('Yenile (yazdıkların silinir)'),
              ),
            SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }

  Widget _dateButton(
    String label,
    DateTime value,
    void Function(DateTime) onPicked,
  ) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : () => _pickDate(value, onPicked),
      icon: const Icon(Icons.event),
      label: Text('$label: ${formatDate(value)}'),
    );
  }
}
