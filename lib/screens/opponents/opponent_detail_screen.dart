import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../models/fighter_profile.dart';
import '../../models/opponent.dart';
import '../../providers/opponent_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';

/// S30 — Rakip detayı / formu. [opponentId] `null` ise yeni kayıt.
///
/// Güncelleme yetkisi olmayan (dövüşçü) kaydı yalnız okur. Düğmeleri gizlemek
/// kolaylıktır; asıl kuralı veritabanı (RLS) uygular.
class OpponentDetailScreen extends ConsumerWidget {
  const OpponentDetailScreen({super.key, this.opponentId});

  final String? opponentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final permissions = ref.watch(permissionsProvider).value;
    final id = opponentId;

    Widget body;
    if (permissions == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final weightClasses =
          ref.watch(weightClassesProvider).value ?? const <WeightClass>[];
      if (id == null) {
        body = _OpponentForm(
          key: ValueKey(team.teamId),
          opponent: Opponent(
            id: '',
            version: 1,
            teamId: team.teamId,
            fullName: '',
          ),
          weightClasses: weightClasses,
          canDelete: false,
        );
      } else {
        final key = (teamId: team.teamId, id: id);
        body = AsyncView<Opponent?>(
          value: ref.watch(opponentProvider(key)),
          onRetry: () => ref.invalidate(opponentProvider(key)),
          data: (opponent) {
            if (opponent == null) {
              return const EmptyState(message: 'Rakip bulunamadı.');
            }
            if (!permissions.can('opponents', 'update')) {
              return _OpponentView(
                opponent: opponent,
                weightClasses: weightClasses,
              );
            }
            return _OpponentForm(
              // Sürüm değişirse (yenilenince) form yeni verilerle kurulur.
              key: ValueKey('${opponent.id}-${opponent.version}'),
              opponent: opponent,
              weightClasses: weightClasses,
              canDelete: permissions.can('opponents', 'delete'),
              onReload: () => ref.invalidate(opponentProvider(key)),
            );
          },
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(id == null ? 'Yeni rakip' : 'Rakip detayı'),
      ),
      body: body,
    );
  }
}

/// Salt okunur görünüm.
class _OpponentView extends StatelessWidget {
  const _OpponentView({required this.opponent, required this.weightClasses});

  final Opponent opponent;
  final List<WeightClass> weightClasses;

  @override
  Widget build(BuildContext context) {
    final weightClass = weightClasses
        .where((w) => w.id == opponent.weightClassId)
        .firstOrNull;
    final rows = {
      'Sıklet': weightClass?.name,
      'Duruş': stanceLabels[opponent.stance],
      'Reach (cm)': opponent.reachCm?.toString(),
      'Rekor': opponent.record,
      'Notlar': opponent.notes,
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(opponent.fullName, style: Theme.of(context).textTheme.titleLarge),
        for (final row in rows.entries)
          if (row.value != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(row.key),
              subtitle: Text(row.value!),
            ),
      ],
    );
  }
}

class _OpponentForm extends ConsumerStatefulWidget {
  const _OpponentForm({
    super.key,
    required this.opponent,
    required this.weightClasses,
    required this.canDelete,
    this.onReload,
  });

  final Opponent opponent;
  final List<WeightClass> weightClasses;
  final bool canDelete;
  final VoidCallback? onReload;

  @override
  ConsumerState<_OpponentForm> createState() => _OpponentFormState();
}

class _OpponentFormState extends ConsumerState<_OpponentForm> {
  final _formKey = GlobalKey<FormState>();
  late final _opponent = widget.opponent;
  late final _name = TextEditingController(text: _opponent.fullName);
  late final _reach = TextEditingController(text: '${_opponent.reachCm ?? ''}');
  late final _record = TextEditingController(text: _opponent.record ?? '');
  late final _notes = TextEditingController(text: _opponent.notes ?? '');
  late int? _weightClassId = _opponent.weightClassId;
  late String? _stance = _opponent.stance;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _reach, _record, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Kaydet ve sil için ortak akış: hata olursa yazılanlar ekranda kalır.
  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      router.go('/opponents');
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    String? textOrNull(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final updated = Opponent(
      id: _opponent.id,
      version: _opponent.version,
      teamId: _opponent.teamId,
      fullName: _name.text.trim(),
      weightClassId: _weightClassId,
      stance: _stance,
      reachCm: int.tryParse(_reach.text),
      record: textOrNull(_record),
      notes: textOrNull(_notes),
    );
    await _run(
      () => ref.read(opponentActionsProvider).save(updated),
      'Kaydedildi',
    );
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Rakibi sil',
      message: '${_opponent.fullName} silinsin mi? Bu işlem geri alınamaz.',
      confirmLabel: 'Sil',
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(opponentActionsProvider).delete(_opponent),
      'Rakip silindi',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      // Kaydırınca alanlar silinmesin diye tüm form tek seferde kurulur.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Rakip adı zorunlu.' : null,
              decoration: const InputDecoration(labelText: 'Ad soyad'),
            ),
            const SizedBox(height: 12),
            // Sıklet listesi sonradan gelirse alan seçili değerle yeniden kurulur.
            DropdownButtonFormField<int?>(
              key: ValueKey(widget.weightClasses.length),
              initialValue: widget.weightClasses.isEmpty
                  ? null
                  : _weightClassId,
              decoration: const InputDecoration(labelText: 'Sıklet'),
              items: [
                const DropdownMenuItem(child: Text('Belirtilmedi')),
                for (final w in widget.weightClasses)
                  DropdownMenuItem(value: w.id, child: Text(w.name)),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _weightClassId = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _stance,
              decoration: const InputDecoration(labelText: 'Duruş'),
              items: [
                const DropdownMenuItem(child: Text('Belirtilmedi')),
                for (final e in stanceLabels.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: _busy ? null : (v) => setState(() => _stance = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reach,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: Validators.reachCm,
              decoration: const InputDecoration(
                labelText: 'Reach (cm)',
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _record,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Rekor',
                hintText: 'Örn. 12-3-0',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              enabled: !_busy,
              minLines: 3,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Notlar'),
            ),
            const SizedBox(height: 24),
            FormError(_error),
            if (_error == 'Kayıt değişti, yenile.' && widget.onReload != null)
              TextButton.icon(
                onPressed: widget.onReload,
                icon: const Icon(Icons.refresh),
                label: const Text('Yenile (yazdıkların silinir)'),
              ),
            SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
            if (widget.canDelete) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Sil'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
