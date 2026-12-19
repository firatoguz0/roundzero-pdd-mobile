import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart' show formatDate;
import '../../models/pain_report.dart';
import '../../providers/fighter_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/empty_state.dart';

/// S27 — Sakatlık detayı: kayıt ve güncelleme zaman çizelgesi. Fizyo
/// güncelleme ekler; Baş Antrenör ve dövüşçü yalnız okur.
class InjuryDetailScreen extends ConsumerWidget {
  const InjuryDetailScreen({super.key, required this.injuryId});

  final String injuryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    final appBar = AppBar(title: const Text('Sakatlık detayı'));
    if (team == null) return Scaffold(appBar: appBar);
    final key = (teamId: team.teamId, id: injuryId);
    final canWrite = canWriteInjury(team.role);

    return Scaffold(
      appBar: appBar,
      body: AsyncView<Injury?>(
        value: ref.watch(injuryProvider(key)),
        onRetry: () => ref.invalidate(injuryProvider(key)),
        isEmpty: (injury) => injury == null,
        emptyMessage: 'Sakatlık bulunamadı.',
        data: (injury) => _Detail(
          injury: injury!,
          // Dövüşçü kendi kaydını görür; ad yalnız ekip için gerekir.
          name: ref
              .watch(teamFightersProvider(team.teamId))
              .value
              ?.where((f) => f.userId == injury.fighterId)
              .firstOrNull
              ?.fullName,
          canWrite: canWrite,
          canFlag: canWriteRestriction(team.role),
        ),
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({
    required this.injury,
    required this.name,
    required this.canWrite,
    required this.canFlag,
  });

  final Injury injury;
  final String? name;
  final bool canWrite;

  /// Bayrak koyabilir (Fizyo ve Baş Antrenör).
  final bool canFlag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updates = injuryUpdatesProvider(injury.id);
    final titles = Theme.of(context).textTheme.titleMedium;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            title: Text([?name, injury.categoryName].join(' · ')),
            subtitle: Text(
              'Şiddet ${injury.severity}/$maxSeverity\n'
              'Olay tarihi: ${formatDate(injury.occurredOn)}'
              '${injury.diagnosisNote == null ? '' : '\n${injury.diagnosisNote}'}',
            ),
            isThreeLine: true,
            trailing: Chip(
              label: Text(injuryStatusLabels[injury.status] ?? injury.status),
            ),
          ),
        ),
        if (canFlag) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push(
              '/health/restrictions/new?fighter=${injury.fighterId}',
            ),
            icon: const Icon(Icons.flag_circle_outlined),
            label: const Text('Bayrak koy'),
          ),
        ],
        const SizedBox(height: 16),
        Text('Güncellemeler', style: titles),
        const SizedBox(height: 8),
        ref
            .watch(updates)
            .when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Column(
                children: [
                  Text(AppFailure.from(error).message),
                  TextButton(
                    onPressed: () => ref.invalidate(updates),
                    child: const Text('Tekrar dene'),
                  ),
                ],
              ),
              data: (list) => list.isEmpty
                  ? const EmptyState(message: 'Henüz güncelleme yok')
                  : Column(
                      children: [
                        for (final u in list)
                          Card(
                            child: ListTile(
                              title: Text(
                                injuryStatusLabels[u.status] ?? u.status,
                              ),
                              subtitle: Text(
                                '${formatPainTime(u.createdAt)}\n${u.note}',
                              ),
                              isThreeLine: true,
                            ),
                          ),
                      ],
                    ),
            ),
        if (canWrite) ...[
          const SizedBox(height: 16),
          Text('Güncelleme ekle', style: titles),
          const SizedBox(height: 8),
          _UpdateForm(
            key: ValueKey(injury.id),
            injuryId: injury.id,
            initialStatus: injury.status,
          ),
        ],
      ],
    );
  }
}

class _UpdateForm extends ConsumerStatefulWidget {
  const _UpdateForm({
    super.key,
    required this.injuryId,
    required this.initialStatus,
  });

  final String injuryId;
  final String initialStatus;

  @override
  ConsumerState<_UpdateForm> createState() => _UpdateFormState();
}

class _UpdateFormState extends ConsumerState<_UpdateForm> {
  final _note = TextEditingController();
  late String _status = widget.initialStatus;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final note = _note.text.trim();
    if (note.isEmpty) {
      setState(() => _error = 'Güncelleme notu yaz.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(healthActionsProvider)
          .addUpdate(injuryId: widget.injuryId, status: _status, note: note);
      _note.clear();
      messenger.showSnackBar(const SnackBar(content: Text('Güncelleme eklendi')));
    } catch (error) {
      // Not korunur (NFR-08); tekrar "Ekle" denenebilir.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            for (final e in injuryStatusLabels.entries)
              ButtonSegment(value: e.key, label: Text(e.value)),
          ],
          selected: {_status},
          onSelectionChanged: _busy
              ? null
              : (v) => setState(() => _status = v.first),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          enabled: !_busy,
          minLines: 2,
          maxLines: 4,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Not'),
        ),
        const SizedBox(height: 8),
        FormError(_error),
        SubmitButton(label: 'Ekle', busy: _busy, onPressed: _save),
      ],
    );
  }
}
