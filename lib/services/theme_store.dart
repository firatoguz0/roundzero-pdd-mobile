import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tema seçimini cihazda saklar (docs/modules/user-management.md, bölüm 5).
/// Depo hatası uygulamayı durdurmaz: varsayılan (koyu) tema kullanılır.
class ThemeStore {
  const ThemeStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const _key = 'theme_mode';

  /// `true` = açık tema seçilmiş.
  Future<bool> readIsLight() async {
    try {
      return await _storage.read(key: _key) == 'light';
    } on Exception {
      return false;
    }
  }

  Future<void> write({required bool isLight}) async {
    try {
      await _storage.write(key: _key, value: isLight ? 'light' : 'dark');
    } on Exception {
      // Kalıcı olmazsa seçim yalnız bu açılış için geçerli olur.
    }
  }
}
