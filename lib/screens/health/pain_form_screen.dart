import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/back_navigation.dart';
import '../../models/pain_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/camp_provider.dart' show FighterKey;
import '../../providers/health_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

/// S21 — Ağrı bildirimi: bölge, ağrı 1–10, isteğe bağlı not.
/// Üç dokunuşta gönderilir: bölge, şiddet, Gönder.
class PainFormScreen extends ConsumerWidget {
  const PainFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final userId = ref.watch(authUserIdProvider);
    final appBar = AppBar(title: const Text('Ağrı bildirimi'));
    if (team == null || userId == null) return Scaffold(appBar: appBar);
    if (team.role != TeamRole.fighter) {
      return Scaffold(
        appBar: appBar,
        body: const EmptyState(message: 'Ağrıyı dövüşçü bildirir.'),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: AsyncView<List<InjuryCategory>>(
        value: ref.watch(injuryCategoriesProvider),
        onRetry: () => ref.invalidate(injuryCategoriesProvider),
        isEmpty: (list) => list.isEmpty,
        emptyMessage: 'Bölge listesi boş.',
        data: (categories) => _PainForm(
          key: ValueKey('${team.teamId}-$userId'),
          fighter: (teamId: team.teamId, fighterId: userId),
          categories: categories,
        ),
      ),
    );
  }
}

class _PainForm extends ConsumerStatefulWidget {
  const _PainForm({super.key, required this.fighter, required this.categories});

  final FighterKey fighter;
  final List<InjuryCategory> categories;

  @override
  ConsumerState<_PainForm> createState() => _PainFormState();
}

class _PainFormState extends ConsumerState<_PainForm> {
  final _note = TextEditingController();
  int? _categoryId;
  int? _level;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final missing = _categoryId == null
        ? 'Ağrının bölgesini seç.'
        : _level == null
        ? 'Ağrı şiddetini seç.'
        : null;
    setState(() => _error = missing);
    if (missing != null) return;

    final note = _note.text.trim();
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final close = pageCloser(context, '/home');
    try {
      await ref
          .read(healthActionsProvider)
          .reportPain(
            key: widget.fighter,
            categoryId: _categoryId!,
            painLevel: _level!,
            note: note.isEmpty ? null : note,
          );
      messenger.showSnackBar(
        const SnackBar(content: Text('Ağrı bildirimin ekibe iletildi')),
      );
      close();
    } catch (error) {
      // Form korunur (NFR-08); tekrar "Gönder" denenebilir.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Neresi ağrıyor?',
            style: Theme.of(context).textTheme.titleSmall,
          ),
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
            'Ağrı şiddeti ($minPain hafif, $maxPain dayanılmaz)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (var i = minPain; i <= maxPain; i++)
                ChoiceChip(
                  label: Text('$i'),
                  selected: _level == i,
                  onSelected: _busy
                      ? null
                      : (on) => setState(() => _level = on ? i : null),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _note,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Not (isteğe bağlı)',
              helperText: 'Ne zaman ve nasıl başladı? Tanı koymaya çalışma.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 16),
          FormError(_error),
          SubmitButton(label: 'Gönder', busy: _busy, onPressed: _send),
        ],
      ),
    );
  }
}
