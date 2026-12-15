import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase oturumunu telefonun güvenli deposunda (Android Keystore) saklar.
///
/// `supabase_flutter` varsayılan olarak oturumu şifresiz `shared_preferences`
/// içine yazar. Oturum jetonu hesabın anahtarı olduğu için (NFR-05) bunun
/// yerine bu sınıf kullanılır.
///
/// Güvenli depo bozulabilir (Keystore sıfırlanması, yedekten geri yükleme).
/// Böyle bir hata uygulamayı çökertmemeli: okunamayan oturum "oturum yok"
/// sayılır, kullanıcı yeniden giriş yapar.
class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage([
    this._storage = const FlutterSecureStorage(),
  ]);

  static const _key = 'roundzero_supabase_session';

  final FlutterSecureStorage _storage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async {
    try {
      return await _storage.containsKey(key: _key);
    } on Exception {
      return false;
    }
  }

  @override
  Future<String?> accessToken() async {
    try {
      return await _storage.read(key: _key);
    } on Exception {
      await removePersistedSession(); // okunamayan kaydı temizle
      return null;
    }
  }

  @override
  Future<void> removePersistedSession() async {
    try {
      await _storage.delete(key: _key);
    } on Exception {
      // Silinemediyse yapılacak bir şey yok; bir sonraki açılışta yine denenir.
    }
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    try {
      await _storage.write(key: _key, value: persistSessionString);
    } on Exception {
      // Yazılamadıysa bu oturum yalnız bellekte kalır; sonraki açılışta giriş istenir.
    }
  }
}
