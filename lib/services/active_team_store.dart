import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kullanıcının son seçtiği takımı cihazda saklar (docs/03, "Mobil davranış").
/// Anahtar kullanıcıya özeldir; aynı telefonda iki hesap birbirinin seçimini görmez.
///
/// Depo hatası uygulamayı durdurmaz: okunamazsa "kayıt yok" sayılır (ilk
/// aktif üyelik seçilir), yazılamazsa seçim yalnız bu açılış için geçerli olur.
class ActiveTeamStore {
  const ActiveTeamStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  String _key(String userId) => 'active_team_$userId';

  Future<String?> read(String userId) async {
    try {
      return await _storage.read(key: _key(userId));
    } on Exception {
      return null;
    }
  }

  Future<void> write(String userId, String teamId) async {
    try {
      await _storage.write(key: _key(userId), value: teamId);
    } on Exception {
      // Kalıcı olmayan seçim, takım seçimini engellemekten iyidir.
    }
  }
}
