import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/password_field.dart';
import '../../widgets/sign_out_button.dart';

/// S04 — Şifre sıfırlama.
///
/// İki hali vardır: e-posta isteme (normal) ve yeni şifre belirleme
/// (e-postadaki bağlantıdan uygulama açılınca).
class ForgotPasswordScreen extends ConsumerWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recovering = ref.watch(passwordRecoveryProvider);
    return recovering ? const _NewPasswordForm() : const _RequestForm();
  }
}

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm();

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return AuthFormScaffold(
        title: 'E-posta gönderildi',
        subtitle:
            'Bu adres kayıtlıysa şifre sıfırlama bağlantısı gelen kutuna '
            'düşecek. Bağlantıya telefonundan dokun.',
        children: [
          FilledButton(
            onPressed: () => context.go('/login'),
            child: const Text('Girişe dön'),
          ),
        ],
      );
    }

    return AuthFormScaffold(
      title: 'Şifremi unuttum',
      subtitle: 'E-posta adresini yaz, sana yeni şifre belirleme bağlantısı gönderelim.',
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            validator: Validators.email,
            decoration: const InputDecoration(labelText: 'E-posta'),
          ),
        ),
        const SizedBox(height: 16),
        FormError(_error),
        SubmitButton(label: 'Bağlantı gönder', busy: _busy, onPressed: _submit),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _busy ? null : () => context.go('/login'),
          child: const Text('Girişe dön'),
        ),
      ],
    );
  }
}

class _NewPasswordForm extends ConsumerStatefulWidget {
  const _NewPasswordForm();

  @override
  ConsumerState<_NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends ConsumerState<_NewPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authRepositoryProvider).updatePassword(_password.text);
      messenger.showSnackBar(const SnackBar(content: Text('Şifren güncellendi.')));
      // Bundan sonra router kullanıcıyı ana sayfaya (veya S05'e) götürür.
      ref.read(passwordRecoveryProvider.notifier).finish();
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormScaffold(
      title: 'Yeni şifre belirle',
      subtitle: 'Hesabın için yeni bir şifre yaz.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(
                controller: _password,
                label: 'Yeni şifre (en az ${Validators.minPasswordLength}, harf ve rakam)',
                enabled: !_busy,
                validator: Validators.password,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _confirm,
                label: 'Yeni şifre (tekrar)',
                enabled: !_busy,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (value) =>
                    Validators.passwordConfirmation(value, _password.text),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FormError(_error),
        SubmitButton(label: 'Şifreyi kaydet', busy: _busy, onPressed: _submit),
        const SizedBox(height: 12),
        // Vazgeçen kullanıcı bu ekranda takılı kalmasın.
        const SignOutButton(),
      ],
    );
  }
}
