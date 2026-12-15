import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/env.dart';
import 'secure_session_storage.dart';

/// Hangi derin bağlantının oturum kurabileceğine karar verir.
///
/// Yalnız şifre sıfırlama e-postasındaki `roundzero://reset?code=...` kabul
/// edilir. `supabase_flutter`'ın varsayılan kuralı adreste `access_token`
/// görürse oturumu doğrudan kurar; kötü niyetli bir bağlantı
/// (`roundzero://reset#access_token=<saldırganın jetonu>...`) kurbanı sessizce
/// saldırganın hesabına geçirebilirdi. `code` ise yalnız bu telefonda üretilen
/// PKCE doğrulayıcısıyla eşleşirse işe yarar; dışarıdan üretilemez.
bool isPasswordResetLink(Uri uri) {
  if (uri.scheme != 'roundzero' || uri.host != 'reset') return false;

  final Map<String, String> fragment;
  try {
    fragment = uri.fragment.isEmpty
        ? const {}
        : Uri.splitQueryString(uri.fragment);
  } on FormatException {
    return false; // bozuk bağlantı: oturum kurma
  }
  final hasAccessToken =
      uri.queryParameters.containsKey('access_token') ||
      fragment.containsKey('access_token');

  return !hasAccessToken && (uri.queryParameters['code'] ?? '').isNotEmpty;
}

/// Supabase istemcisine açılan tek kapı (mimaride "Service" katmanı).
/// Repository'ler istemciye yalnız buradan ulaşır.
class SupabaseService {
  const SupabaseService();

  /// Uygulama açılırken bir kez çağrılır. Kayıtlı oturum varsa geri yüklenir.
  static Future<void> initialize() {
    return Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        localStorage: SecureSessionStorage(),
        detectSessionInUriPredicate: isPasswordResetLink,
      ),
    );
  }

  SupabaseClient get client => Supabase.instance.client;
}
