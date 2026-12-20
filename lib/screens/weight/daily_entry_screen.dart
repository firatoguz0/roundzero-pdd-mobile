import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/daily_entry.dart';
import '../../models/fight_camp.dart';
import '../../providers/auth_provider.dart';
import '../../providers/camp_provider.dart' show FighterKey;
import '../../providers/team_provider.dart';
import '../../providers/weight_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

/// S20 — Günlük giriş: sabah/akşam tartısı, uyku, yorgunluk, su, not.
class DailyEntryScreen extends ConsumerWidget {
  const DailyEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final userId = ref.watch(authUserIdProvider);
    final appBar = AppBar(title: const Text('Günlük giriş'));
    if (team == null || userId == null) return Scaffold(appBar: appBar);
    if (team.role != TeamRole.fighter) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(message: 'Günlük girişi dövüşçü yapar.'),
      );
    }
    final key = (teamId: team.teamId, fighterId: userId);

    return Scaffold(
      appBar: appBar,
      body: AsyncView<TodayEntry>(
        value: ref.watch(todayEntryProvider(key)),
        onRetry: () => ref.invalidate(todayEntryProvider(key)),
        data: (entry) => _DailyForm(
          key: ValueKey('${team.teamId}-$userId'),
          fighter: key,
          entry: entry,
        ),
      ),
    );
  }
}

class _DailyForm extends ConsumerStatefulWidget {
  const _DailyForm({super.key, required this.fighter, required this.entry});

  final FighterKey fighter;
  final TodayEntry entry;

  @override
  ConsumerState<_DailyForm> createState() => _DailyFormState();
}

class _DailyFormState extends ConsumerState<_DailyForm> {
  final _formKey = GlobalKey<FormState>();
  late String _period = defaultPeriod(DateTime.now());
  late final _kg = TextEditingController(text: _savedKg(_period));
  late final _sleep = TextEditingController(
    text: _number(widget.entry.checkin?.sleepH),
  );
  late final _water = TextEditingController(
    text: _number(widget.entry.checkin?.waterL),
  );
  late final _note = TextEditingController(
    text: widget.entry.checkin?.note ?? '',
  );
  late int? _fatigue = widget.entry.checkin?.fatigue;
  bool _busy = false;
  String? _error;

  String _savedKg(String period) => _number(widget.entry.weights[period]);

  static String _number(double? value) => value == null ? '' : formatKg(value);

  @override
  void dispose() {
    for (final c in [_kg, _sleep, _water, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Boş bırakılabilen sayı alanı; virgül de kabul edilir.
  static String? _optional(String? value, int max) {
    if ((value ?? '').trim().isEmpty) return null;
    final number = parseKg(value);
    return number == null || number < 0 || number > max
        ? '0 ile $max arasında olmalı.'
        : null;
  }

  /// Kamp yokken kilo boş bırakılabilir; yazılırsa aralık denetlenir.
  static String? _optionalKg(String? value) =>
      (value ?? '').trim().isEmpty ? null : validateKg(value);

  Future<void> _save() async {
    if (_busy) return;
    final valid = _formKey.currentState!.validate();
    final missing = _fatigue == null ? 'Yorgunluk seç.' : null;
    setState(() => _error = missing);
    if (!valid || missing != null) return;

    final note = _note.text.trim();
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref
          .read(dailyActionsProvider)
          .save(
            key: widget.fighter,
            date: widget.entry.date,
            period: _period,
            kg: parseKg(_kg.text),
            checkin: DailyCheckin(
              fatigue: _fatigue!,
              sleepH: parseKg(_sleep.text),
              waterL: parseKg(_water.text),
              note: note.isEmpty ? null : note,
            ),
          );
      messenger.showSnackBar(const SnackBar(content: Text('Kaydedildi')));
      router.canPop() ? router.pop() : router.go('/home');
    } catch (error) {
      // Form korunur (NFR-08); tekrar "Kaydet" denebilir.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    final saved = widget.entry.weights[_period] != null;

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(formatDate(widget.entry.date)),
            gap,
            SegmentedButton<String>(
              segments: [
                for (final e in periodLabels.entries)
                  ButtonSegment(value: e.key, label: Text(e.value)),
              ],
              selected: {_period},
              onSelectionChanged: _busy
                  ? null
                  : (v) => setState(() {
                      _period = v.first;
                      _kg.text = _savedKg(_period);
                    }),
            ),
            gap,
            TextFormField(
              controller: _kg,
              enabled: !_busy,
              keyboardType: decimal,
              validator: widget.entry.hasCamp ? validateKg : _optionalKg,
              decoration: InputDecoration(
                labelText: widget.entry.hasCamp
                    ? 'Kilo (kg)'
                    : 'Kilo (kg, isteğe bağlı)',
                helperText: saved
                    ? 'Bu tartı girilmiş; kaydedersen güncellenir.'
                    : null,
              ),
            ),
            gap,
            TextFormField(
              controller: _sleep,
              enabled: !_busy,
              keyboardType: decimal,
              validator: (v) => _optional(v, 24),
              decoration: const InputDecoration(labelText: 'Uyku (saat)'),
            ),
            gap,
            const Text('Yorgunluk (1 dinç, 5 çok yorgun)'),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              showSelectedIcon: false,
              emptySelectionAllowed: true,
              segments: [
                for (var i = 1; i <= 5; i++)
                  ButtonSegment(value: i, label: Text('$i')),
              ],
              selected: {?_fatigue},
              onSelectionChanged: _busy
                  ? null
                  : (v) => setState(() => _fatigue = v.firstOrNull),
            ),
            gap,
            TextFormField(
              controller: _water,
              enabled: !_busy,
              keyboardType: decimal,
              validator: (v) => _optional(v, 15),
              decoration: const InputDecoration(labelText: 'Su (litre)'),
            ),
            gap,
            TextFormField(
              controller: _note,
              enabled: !_busy,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Not'),
            ),
            const SizedBox(height: 16),
            FormError(_error),
            SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
