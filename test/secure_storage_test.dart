import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/services/active_team_store.dart';
import 'package:roundzero/services/secure_session_storage.dart';

/// Her işlemde `PlatformException` fırlatan bozuk depo (Keystore sıfırlanmış gibi).
class _BrokenStorage implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw PlatformException(code: 'keystore', message: 'bozuk');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SecureSessionStorage — oturum korunuyor', () {
    test('kaydedilen oturum yeniden açılışta geri okunur', () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = SecureSessionStorage();
      expect(await storage.hasAccessToken(), isFalse);

      await storage.persistSession('{"access_token":"abc"}');

      // "Uygulama yeniden açıldı": yeni bir nesne aynı depodan okur.
      const reopened = SecureSessionStorage();
      expect(await reopened.hasAccessToken(), isTrue);
      expect(await reopened.accessToken(), '{"access_token":"abc"}');
    });

    test('çıkışta kayıtlı oturum silinir', () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = SecureSessionStorage();
      await storage.persistSession('x');
      await storage.removePersistedSession();
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);
    });

    test('bozuk depo uygulamayı çökertmez; oturum yok sayılır', () async {
      final storage = SecureSessionStorage(_BrokenStorage());
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);
      await storage.persistSession('x'); // hata fırlatmamalı
      await storage.removePersistedSession();
    });
  });

  group('ActiveTeamStore', () {
    test('seçim kullanıcıya özeldir', () async {
      FlutterSecureStorage.setMockInitialValues({});
      const store = ActiveTeamStore();
      await store.write('u1', 'takim-a');
      await store.write('u2', 'takim-b');
      expect(await store.read('u1'), 'takim-a');
      expect(await store.read('u2'), 'takim-b');
      expect(await store.read('u3'), isNull);
    });

    test('bozuk depo çökertmez: okuma boş, yazma sessiz', () async {
      final store = ActiveTeamStore(_BrokenStorage());
      expect(await store.read('u1'), isNull);
      await store.write('u1', 't'); // hata fırlatmamalı
    });
  });
}
