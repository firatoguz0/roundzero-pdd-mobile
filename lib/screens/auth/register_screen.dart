import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/password_field.dart';

/// S03 — Kayıt + sağlık verisi için açık rıza.
///
/// Kayıtta rol seçilmez; takıma girerken (S05) davet kodu rolü belirler.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _consent = false; // işaretsiz gelir
  bool _consentMissing = false;
  bool _busy = false;
  bool _needsEmailConfirmation = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final formOk = _formKey.currentState!.validate();
    setState(() => _consentMissing = !_consent);
    if (!formOk || !_consent) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final signedIn = await ref
          .read(authRepositoryProvider)
          .signUp(
            email: _email.text,
            password: _password.text,
            fullName: _name.text,
            healthConsent: _consent,
          );
      // Oturum açıldıysa ekranı router değiştirir (takımsız → S05).
      if (!signedIn && mounted) {
        setState(() => _needsEmailConfirmation = true);
      }
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_needsEmailConfirmation) return _buildEmailSent(context);

    final scheme = Theme.of(context).colorScheme;
    return AuthFormScaffold(
      header: const BrandHeaderSmall(),
      title: 'Kayıt ol',
      subtitle: 'Hesabını oluştur. Takıma sonra katılacaksın.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                enabled: !_busy,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                validator: Validators.fullName,
                decoration: const InputDecoration(labelText: 'Ad soyad'),
              ),
              const SizedBox(height: 16),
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
                label: 'Şifre (en az ${Validators.minPasswordLength}, harf ve rakam)',
                enabled: !_busy,
                validator: Validators.password,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _confirm,
                label: 'Şifre (tekrar)',
                enabled: !_busy,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    Validators.passwordConfirmation(value, _password.text),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _consent,
          onChanged: _busy
              ? null
              : (value) => setState(() {
                  _consent = value ?? false;
                  if (_consent) _consentMissing = false;
                }),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Kilo, ağrı ve sakatlık gibi sağlık verilerimin takım ekibim '
            'tarafından işlenmesine açık rıza veriyorum.',
          ),
        ),
        if (_consentMissing)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Kayıt için açık rıza vermen gerekiyor.',
              style: TextStyle(color: scheme.error),
            ),
          ),
        const SizedBox(height: 8),
        FormError(_error),
        SubmitButton(label: 'Kayıt ol', busy: _busy, onPressed: _submit),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _busy ? null : () => context.go('/login'),
          child: const Text('Zaten hesabım var'),
        ),
      ],
    );
  }

  /// Supabase'de "Confirm email" açıksa kayıttan sonra oturum hemen gelmez.
  Widget _buildEmailSent(BuildContext context) {
    return AuthFormScaffold(
      header: const BrandHeaderSmall(),
      title: 'E-postanı doğrula',
      subtitle:
          'Hesabın oluşturuldu. ${_email.text.trim()} adresine bir doğrulama '
          'bağlantısı gönderdik. Bağlantıya dokunduktan sonra giriş yapabilirsin.',
      children: [
        FilledButton(
          onPressed: () => context.go('/login'),
          child: const Text('Girişe git'),
        ),
      ],
    );
  }
}
