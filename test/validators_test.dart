import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/validators.dart';

void main() {
  group('e-posta', () {
    test('geçerli adresler kabul edilir', () {
      expect(Validators.email('emre@ornek.com'), isNull);
      expect(Validators.email('  emre@ornek.com '), isNull);
    });

    test('boş veya bozuk adres reddedilir', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('emre'), isNotNull);
      expect(Validators.email('emre@'), isNotNull);
      expect(Validators.email('emre@ornek'), isNotNull);
      expect(Validators.email('em re@ornek.com'), isNotNull);
    });
  });

  group('şifre', () {
    test('en az 8 karakter', () {
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
      expect(Validators.password(null), isNotNull);
    });

    test('iki alan eşleşmeli', () {
      expect(Validators.passwordConfirmation('abc', 'abd'), isNotNull);
      expect(Validators.passwordConfirmation('abcdefgh', 'abcdefgh'), isNull);
    });
  });

  group('ad soyad', () {
    test('2–80 karakter', () {
      expect(Validators.fullName('E'), isNotNull);
      expect(Validators.fullName(' E '), isNotNull); // kırpılınca 1 karakter
      expect(Validators.fullName('Em'), isNull);
      expect(Validators.fullName('a' * 80), isNull);
      expect(Validators.fullName('a' * 81), isNotNull);
      expect(Validators.fullName(null), isNotNull);
    });
  });
}
