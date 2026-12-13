import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Kullanıcıya gösterilecek hata. Repository katmanı her hatayı buna çevirir.
/// Eşlemeler: docs/03-technical-architecture.md, "Hata yönetimi".
class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  factory AppFailure.from(Object error) {
    if (error is AppFailure) return error;
    if (error is SocketException || error is TimeoutException) {
      return const AppFailure('Bağlantı yok. İnternetini kontrol et.');
    }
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

  @override
  String toString() => message;
}
