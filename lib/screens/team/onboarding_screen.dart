import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../providers/profile_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/sign_out_button.dart';

/// S05 — Takım kur / Koda katıl.
///
/// İki yol vardır: davet koduyla katılmak (rol kodun rolüdür) veya yeni takım
/// kurmak (kuran Baş Antrenör olur). Takımsız kullanıcı buradan geçmiş
/// kayıtlarına (FR-35) ve Ayarlar'a girer, çıkış yapar; takımı olan kullanıcı
/// "Takım ekle" ile gelmişse geri okuyla döner.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _joinKey = GlobalKey<FormState>();
  final _createKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _teamName = TextEditingController();

  bool _busy = false;
  String? _joinError;
  String? _createError;

  @override
  void dispose() {
    _code.dispose();
    _teamName.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_busy || !_joinKey.currentState!.validate()) return;
    await _run(
      () => ref.read(teamActionsProvider).join(_code.text),
      (message) => _joinError = message,
    );
  }

  Future<void> _create() async {
    if (_busy || !_createKey.currentState!.validate()) return;
    await _run(
      () => ref.read(teamActionsProvider).create(_teamName.text),
      (message) => _createError = message,
    );
  }

  /// İşlemi çalıştırır; başarılıysa ana sayfaya gider, değilse hatayı yazar.
  Future<void> _run(
    Future<void> Function() action,
    void Function(String message) showError,
  ) async {
    setState(() {
      _busy = true;
      _joinError = null;
      _createError = null;
    });
    try {
      await action();
      if (mounted) context.go('/home');
    } catch (error) {
      if (mounted) {
        setState(() => showError(AppFailure.from(error).message));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(currentProfileProvider).value?.firstName;
    final memberships = ref.watch(membershipsProvider).value ?? const [];
    final hasTeam = memberships.isNotEmpty;
    // Kuran Baş Antrenör olur; kişi yalnız bir takımda Baş Antrenör olabilir.
    final canCreate = !memberships.any((m) => m.role == TeamRole.headCoach);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: hasTeam
          ? AppBar(
              leading: BackButton(onPressed: () => context.go('/home')),
              title: const Text('Takım ekle'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!hasTeam) ...[
                    Text(
                      name == null ? 'Hoş geldin' : 'Hoş geldin $name',
                      style: text.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text('Davet kodun var mı?', style: text.titleMedium),
                  const SizedBox(height: 16),
                  Form(
                    key: _joinKey,
                    child: TextFormField(
                      controller: _code,
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      maxLength: Validators.inviteCodeLength,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp('[A-Za-z0-9]'),
                        ),
                        _UpperCaseFormatter(),
                      ],
                      validator: Validators.inviteCode,
                      onChanged: (_) {
                        if (_joinError != null) {
                          setState(() => _joinError = null);
                        }
                      },
                      onFieldSubmitted: (_) => _join(),
                      decoration: InputDecoration(
                        labelText: 'Davet kodu',
                        errorText: _joinError,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SubmitButton(
                    label: 'Takıma katıl',
                    busy: _busy,
                    onPressed: _join,
                  ),
                  if (canCreate) ...[
                    const SizedBox(height: 24),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('veya'),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _createKey,
                      child: TextFormField(
                        controller: _teamName,
                        enabled: !_busy,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        validator: Validators.teamName,
                        onChanged: (_) {
                          if (_createError != null) {
                            setState(() => _createError = null);
                          }
                        },
                        onFieldSubmitted: (_) => _create(),
                        decoration: InputDecoration(
                          labelText: 'Yeni takımın adı',
                          errorText: _createError,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _busy ? null : _create,
                      child: const Text('Yeni takım kur'),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Zaten bir takımda Baş Antrenörsün; yeni takım kuramazsın.',
                    ),
                  ],
                  if (!hasTeam) ...[
                    const SizedBox(height: 32),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: _busy
                              ? null
                              : () => context.push('/reports'),
                          icon: const Icon(Icons.history),
                          label: const Text('Geçmiş kayıtlarım'),
                        ),
                        TextButton.icon(
                          onPressed: _busy
                              ? null
                              : () => context.push('/settings'),
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Ayarlar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const SignOutButton(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yazılan harfleri büyütür (kodlar büyük harfle üretilir).
class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
