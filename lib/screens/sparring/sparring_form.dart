import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/sparring.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/sparring_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

/// Yeni sparring kaydı (`/sparring/new`).
class SparringFormScreen extends ConsumerWidget {
  const SparringFormScreen({super.key, this.fighterId});

  final String? fighterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Yeni sparring'));
    if (team == null) return Scaffold(appBar: appBar);
    if (!canEditSparring(team.role)) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(message: 'Sparring kaydını antrenörler girer.'),
      );
    }
    return Scaffold(
      appBar: appBar,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SparringPlanForm(teamId: team.teamId, fighterId: fighterId),
      ),
    );
  }
}

/// Kayıt alanları: yeni kayıt veya var olanı ([session]) değiştirme.
class SparringPlanForm extends ConsumerStatefulWidget {
  const SparringPlanForm({
    super.key,
    required this.teamId,
    this.fighterId,
    this.session,
  });

  final String teamId;
  final String? fighterId;
  final SparringSession? session;

  @override
  ConsumerState<SparringPlanForm> createState() => _SparringPlanFormState();
}

class _SparringPlanFormState extends ConsumerState<SparringPlanForm> {
  final _formKey = GlobalKey<FormState>();
  late final _session = widget.session;
  late final _partner = TextEditingController(
    text: _session?.partnerName ?? '',
  );
  late final _note = TextEditingController(text: _session?.note ?? '');
  late String? _fighterId = _session?.fighterId ?? widget.fighterId;
  late String? _intensity = _session?.intensity;
  late DateTime _date = _session?.date ?? DateUtils.dateOnly(DateTime.now());
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _partner.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 1),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save(String? intensity) async {
    if (_busy) return;
    final valid = _formKey.currentState!.validate();
    final missing = intensity == null ? 'Yoğunluk seç.' : null;
    setState(() => _error = missing);
    if (!valid || missing != null) return;

    final note = _note.text.trim();
    final plan = SparringPlan(
      teamId: widget.teamId,
      fighterId: _fighterId!,
      date: _date,
      partnerName: _partner.text.trim(),
      intensity: intensity!,
      note: note.isEmpty ? null : note,
    );
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(sparringActionsProvider);
    try {
      final session = _session;
      if (session == null) {
        final id = await actions.create(plan);
        messenger.showSnackBar(const SnackBar(content: Text('Kayıt eklendi')));
        // Raunt eklemek için doğrudan kayda gidilir.
        router.go('/sparring/$id');
      } else {
        await actions.update(session, plan);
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
    final fighter = _fighterId;
    final restriction = fighter == null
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
            _date,
          );
    final banned = restriction?.level == noSparring;
    final light = restriction?.level == lightContact;
    // Seçim yapılmadıysa "Hafif Temas" bayrağı hafif yoğunluk önerir.
    final intensity = _intensity ?? (light ? 'light' : null);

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
          if (restriction != null) ...[
            _RestrictionBanner(restriction),
            gap,
          ],
          TextFormField(
            controller: _partner,
            enabled: !_busy,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Partner adı yazmalısın.' : null,
            decoration: const InputDecoration(labelText: 'Partner'),
          ),
          gap,
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickDate,
            icon: const Icon(Icons.event),
            label: Text(formatDate(_date)),
          ),
          gap,
          const Text('Yoğunluk'),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            emptySelectionAllowed: true,
            segments: [
              for (final e in intensityLabels.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {?intensity},
            onSelectionChanged: _busy
                ? null
                : (v) => setState(() => _intensity = v.firstOrNull),
          ),
          if (light && intensity != null && intensity != 'light')
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Hafif temas bayrağı varken yoğunluk yüksek.'),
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
          FilledButton(
            // Yasak varken kayıt açılamaz; veritabanı da reddeder (BR-08).
            onPressed: _busy || banned ? null : () => _save(intensity),
            child: Text(
              _session == null ? 'Kaydet' : 'Değişiklikleri kaydet',
            ),
          ),
        ],
      ),
    );
  }
}

class _RestrictionBanner extends StatelessWidget {
  const _RestrictionBanner(this.restriction);

  final Restriction restriction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final banned = restriction.level == noSparring;
    return Card(
      color: colors.errorContainer,
      child: ListTile(
        leading: Icon(
          banned ? Icons.block : Icons.warning_amber,
          color: colors.onErrorContainer,
        ),
        title: Text(
          banned
              ? 'Dövüşçüde sparring yasağı var'
              : 'Hafif temas: yalnız hafif sparring',
          style: TextStyle(color: colors.onErrorContainer),
        ),
        subtitle: restriction.publicNote == null
            ? null
            : Text(
                restriction.publicNote!,
                style: TextStyle(color: colors.onErrorContainer),
              ),
      ),
    );
  }
}
