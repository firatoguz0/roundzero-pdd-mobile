import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../providers/profile_provider.dart';
import '../../repositories/team_repository.dart';
import '../../providers/team_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/sign_out_button.dart';

/// S08 — Ayarlar: tema, şifre değiştir, çıkış, takımdan ayrıl, hesabı sil (iki adımlı onay).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  String? _error;

  /// Ayrılma ve silme pencerelerindeki hatırlatma (FR-38).
  ({String hint, String label, VoidCallback open}) get _reportsLink => (
    hint: 'Kamp raporlarını saklamak istersen önce PDF olarak indir.',
    label: 'Raporlar',
    open: () => context.push('/reports'),
  );

  Future<void> _leave(String teamId, String teamName) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final LeaveOutcome outcome;
    try {
      outcome = await ref.read(teamActionsProvider).leaveOutcome(teamId);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppFailure.from(error).message;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final ok = await confirmAction(
      context,
      title: outcome == LeaveOutcome.deleteTeam
          ? 'Takımı sil'
          : 'Takımdan ayrıl',
      message: switch (outcome) {
        LeaveOutcome.leave =>
          '$teamName takımından ayrılacaksın. Geri dönmek için yeni davet '
              'kodu gerekir.',
        LeaveOutcome.closeTeam =>
          'Takımda başka kimse kalmadı. $teamName boş kalacak ve davet kodları '
              'iptal edilecek; eski üyelerin kayıtları korunur. Takım bir daha '
              'açılamaz ve sen de takım verilerine erişemezsin.',
        LeaveOutcome.deleteTeam =>
          'Takımda senden başka kimse olmadı. $teamName ve tüm kayıtları '
              'kalıcı olarak silinecek. Bu işlem geri alınamaz.',
      },
      confirmLabel: outcome == LeaveOutcome.deleteTeam ? 'Takımı sil' : 'Ayrıl',
      link: _reportsLink,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final router = GoRouter.of(context);
    try {
      final hasTeam = await ref.read(teamActionsProvider).leave(teamId);
      router.go(hasTeam ? '/home' : '/onboarding');
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount() async {
    final first = await confirmAction(
      context,
      title: 'Hesabı sil',
      message:
          'Profilin, takım üyeliklerin ve sana ait sportif ve sağlık kayıtları '
          'silinecek.',
      confirmLabel: 'Devam',
      link: _reportsLink,
    );
    if (!first || !mounted) return;
    final second = await confirmAction(
      context,
      title: 'Emin misin?',
      message: 'Bu işlem geri alınamaz.',
      confirmLabel: 'Hesabımı sil',
    );
    if (!second || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(profileActionsProvider).deleteAccount();
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(activeTeamProvider).value;
    final mode = ref.watch(themeModeProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/profile'),
        ),
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Tema', style: text.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.dark, label: Text('Koyu')),
              ButtonSegment(value: ThemeMode.light, label: Text('Açık')),
            ],
            selected: {mode},
            onSelectionChanged: (selected) =>
                ref.read(themeModeProvider.notifier).select(selected.first),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => context.push('/settings/password'),
            icon: const Icon(Icons.lock_outline),
            label: const Text('Şifre değiştir'),
          ),
          const SizedBox(height: 12),
          const SignOutButton(),
          if (team != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _leave(team.teamId, team.teamName),
              icon: const Icon(Icons.group_remove_outlined),
              label: Text('${team.teamName} takımından ayrıl'),
            ),
          ],
          const SizedBox(height: 32),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _busy ? null : _deleteAccount,
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Hesabı sil'),
          ),
          const SizedBox(height: 12),
          FormError(_error),
        ],
      ),
    );
  }
}
