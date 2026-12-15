import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/services/supabase_service.dart';

void main() {
  group('isPasswordResetLink', () {
    bool ok(String url) => isPasswordResetLink(Uri.parse(url));

    test('e-postadaki PKCE bağlantısı kabul edilir', () {
      expect(ok('roundzero://reset?code=abc123'), isTrue);
    });

    test('doğrudan jeton içeren bağlantı reddedilir (oturum değiştirme saldırısı)', () {
      // Saldırganın jetonuyla kurbanın oturumunu değiştirmeye çalışan bağlantılar:
      expect(ok('roundzero://reset#access_token=x&refresh_token=y&expires_in=3600&token_type=bearer&type=recovery'), isFalse);
      expect(ok('roundzero://reset?access_token=x&refresh_token=y&expires_in=3600&token_type=bearer'), isFalse);
      // `code` ile birlikte gizlenmiş jeton da reddedilir.
      expect(ok('roundzero://reset?code=abc#access_token=x'), isFalse);
      expect(ok('roundzero://reset?code=abc&access_token=x'), isFalse);
    });

    test('yanlış şema, yanlış adres veya kodsuz bağlantı reddedilir', () {
      expect(ok('roundzero://reset'), isFalse);
      expect(ok('roundzero://reset?code='), isFalse);
      expect(ok('roundzero://login?code=abc'), isFalse);
      expect(ok('https://reset?code=abc'), isFalse);
      expect(ok('evil://reset?code=abc'), isFalse);
    });

    test('bozuk bağlantı hata fırlatmaz, reddedilir', () {
      expect(ok('roundzero://reset?code=abc#%E0%A4%A'), isFalse);
    });
  });
}
