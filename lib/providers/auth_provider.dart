import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'repository_providers.dart';

/// Supabase oturum olayları (giriş, çıkış, jeton yenileme, şifre sıfırlama).
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).authChanges(),
);

/// Oturum açık kullanıcının kimliği; çıkış yapılmışsa `null`.
///
/// Kullanıcıya bağlı tüm provider'lar bunu izler. Kimlik değişince (çıkış veya
/// başka hesaba giriş) hepsi baştan hesaplanır; böylece önceki kullanıcının
/// verisi önbellekte kalmaz (docs/03: "çıkışta önbellek temizlenir").
final authUserIdProvider = Provider<String?>((ref) {
  ref.watch(authStateProvider); // her oturum olayında yeniden değerlendir
  return ref.watch(authRepositoryProvider).currentUserId;
});

/// Kullanıcı şifre sıfırlama bağlantısıyla geldi ve yeni şifre belirliyor.
/// Bu sırada oturum açıktır ama uygulama ana sayfaya geçmemelidir.
class PasswordRecoveryMode extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(authStateProvider, (_, next) {
      final event = next.value?.event;
      if (event == AuthChangeEvent.passwordRecovery) state = true;
      if (event == AuthChangeEvent.signedOut) state = false;
    });
    // Olay, bu provider oluşmadan önce gelmiş olabilir.
    return ref.read(authStateProvider).value?.event ==
        AuthChangeEvent.passwordRecovery;
  }

  void finish() => state = false;
}

final passwordRecoveryProvider = NotifierProvider<PasswordRecoveryMode, bool>(
  PasswordRecoveryMode.new,
);
