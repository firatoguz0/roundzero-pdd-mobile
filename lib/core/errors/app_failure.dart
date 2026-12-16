import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Kullanıcıya gösterilecek hata. Repository katmanı her hatayı buna çevirir.
/// Eşlemeler: docs/03-technical-architecture.md, "Hata yönetimi".
class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  factory AppFailure.from(Object error) {
    if (error is AppFailure) return error;
    if (error is SocketException ||
        error is TimeoutException ||
        error is AuthRetryableFetchException) {
      return const AppFailure('Bağlantı yok. İnternetini kontrol et.');
    }
    if (error is AuthException) return _fromAuth(error);
    if (error is PostgrestException) {
      return switch (error.code) {
        '42501' => const AppFailure('Bu işlem için yetkin yok.'),
        '23505' => const AppFailure('Bu kayıt zaten var.'),
        '23514' => const AppFailure('Girilen değer geçerli değil.'),
        '23503' => const AppFailure('Bağlı kaydı olduğu için silinemez.'),
        'P0002' => const AppFailure('Kod geçersiz veya süresi dolmuş.'),
        'PT409' => const AppFailure('Kayıt başkası tarafından değişti. Yenile.'),
        _ => const AppFailure('İşlem tamamlanamadı.'),
      };
    }
    return const AppFailure('Beklenmeyen bir hata oluştu.');
  }

  /// Supabase Auth hataları. Yanlış girişte hesabın var olup olmadığı belli
  /// edilmez (docs/modules/user-management.md, bölüm 8).
  static AppFailure _fromAuth(AuthException error) {
    final isBadLogin =
        error.code == 'invalid_credentials' ||
        error.message.toLowerCase().contains('invalid login credentials');
    if (isBadLogin) return const AppFailure('E-posta veya şifre hatalı.');
    // Geliştirme sırasında tanınmayan hatayı bulmak için; yalnız kod yazılır.
    if (kDebugMode) {
      debugPrint('Auth hatası: ${error.code} (HTTP ${error.statusCode})');
    }

    return switch (error.code) {
      'email_not_confirmed' => const AppFailure(
        'E-postanı henüz doğrulamadın. Gelen kutundaki bağlantıya dokun.',
      ),
      'user_already_exists' ||
      'email_exists' => const AppFailure(
        'Bu e-posta ile zaten bir hesap var. Giriş yapmayı dene.',
      ),
      'weak_password' => const AppFailure(
        'Şifre çok zayıf. En az 8 karakter, harf ve rakam kullan.',
      ),
      'same_password' => const AppFailure(
        'Yeni şifre eskisinden farklı olmalı.',
      ),
      'over_request_rate_limit' ||
      'over_email_send_rate_limit' => const AppFailure(
        'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.',
      ),
      'signup_disabled' => const AppFailure('Kayıt şu an kapalı.'),
      'session_expired' ||
      'session_not_found' ||
      'refresh_token_not_found' => const AppFailure(
        'Oturum süresi doldu. Tekrar giriş yap.',
      ),
      _ => const AppFailure('İşlem tamamlanamadı. Tekrar dene.'),
    };
  }

  @override
  String toString() => message;
}
