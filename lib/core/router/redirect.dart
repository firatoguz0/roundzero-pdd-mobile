import '../../providers/session_provider.dart';
import 'route_access.dart';

const _authPaths = {'/login', '/register', '/forgot'};

/// Takımsız kullanıcının açabildikleri: S05, geçmiş kayıtları (S32) ve
/// Ayarlar (S08).
const _noTeamPaths = {
  '/onboarding',
  '/reports',
  '/settings',
  '/settings/password',
};

/// Oturum durumuna göre kullanıcının gitmesi gereken adres.
/// `null` = olduğu yerde kalabilir.
///
/// Saf bir fonksiyondur (Supabase'e veya widget'a bağlı değil); bu yüzden
/// kuralların tamamı kolayca test edilir.
String? computeRedirect(SessionState session, String path) {
  switch (session.phase) {
    // S01: yükleniyor veya hata. Başka hiçbir ekran gösterilmez.
    case SessionPhase.loading || SessionPhase.error:
      return path == '/' ? null : '/';

    // Oturum yok: yalnız giriş, kayıt ve şifre sıfırlama açıktır.
    case SessionPhase.signedOut:
      return _authPaths.contains(path) ? null : '/login';

    // Sıfırlama bağlantısıyla gelen kullanıcı yeni şifresini belirlemeden
    // başka yere gidemez.
    case SessionPhase.recovery:
      return path == '/forgot' ? null : '/forgot';

    case SessionPhase.needsTeam:
      return _noTeamPaths.contains(path) ? null : '/onboarding';

    case SessionPhase.ready:
      if (path == '/' || _authPaths.contains(path)) return '/home';
      // Takımı olan kullanıcı "Takım ekle" ile S05'e gelebilir.
      if (path == '/onboarding') return null;
      return canAccess(session.role!, path) ? null : '/home';
  }
}
