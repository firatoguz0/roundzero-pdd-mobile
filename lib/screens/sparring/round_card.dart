import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../models/sparring.dart';
import '../../providers/sparring_provider.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';

/// Bir rauntun sayaçları, puanı ve notu. Değişiklikler "Kaydet" ile yazılır.
/// [editable] değilse (dövüşçü) salt okunurdur.
class RoundCard extends ConsumerStatefulWidget {
  const RoundCard({super.key, required this.round, required this.editable});

  final SparringRound round;
  final bool editable;

  @override
  ConsumerState<RoundCard> createState() => _RoundCardState();
}

class _RoundCardState extends ConsumerState<RoundCard> {
  late final _counts = <String, int>{
    'Vurulan darbe': widget.round.strikesLanded,
    'Yenilen darbe': widget.round.strikesAbsorbed,
    'Yapılan takedown': widget.round.takedownsLanded,
    'Yenilen takedown': widget.round.takedownsConceded,
    'Submission denemesi': widget.round.subAttempts,
  };
  late int? _rating = widget.round.rating;
  late final _note = TextEditingController(text: widget.round.note ?? '');
  bool _dirty = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _dirty = true;
  });

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      if (mounted) setState(() => _dirty = false);
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() {
    final note = _note.text.trim();
    final r = widget.round;
    return _run(
      () => ref
          .read(sparringActionsProvider)
          .updateRound(
            SparringRound(
              id: r.id,
              version: r.version,
              roundNo: r.roundNo,
              strikesLanded: _counts['Vurulan darbe']!,
              strikesAbsorbed: _counts['Yenilen darbe']!,
              takedownsLanded: _counts['Yapılan takedown']!,
              takedownsConceded: _counts['Yenilen takedown']!,
              subAttempts: _counts['Submission denemesi']!,
              rating: _rating,
              note: note.isEmpty ? null : note,
            ),
          ),
      'Raunt kaydedildi',
    );
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Raunt silinsin mi?',
      message: '${widget.round.roundNo}. rauntun kayıtları silinir.',
      confirmLabel: 'Sil',
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(sparringActionsProvider).deleteRound(widget.round.id),
      'Raunt silindi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final editable = widget.editable;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.round.roundNo}. raunt',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (editable)
                  IconButton(
                    tooltip: 'Raundu sil',
                    onPressed: _busy ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            for (final label in _counts.keys)
              _Counter(
                label: label,
                value: _counts[label]!,
                editable: editable && !_busy,
                onChanged: (v) => _change(() => _counts[label] = v),
              ),
            if (editable) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                initialValue: _rating,
                decoration: const InputDecoration(labelText: 'Puan (1–10)'),
                items: [
                  const DropdownMenuItem(child: Text('Puan yok')),
                  for (var i = 1; i <= 10; i++)
                    DropdownMenuItem(value: i, child: Text('$i')),
                ],
                onChanged: _busy ? null : (v) => _change(() => _rating = v),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                enabled: !_busy,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => _change(() {}),
                decoration: const InputDecoration(labelText: 'Raunt notu'),
              ),
              const SizedBox(height: 8),
              FormError(_error),
              FilledButton(
                onPressed: _busy || !_dirty ? null : _save,
                child: const Text('Raundu kaydet'),
              ),
            ] else ...[
              if (_rating != null) Text('Puan: $_rating'),
              if (widget.round.note != null) Text(widget.round.note!),
            ],
          ],
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.editable,
    required this.onChanged,
  });

  final String label;
  final int value;
  final bool editable;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        if (editable)
          IconButton(
            tooltip: '$label azalt',
            onPressed: value > 0 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (editable)
          IconButton(
            tooltip: '$label artır',
            onPressed: () => onChanged(value + 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
      ],
    );
  }
}
