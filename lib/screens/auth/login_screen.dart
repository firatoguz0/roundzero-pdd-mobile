import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/password_field.dart';

/// S02 — Giriş.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text, password: _password.text);
      // Başarılı girişte ekranı router değiştirir (oturum durumu değişti).
    } catch (error) {
      // Hata olursa yazılanlar korunur; kullanıcı düzeltip tekrar dener.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormScaffold(
      header: const BrandHeader(),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: Validators.email,
                decoration: const InputDecoration(labelText: 'E-posta'),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: 'Şifre',
                enabled: !_busy,
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                // Girişte yalnız boş olmasın; uzunluk kuralı kayıtta aranır.
                validator: (value) =>
                    (value ?? '').isEmpty ? 'Şifreni gir.' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FormError(_error),
        SubmitButton(label: 'Giriş yap', busy: _busy, onPressed: _submit),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _busy ? null : () => context.push('/register'),
          child: const Text('Kayıt ol'),
        ),
        TextButton(
          onPressed: _busy ? null : () => context.push('/forgot'),
          child: const Text('Şifremi unuttum'),
        ),
      ],
    );
  }
}
