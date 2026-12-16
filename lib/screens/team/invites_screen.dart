import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../models/team_invite.dart';
import '../../providers/repository_providers.dart';
import '../../providers/team_provider.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/error_state.dart';

/// S12 — Davet kodları (yalnız Baş Antrenör): üret, kopyala, paylaş, iptal et.
class InvitesScreen extends ConsumerStatefulWidget {
  const InvitesScreen({super.key});

  @override
  ConsumerState<InvitesScreen> createState() => _InvitesScreenState();
}

class _InvitesScreenState extends ConsumerState<InvitesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _days = TextEditingController(text: '7');
  final _uses = TextEditingController(text: '1');
  TeamRole _role = TeamRole.fighter;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _days.dispose();
    _uses.dispose();
    super.dispose();
  }

  /// İşlemi çalıştırır; hatayı formun altına yazar.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create(String teamId) async {
    if (_busy || !_formKey.currentState!.validate()) return;
    await _run(
      () => ref.read(teamActionsProvider).createInvite(
        teamId: teamId,
        role: _role,
        days: int.parse(_days.text),
        maxUses: int.parse(_uses.text),
      ),
    );
  }

  Future<void> _revoke(String teamId, TeamInvite invite) async {
    final ok = await confirmAction(
      context,
      title: 'Kodu iptal et',
      message: '${invite.code} kodu bir daha kullanılamayacak.',
      confirmLabel: 'İptal et',
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(teamActionsProvider).revokeInvite(teamId, invite.id),
    );
  }

  Future<void> _copy(TeamInvite invite) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: invite.code));
    messenger.showSnackBar(const SnackBar(content: Text('Kopyalandı')));
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(activeTeamProvider).value;
    if (team == null) return const Scaffold();
    final invites = ref.watch(teamInvitesProvider(team.teamId));
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Davet kodları')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<TeamRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  // Baş Antrenör kodu üretilemez (docs/06).
                  items: [
                    for (final role in TeamRole.values)
                      if (role != TeamRole.headCoach)
                        DropdownMenuItem(value: role, child: Text(role.label)),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _role = value!),
                ),
                const SizedBox(height: 12),
                _numberField(_days, 'Süre (1–30 gün)', 30),
                const SizedBox(height: 12),
                _numberField(_uses, 'Kullanım sayısı (1–50)', 50),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormError(_error),
          SubmitButton(
            label: 'Kod üret',
            busy: _busy,
            onPressed: () => _create(team.teamId),
          ),
          const SizedBox(height: 24),
          Text('Aktif kodlar', style: text.titleMedium),
          const SizedBox(height: 8),
          ...invites.when(
            loading: () => const [Center(child: CircularProgressIndicator())],
            error: (error, _) => [
              ErrorState(
                message: AppFailure.from(error).message,
                onRetry: () => ref.invalidate(teamInvitesProvider(team.teamId)),
              ),
            ],
            data: (all) {
              final active = all
                  .where((i) => i.isActive(DateTime.now()))
                  .toList();
              if (active.isEmpty) {
                return const [Text('Aktif davet kodu yok.')];
              }
              return [
                for (final invite in active)
                  _inviteCard(team.teamId, team.teamName, invite),
              ];
            },
          ),
        ],
      ),
    );
  }

  Widget _numberField(TextEditingController controller, String label, int max) {
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (value) => Validators.intRange(value, 1, max),
      decoration: InputDecoration(labelText: label),
    );
  }

  Widget _inviteCard(String teamId, String teamName, TeamInvite invite) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(invite.code, style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              '${invite.role.label} · ${invite.usedCount}/${invite.maxUses} '
              'kullanıldı · son gün ${invite.expiryLabel}',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _copy(invite),
                  icon: const Icon(Icons.copy),
                  label: const Text('Kopyala'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(shareTextProvider)(invite.shareText(teamName)),
                  icon: const Icon(Icons.share),
                  label: const Text('Paylaş'),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _revoke(teamId, invite),
                  child: const Text('İptal et'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
