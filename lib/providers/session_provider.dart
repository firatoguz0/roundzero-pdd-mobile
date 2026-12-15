import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/team_role.dart';
import 'auth_provider.dart';
import 'profile_provider.dart';
import 'team_provider.dart';

/// Uygulamanın hangi aşamada olduğu. Router yönlendirmeyi buna göre yapar.
enum SessionPhase {
  /// Oturum, profil, üyelik veya izinler yükleniyor (S01).
  loading,

  /// Yükleme başarısız oldu; S01 "Tekrar dene" gösterir.
  error,

  /// Oturum yok → giriş, kayıt, şifre sıfırlama ekranları.
  signedOut,

  /// Şifre sıfırlama bağlantısıyla gelindi; yeni şifre belirleniyor.
  recovery,

  /// Oturum var ama hiçbir takımda yok → S05.
  needsTeam,

  /// Her şey hazır; uygulama kullanılabilir.
  ready,
}

@immutable
class SessionState {
  const SessionState(this.phase, [this.role]);

  final SessionPhase phase;

  /// Aktif takımdaki rol; yalnız `ready` aşamasında doludur.
  final TeamRole? role;

  @override
  bool operator ==(Object other) =>
      other is SessionState && other.phase == phase && other.role == role;

  @override
  int get hashCode => Object.hash(phase, role);
}

/// Sırayla: oturum → profil → üyelikler → aktif takım → izinler (docs/03).
///
/// Yenileme sırasında (ör. uygulama öne gelince) eski veri korunur; ekran
/// her seferinde yükleniyor durumuna dönmez.
final sessionProvider = Provider<SessionState>((ref) {
  // Önce izlenir: sıfırlama olayı uygulama açılırken gelebilir ve
  // izleyici o anda yaşıyor olmalıdır.
  final recovering = ref.watch(passwordRecoveryProvider);
  final userId = ref.watch(authUserIdProvider);
  if (userId == null) return const SessionState(SessionPhase.signedOut);
  if (recovering) return const SessionState(SessionPhase.recovery);

  final profile = ref.watch(currentProfileProvider);
  final memberships = ref.watch(membershipsProvider);
  if (profile.value == null || memberships.value == null) {
    return _waiting(profile.hasError || memberships.hasError);
  }
  if (memberships.requireValue.isEmpty) {
    return const SessionState(SessionPhase.needsTeam);
  }

  final team = ref.watch(activeTeamProvider);
  final permissions = ref.watch(permissionsProvider);
  if (team.value == null || permissions.value == null) {
    return _waiting(team.hasError || permissions.hasError);
  }
  return SessionState(SessionPhase.ready, team.requireValue!.role);
});

/// Profil, üyelik ve izinleri yeniden yükler. "Tekrar dene" düğmesi ve uygulama
/// öne gelince (rol değişmiş veya üye çıkarılmış olabilir) çağrılır.
void refreshSession(WidgetRef ref) {
  ref.invalidate(profileByUserProvider);
  ref.invalidate(membershipsByUserProvider); // aktif takım da yeniden kurulur
  ref.invalidate(permissionsByRoleProvider);
}

SessionState _waiting(bool failed) =>
    SessionState(failed ? SessionPhase.error : SessionPhase.loading);
