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
    // Harf a–z: sunucudaki "Letters and digits" kuralıyla aynı küme.
    if (!_letter.hasMatch(value!) || !_digit.hasMatch(value)) {
      return 'Şifrede en az bir harf (a–z) ve bir rakam olmalı.';
    }
    if (_commonPasswords.contains(value.toLowerCase())) {
      return 'Bu şifre çok yaygın; başka bir şifre seç.';
    }
    return null;
  }

  static final _letter = RegExp('[A-Za-z]');
  static final _digit = RegExp('[0-9]');

  /// Kuralı geçen ama ilk denenen şifreler (küçük harfle karşılaştırılır).
  static const _commonPasswords = {
    'password1', 'password12', 'password123', 'passw0rd', 'qwerty12',
    'qwerty123', 'qwertyuiop1', '1qaz2wsx', '1q2w3e4r', '1q2w3e4r5t',
    'abc12345', 'abcd1234', 'a1234567', 'a12345678', '12345678a',
    '123456789a', '1234qwer', 'qwer1234', 'asdf1234', 'qwe12345',
    'iloveyou1', 'welcome1', 'welcome123', 'admin123', 'test1234',
    'sifre123', 'sifre1234', 'parola123', 'deneme123', 'roundzero1',
    'galatasaray1', 'galatasaray1905', 'fenerbahce1', 'fenerbahce1907',
    'besiktas1', 'besiktas1903',
  };

  static String? passwordConfirmation(String? value, String password) {
    if (value != password) return 'Şifreler eşleşmiyor.';
    return null;
  }

  /// Davet kodu: 10 harf/rakam. Boşluk kırpılır, harf büyüklüğü önemsizdir.
  static final _inviteCode = RegExp(r'^[A-Za-z0-9]{10}$');
  static const inviteCodeLength = 10;

  static String? inviteCode(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Davet kodunu gir.';
    if (!_inviteCode.hasMatch(text)) {
      return 'Davet kodu $inviteCodeLength harf veya rakamdan oluşur.';
    }
    return null;
  }

  static String? teamName(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 2 || length > 60) return 'Takım adı 2–60 karakter olmalı.';
    return null;
  }

  static String? intRange(String? value, int min, int max) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < min || number > max) {
      return '$min ile $max arasında bir sayı gir.';
    }
    return null;
  }

  /// Telefon isteğe bağlıdır; yazıldıysa 10–15 rakam (başta `+`, arada boşluk).
  static final _phone = RegExp(r'^\+?[0-9 ]+$');

  static String? phone(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '').length;
    if (!_phone.hasMatch(text) || digits < 10 || digits > 15) {
      return 'Telefon 10–15 rakam olmalı.';
    }
    return null;
  }

  static String? heightCm(String? value) =>
      (value?.trim() ?? '').isEmpty ? null : intRange(value, 120, 230);

  static String? reachCm(String? value) =>
      (value?.trim() ?? '').isEmpty ? null : intRange(value, 120, 250);

  static String? fullName(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 2 || length > 80) return 'Ad soyad 2 ile 80 karakter arasında olmalı.';
    return null;
  }
}
