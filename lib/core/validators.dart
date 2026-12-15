/// Form alanı kuralları (docs/modules/user-management.md, bölüm 8).
/// Hata yoksa `null`, varsa kullanıcıya gösterilecek Türkçe mesaj döner.
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static const minPasswordLength = 8;

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'E-posta adresini gir.';
    if (!_email.hasMatch(text)) return 'Geçerli bir e-posta adresi gir.';
    return null;
  }

  static String? password(String? value) {
    if ((value ?? '').length < minPasswordLength) {
      return 'Şifre en az $minPasswordLength karakter olmalı.';
    }
    return null;
  }

  static String? passwordConfirmation(String? value, String password) {
    if (value != password) return 'Şifreler eşleşmiyor.';
    return null;
  }

  static String? fullName(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 2 || length > 80) return 'Ad soyad 2 ile 80 karakter arasında olmalı.';
    return null;
  }
}
