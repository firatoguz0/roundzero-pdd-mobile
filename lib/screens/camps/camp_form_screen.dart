import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/router/back_navigation.dart';
import '../../models/fight_camp.dart';
import '../../models/fighter.dart';
import '../../models/fighter_profile.dart';
import '../../models/opponent.dart';
import '../../providers/camp_provider.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/opponent_provider.dart' show weightClassesProvider;
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';
import 'cut_fields.dart';

/// S18 — Kamp formu (yalnız Baş Antrenör): dövüşçü, rakip, maç, kamp ve
/// haftalık kilo hedefleri. [fighterId] verilirse dövüşçü seçili gelir.
class CampFormScreen extends ConsumerWidget {
  const CampFormScreen({super.key, this.fighterId});

  final String? fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final fighters = teamFightersProvider(team.teamId);
    final opponents = opponentChoicesProvider(team.teamId);
    final values = (
      ref.watch(fighters),
      ref.watch(opponents),
      ref.watch(weightClassesProvider),
    );

    // Üç listeden biri hata verirse o gösterilir; hepsi gelince form kurulur.
    final combined = switch (values) {
      (
        AsyncData(value: final f),
        AsyncData(value: final o),
        AsyncData(value: final w),
      ) =>
        AsyncData((f, o, w)),
      (AsyncError(:final error, :final stackTrace), _, _) ||
      (_, AsyncError(:final error, :final stackTrace), _) ||
      (
        _,
        _,
        AsyncError(:final error, :final stackTrace),
      ) => AsyncError<(List<Fighter>, List<Opponent>, List<WeightClass>)>(
        error,
        stackTrace,
      ),
      _ =>
        const AsyncLoading<
          (List<Fighter>, List<Opponent>, List<WeightClass>)
        >(),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Kamp formu')),
      body: AsyncView<(List<Fighter>, List<Opponent>, List<WeightClass>)>(
        value: combined,
        onRetry: () {
          ref.invalidate(fighters);
          ref.invalidate(opponents);
          ref.invalidate(weightClassesProvider);
        },
        data: (data) {
          final (fighterList, opponentList, classes) = data;
          if (fighterList.isEmpty) {
            return const EmptyState(
              message: 'Takımda dövüşçü yok. Davet koduyla dövüşçü ekle.',
            );
          }
          if (opponentList.isEmpty) {
            return const EmptyState(
              message: 'Rakip eklenmemiş. Önce ana sayfadan rakip ekle.',
            );
          }
          return _CampForm(
            key: ValueKey('${team.teamId}-$fighterId'),
            teamId: team.teamId,
            fighters: fighterList,
            opponents: opponentList,
            weightClasses: classes,
            initialFighterId: fighterId,
          );
        },
      ),
    );
  }
}

class _CampForm extends ConsumerStatefulWidget {
  const _CampForm({
    super.key,
    required this.teamId,
    required this.fighters,
    required this.opponents,
    required this.weightClasses,
    this.initialFighterId,
  });

  final String teamId;
  final List<Fighter> fighters;
  final List<Opponent> opponents;
  final List<WeightClass> weightClasses;
  final String? initialFighterId;

  @override
  ConsumerState<_CampForm> createState() => _CampFormState();
}

class _CampFormState extends ConsumerState<_CampForm> {
  final _formKey = GlobalKey<FormState>();
  final _event = TextEditingController();
  final _startKg = TextEditingController();
  final _targetKg = TextEditingController();
  final _cutKg = TextEditingController();

  bool _cut = false;

  /// Elle seçilmediyse kesme, bitişten 3 gün önce başlar.
  DateTime? _cutDate;

  String? _fighterId;
  String? _opponentId;
  int? _weightClassId;
  int _rounds = 3;
  DateTime? _fightDate;
  DateTime _start = DateUtils.dateOnly(DateTime.now());
  DateTime? _end;

  /// Kullanıcının elle değiştirdiği hedefler (tarih → yazılan metin).
  final _overrides = <DateTime, String>{};

