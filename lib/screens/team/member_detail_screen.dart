import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/router/back_navigation.dart';
import '../../models/team_member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';

/// S11 — Üye detayı (yalnız Baş Antrenör): ekip rolü, branş, takımdan çıkarma.
class MemberDetailScreen extends ConsumerWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final members = ref.watch(teamMembersProvider(team.teamId));

    return Scaffold(
      appBar: AppBar(title: const Text('Üye detayı')),
      body: AsyncView<List<TeamMember>>(
        value: members,
        onRetry: () => ref.invalidate(teamMembersProvider(team.teamId)),
        data: (list) {
          final member = list.where((m) => m.id == memberId).firstOrNull;
          if (member == null) {
            return const EmptyState(message: 'Üye bulunamadı.');
          }
          return _MemberForm(
            key: ValueKey(member.id),
            teamId: team.teamId,
            member: member,
          );
        },
      ),
    );
  }
}

class _MemberForm extends ConsumerStatefulWidget {
  const _MemberForm({super.key, required this.teamId, required this.member});

  final String teamId;
  final TeamMember member;

  @override
  ConsumerState<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends ConsumerState<_MemberForm> {
  late TeamRole _role = widget.member.role;

  /// Listede olmayan (kaldırılmış) branş boş sayılır; açılır liste çökmez.
  late String? _discipline =
      disciplineLabels.containsKey(widget.member.discipline)
      ? widget.member.discipline
      : null;
  bool _busy = false;
  String? _error;

  Future<void> _apply({required bool remove}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final close = pageCloser(context, '/team');
    try {
      await ref
          .read(teamActionsProvider)
          .manageMember(
            teamId: widget.teamId,
            member: widget.member,
            role: remove ? widget.member.role : _role,
            discipline: _role == TeamRole.assistantCoach ? _discipline : null,
            remove: remove,
          );
      messenger.showSnackBar(
        SnackBar(content: Text(remove ? 'Üye çıkarıldı' : 'Kaydedildi')),
      );
      close();
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final isSelf = widget.member.userId == ref.read(authUserIdProvider);
    if (isSelf && _role != widget.member.role) {
      final ok = await confirmAction(
        context,
        title: 'Kendi rolünü değiştir',
        message: 'Baş Antrenör yetkilerini kaybedeceksin.',
        confirmLabel: 'Değiştir',
      );
      if (!ok || !mounted) return;
    }
    await _apply(remove: false);
  }

  Future<void> _remove() async {
    final ok = await confirmAction(
      context,
      title: 'Takımdan çıkar',
      message: '${widget.member.fullName} takımdan çıkarılsın mı?',
      confirmLabel: 'Çıkar',
    );
    if (ok && mounted) await _apply(remove: true);
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final isFighter = member.role == TeamRole.fighter;
    final isSelf = member.userId == ref.watch(authUserIdProvider);
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(member.fullName, style: text.titleLarge),
        if (member.phone != null) SelectableText(member.phone!),
        const SizedBox(height: 16),
        if (isFighter)
          const Text(
            'Dövüşçü. Dövüşçü ile ekip rolü arasında dönüşüm yapılamaz: '
            'üyeyi çıkarıp yeni davet koduyla ekle.',
          )
        else ...[
          DropdownButtonFormField<TeamRole>(
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Rol'),
            items: [
              for (final role in TeamRole.values)
                if (role != TeamRole.fighter)
                  DropdownMenuItem(value: role, child: Text(role.label)),
            ],
            onChanged: _busy ? null : (value) => setState(() => _role = value!),
          ),
          if (_role == TeamRole.assistantCoach) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _discipline,
              decoration: const InputDecoration(labelText: 'Branş'),
              items: [
                for (final entry in disciplineLabels.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _discipline = value),
            ),
          ],
        ],
        const SizedBox(height: 24),
        FormError(_error),
        if (!isFighter)
          SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
        // Kendini çıkarma yoktur; takımdan ayrılma Ayarlar'dadır (S08).
        if (!isSelf) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _remove,
            icon: const Icon(Icons.person_remove_outlined),
            label: const Text('Takımdan çıkar'),
          ),
        ],
      ],
    );
  }
}
