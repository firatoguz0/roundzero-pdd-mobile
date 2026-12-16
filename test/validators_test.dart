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
      expect(Validators.password('kafes2026'), isNull);
      expect(Validators.password('12345678'), isNotNull); // harf yok
      expect(Validators.password('abcdefgh'), isNotNull); // rakam yok
      expect(Validators.password('Password123'), isNotNull); // yaygın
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

  group('davet kodu', () {
    test('10 harf veya rakam; boşluk kırpılır, küçük harf kabul', () {
      expect(Validators.inviteCode('ABCDE12345'), isNull);
      expect(Validators.inviteCode(' abcde12345 '), isNull);
      expect(Validators.inviteCode('ABC'), isNotNull);
      expect(Validators.inviteCode('ABCDE1234!'), isNotNull);
      expect(Validators.inviteCode(''), isNotNull);
      expect(Validators.inviteCode(null), isNotNull);
    });
  });

  group('takım adı', () {
    test('2–60 karakter', () {
      expect(Validators.teamName('A'), isNotNull);
      expect(Validators.teamName('Ab'), isNull);
      expect(Validators.teamName('a' * 60), isNull);
      expect(Validators.teamName('a' * 61), isNotNull);
      expect(Validators.teamName(null), isNotNull);
    });
  });
}
