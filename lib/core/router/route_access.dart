import '../constants/team_role.dart';
import 'screens.dart';

/// Rolün bu adrese girip giremeyeceği (docs/05 tablosu).
///
/// Tabloda olmayan adres için `true` döner; orada router zaten "sayfa bulunamadı"
/// gösterir. Bu kontrol yalnız kullanıcı deneyimi içindir; gerçek yetkiyi
/// veritabanı (RLS) denetler (docs/06).
bool canAccess(TeamRole role, String path) {
  for (final screen in screens) {
    if (_matches(screen.pattern, path)) {
      return screen.roles?.contains(role) ?? true;
    }
  }
  return true;
}

bool _matches(String pattern, String path) {
  final want = _segments(pattern);
  final have = _segments(path);
  if (want.length != have.length) return false;
  for (var i = 0; i < want.length; i++) {
    if (!want[i].startsWith(':') && want[i] != have[i]) return false;
  }
  return true;
}

List<String> _segments(String path) =>
    path.split('/').where((part) => part.isNotEmpty).toList();