  /// Hedef kilo elle yazıldıysa sıklet değişince üzerine yazılmaz.
  bool _targetEdited = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.fighters
        .where((f) => f.userId == widget.initialFighterId)
        .firstOrNull;
    if (initial != null) _selectFighter(initial.userId);
  }

  @override
  void dispose() {
    for (final c in [_event, _startKg, _targetKg, _cutKg]) {
      c.dispose();
    }
    super.dispose();
  }

  void _selectFighter(String? userId) {
    _fighterId = userId;
    final weightClass = widget.fighters
        .where((f) => f.userId == userId)
        .firstOrNull
        ?.profile
        .weightClassId;
    if (weightClass != null) _selectWeightClass(weightClass);
  }

  /// Hedef kilo varsayılanı sıklet limitidir (BR-04).
  void _selectWeightClass(int? id) {
    _weightClassId = id;
    final limit = widget.weightClasses
        .where((w) => w.id == id)
        .firstOrNull
        ?.limitKg;
    if (limit != null && !_targetEdited) _targetKg.text = formatKg(limit);
  }

  DateTime? get _cutStart =>
      !_cut || _end == null ? null : _cutDate ?? defaultCutStart(_end!);

  bool _isCutDay(DateTime date) =>
      _cutStart != null && isoDate(date) == isoDate(_cutStart!);

  List<WeightTarget> get _suggested {
    final startKg = parseKg(_startKg.text);
    final targetKg = parseKg(_targetKg.text);
    final end = _end;
    if (startKg == null || targetKg == null || end == null) return const [];
    return suggestTargets(
      start: _start,
      end: end,
      startKg: startKg,
      targetKg: targetKg,
      cutStart: _cutStart,
      cutKg: _cut ? parseKg(_cutKg.text) : null,
    );
  }

  Future<void> _pickDate(
    DateTime? current,
    void Function(DateTime) onPicked,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 3),
    );
    if (picked != null && mounted) setState(() => onPicked(picked));
  }

  Future<void> _save() async {
    if (_busy) return;
    final valid = _formKey.currentState!.validate();
    final end = _end;
    final String? dateError = _fightDate == null || end == null
        ? 'Maç ve bitiş tarihini seç.'
        : end.isBefore(_start)
        ? 'Bitiş tarihi başlangıçtan önce olamaz.'
        : _cut
        ? cutDateError(_start, end, _cutStart!)
        : null;
    setState(() => _error = dateError);
    if (!valid || dateError != null) return;

    final camp = NewCamp(
      teamId: widget.teamId,
      fighterId: _fighterId!,
      opponentId: _opponentId!,
      weightClassId: _weightClassId!,
      eventName: _event.text.trim(),
      fightDate: _fightDate!,
      rounds: _rounds,
      startDate: _start,
      endDate: end!,
      startKg: parseKg(_startKg.text)!,
      targetKg: parseKg(_targetKg.text)!,
      cutStart: _cutStart,
      cutKg: _cut ? parseKg(_cutKg.text) : null,
      targets: applyCut(
        [
          for (final t in _suggested)
            WeightTarget(t.date, parseKg(_overrides[t.date]) ?? t.kg),
        ],
        end: end,
        cutStart: _cutStart,
        cutKg: _cut ? parseKg(_cutKg.text) : null,
      ),
    );
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final close = pageCloser(context, '/camps');
    try {
      await ref.read(campActionsProvider).create(camp);
      messenger.showSnackBar(const SnackBar(content: Text('Kamp açıldı')));
      close();
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme.titleMedium;
    const gap = SizedBox(height: 12);
    final targets = _suggested;
    // Seçili rakip bu arada silindiyse seçim boşalır.
    if (!widget.opponents.any((o) => o.id == _opponentId)) _opponentId = null;

    return Form(
      key: _formKey,
      // Kaydırınca alanlar silinmesin diye tüm form tek seferde kurulur.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _fighterId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Dövüşçü'),
              validator: (v) => v == null ? 'Dövüşçü seç.' : null,
              items: [
                for (final f in widget.fighters)
                  DropdownMenuItem(value: f.userId, child: Text(f.fullName)),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _selectFighter(v)),
            ),
            gap,
            DropdownButtonFormField<String>(
              // Liste değişince alan güncel seçenekler ve seçimle kurulur.
              key: ValueKey(
                'opponents-${widget.opponents.map((o) => o.id).join()}',
              ),
              initialValue: _opponentId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Rakip'),
              validator: (v) => v == null ? 'Rakip seç.' : null,
              items: [
                for (final o in widget.opponents)
                  DropdownMenuItem(value: o.id, child: Text(o.fullName)),
              ],
              onChanged: _busy ? null : (v) => _opponentId = v,
            ),
            const SizedBox(height: 24),
            Text('Maç', style: titles),
            gap,
            TextFormField(
              controller: _event,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Organizasyon adı zorunlu.' : null,
              decoration: const InputDecoration(labelText: 'Organizasyon adı'),
            ),
            gap,
            _dateButton('Maç tarihi', _fightDate, (date) {
              // Bitiş tarihi ayrıca seçilmediyse maç günüdür.
              if (_end == null || _end == _fightDate) _end = date;
              _fightDate = date;
            }),
            gap,
            DropdownButtonFormField<int>(
              // Dövüşçü seçilince sıklet dolar; alan yeni değerle kurulur.
              key: ValueKey('class-$_weightClassId'),
              initialValue: _weightClassId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Sıklet'),
              validator: (v) => v == null ? 'Sıklet seç.' : null,
              items: [
                for (final w in widget.weightClasses)
                  DropdownMenuItem(
                    value: w.id,
                    child: Text('${w.name} (${formatKg(w.limitKg)} kg)'),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _selectWeightClass(v)),
            ),
            gap,
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 3, label: Text('3 raunt')),
                ButtonSegment(value: 5, label: Text('5 raunt')),
              ],
              selected: {_rounds},
              onSelectionChanged: _busy
                  ? null
                  : (v) => setState(() => _rounds = v.first),
            ),
            const SizedBox(height: 24),
            Text('Kamp', style: titles),
            gap,
            _dateButton('Başlangıç', _start, (date) => _start = date),
            gap,
            _dateButton('Bitiş (tartı günü)', _end, (date) => _end = date),
            gap,
            _kgField(_startKg, 'Başlangıç kilosu (kg)'),
            gap,
            _kgField(
              _targetKg,
              'Hedef kilo (kg)',
              onChanged: () => _targetEdited = true,
            ),
            gap,
            CutFields(
              enabled: _cut,
              onEnabled: (v) => setState(() => _cut = v),
              kg: _cutKg,
              validator: (v) => validateCutKg(
                v,
                parseKg(_startKg.text),
                parseKg(_targetKg.text),
              ),
              onKgChanged: () => setState(() {}),
              date: _cutStart,
              onPickDate: () => _pickDate(_cutStart, (d) => _cutDate = d),
              busy: _busy,
            ),
            const SizedBox(height: 24),
            Text('Haftalık hedefler', style: titles),
            gap,
            if (targets.isEmpty)
              const Text('Tarihleri ve kiloları girince öneri burada çıkar.'),
            for (final t in targets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextFormField(
                  // Öneri değişince alan yeni öneriyle kurulur.
                  key: ValueKey('${isoDate(t.date)}-${t.kg}'),
                  initialValue: _isCutDay(t.date)
                      ? formatKg(t.kg)
                      : _overrides[t.date] ?? formatKg(t.kg),
                  // Kesme başlangıcının hedefi kesme kilosudur.
                  enabled: !_busy && !_isCutDay(t.date),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: validateKg,
                  onChanged: (v) => _overrides[t.date] = v,
                  decoration: InputDecoration(
                    labelText: '${formatDate(t.date)} (kg)',
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FormError(_error),
            SubmitButton(label: 'Kampı aç', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }

  Widget _dateButton(
    String label,
    DateTime? value,
    void Function(DateTime) onPicked,
  ) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : () => _pickDate(value, onPicked),
      icon: const Icon(Icons.event),
      label: Text('$label: ${value == null ? 'Seç' : formatDate(value)}'),
    );
  }

  Widget _kgField(
    TextEditingController controller,
    String label, {
    VoidCallback? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validateKg,
      // Hedef önerileri yazdıkça yenilensin.
      onChanged: (_) => setState(() => onChanged?.call()),
      decoration: InputDecoration(labelText: label),
    );
  }
}
