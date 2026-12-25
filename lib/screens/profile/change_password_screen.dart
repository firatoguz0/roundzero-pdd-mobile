import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/password_field.dart';

/// S08 — Şifre değiştir (`/settings/password`). Mevcut şifre sorulur: açık
/// kalan telefonu eline alan biri hesabı ele geçiremesin.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go('/settings');

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(current: _current.text, next: _password.text);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Şifren değişti. Diğer cihazlardaki oturumlar kapanır.',
          ),
        ),
      );
      if (mounted) _close();
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _close),
        title: const Text('Şifre değiştir'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(
                controller: _current,
                label: 'Mevcut şifre',
                enabled: !_busy,
                validator: (value) =>
                    (value ?? '').isEmpty ? 'Mevcut şifreni yaz.' : null,
              ),
              gap,
              PasswordField(
                controller: _password,
                label:
                    'Yeni şifre (en az ${Validators.minPasswordLength}, harf ve rakam)',
                enabled: !_busy,
                validator: (value) =>
                    Validators.password(value) ??
                    (value == _current.text
                        ? 'Yeni şifre eskisinden farklı olmalı.'
                        : null),
              ),
              gap,
              PasswordField(
                controller: _confirm,
                label: 'Yeni şifre (tekrar)',
                enabled: !_busy,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                validator: (value) =>
                    Validators.passwordConfirmation(value, _password.text),
              ),
              gap,
              FormError(_error),
              SubmitButton(
                label: 'Şifreyi değiştir',
                busy: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
