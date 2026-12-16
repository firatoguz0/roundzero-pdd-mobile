import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/team_role.dart';
import '../models/membership.dart';
import '../models/permissions.dart';
import '../models/team_invite.dart';
import '../models/team_member.dart';
import '../repositories/team_repository.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

// Kullanıcıya bağlı üç provider (üyelik, aktif takım, izin) "family" +
// "autoDispose" olarak kurulur: her kullanıcı için ayrı örnek açılır ve oturum
// kapanınca silinir. Böylece çıkış yapıp tekrar girince eski kullanıcının
// (veya eski oturumun) verisi, ağ hatası gibi durumlarda yeni oturuma
// karışmaz. Ekranlar aşağıdaki "geçerli kullanıcı" provider'larını kullanır.

/// Bir kullanıcının aktif üyelikleri. Boş liste = takımsız kullanıcı (S05).
final membershipsByUserProvider = FutureProvider.autoDispose
    .family<List<Membership>, String>(
      (ref, userId) => ref.watch(teamRepositoryProvider).fetchMemberships(userId),
    );

/// Oturum açık kullanıcının üyelikleri.
final membershipsProvider = Provider.autoDispose<AsyncValue<List<Membership>>>((ref) {
  final userId = ref.watch(authUserIdProvider);
  if (userId == null) return const AsyncData([]);
  return ref.watch(membershipsByUserProvider(userId));
});

/// Şu an çalışılan takım. Takıma ait tüm provider'lar buna bağlanır.
///
/// Son seçilen takım cihazda saklanır; geçersizse (ör. takımdan çıkarılmışsa)
/// ilk aktif üyelik seçilir. Üyelik yoksa `null`.
class ActiveTeam extends AsyncNotifier<Membership?> {
  ActiveTeam(this.userId);

  final String userId;

  @override
  Future<Membership?> build() async {
    final memberships = await ref.watch(membershipsByUserProvider(userId).future);
    if (memberships.isEmpty) return null;

    final savedTeamId = await ref.read(activeTeamStoreProvider).read(userId);
    return memberships.firstWhere(
      (m) => m.teamId == savedTeamId,
      orElse: () => memberships.first,
    );
  }

  Future<void> select(String teamId) async {
    final memberships = ref.read(membershipsByUserProvider(userId)).value ?? const [];
    final target = memberships.where((m) => m.teamId == teamId).firstOrNull;
    if (target == null) return;
    await ref.read(activeTeamStoreProvider).write(userId, teamId);
    state = AsyncData(target);
  }
}

final activeTeamByUserProvider = AsyncNotifierProvider.autoDispose
    .family<ActiveTeam, Membership?, String>(ActiveTeam.new);

/// Oturum açık kullanıcının aktif takımı.
final activeTeamProvider = Provider.autoDispose<AsyncValue<Membership?>>((ref) {
  final userId = ref.watch(authUserIdProvider);
  if (userId == null) return const AsyncData(null);
  return ref.watch(activeTeamByUserProvider(userId));
});

/// Takım seçiciden çağrılır (adım 4): `ref.read(selectActiveTeamProvider)(teamId)`.
final selectActiveTeamProvider =
    Provider.autoDispose<Future<void> Function(String teamId)>((ref) {
      final userId = ref.watch(authUserIdProvider);
      return (teamId) async {
        if (userId == null) return;
        await ref.read(activeTeamByUserProvider(userId).notifier).select(teamId);
      };
    });

/// Takım kurma ve katılma (S05). Ekranlar repository'yi doğrudan çağırmaz.
///
/// Başarılı olunca yeni takım "aktif takım" olarak saklanır, üyelikler yeniden
/// okunur ve aktif takım kurulana kadar beklenir. Böylece çağıran ekran hemen
/// ana sayfaya gidebilir; oturum durumu arada eski haline dönmez.
class TeamActions {
  TeamActions(this._ref);

  final Ref _ref;

  Future<void> create(String name) async {
    final teamId = await _ref.read(teamRepositoryProvider).createTeam(name);
    await _activate(teamId);
  }

  Future<void> join(String code) async {
    final teamId = await _ref.read(teamRepositoryProvider).joinTeam(code);
    await _activate(teamId);
  }

  /// S11: rol/branş değiştirme veya çıkarma. Kendi rolü değiştiyse üyelikler
  /// de yenilenir; menü ve yetkiler yeni role göre kurulur.
  Future<void> manageMember({
    required String teamId,
    required TeamMember member,
    required TeamRole role,
    String? discipline,
    bool remove = false,
  }) async {
    await _ref.read(teamRepositoryProvider).manageMember(
      memberId: member.id,
      role: role,
      discipline: discipline,
      remove: remove,
    );
    _ref.invalidate(teamMembersProvider(teamId));
    final userId = _ref.read(authUserIdProvider);
    if (userId != null && member.userId == userId) {
      _ref.invalidate(membershipsByUserProvider(userId));
    }
  }

  Future<void> createInvite({
    required String teamId,
    required TeamRole role,
    required int days,
    required int maxUses,
  }) async {
    await _ref.read(inviteRepositoryProvider).createInvite(
      teamId: teamId,
      role: role,
      days: days,
      maxUses: maxUses,
    );
    _ref.invalidate(teamInvitesProvider(teamId));
  }

  Future<void> revokeInvite(String teamId, String inviteId) async {
    await _ref.read(inviteRepositoryProvider).revokeInvite(inviteId);
    _ref.invalidate(teamInvitesProvider(teamId));
  }

  Future<LeaveOutcome> leaveOutcome(String teamId) =>
      _ref.read(teamRepositoryProvider).leaveOutcome(teamId);

  /// S08: takımdan ayrılır. Kullanıcının başka takımı kaldıysa `true` döner.
  Future<bool> leave(String teamId) async {
    await _ref.read(teamRepositoryProvider).leaveTeam(teamId);
    final userId = _ref.read(authUserIdProvider);
    if (userId == null) return false;
    _ref.invalidate(membershipsByUserProvider(userId));
    final memberships = await _ref.read(
      membershipsByUserProvider(userId).future,
    );
    if (memberships.isEmpty) return false;
    await _ref.read(activeTeamByUserProvider(userId).future);
    return true;
  }

  Future<void> _activate(String teamId) async {
    final userId = _ref.read(authUserIdProvider);
    if (userId == null) return;
    await _ref.read(activeTeamStoreProvider).write(userId, teamId);
    _ref.invalidate(membershipsByUserProvider(userId));
    await _ref.read(membershipsByUserProvider(userId).future);
    await _ref.read(activeTeamByUserProvider(userId).future);
  }
}

final teamActionsProvider = Provider<TeamActions>(TeamActions.new);

/// Bir rolün izinleri. İzinler role bağlıdır; rol değişince yeni örnek açılır,
/// önceki rolün izinleri bir an bile görünmez.
final permissionsByRoleProvider = FutureProvider.autoDispose
    .family<Permissions, TeamRole>(
      (ref, role) => ref.watch(teamRepositoryProvider).fetchPermissions(role),
    );

/// Aktif takımdaki rolün izinleri. Yalnız arayüz içindir; asıl kontrol RLS'tedir.
final permissionsProvider = Provider.autoDispose<AsyncValue<Permissions>>((ref) {
  final role = ref.watch(activeTeamProvider).value?.role;
  if (role == null) return const AsyncData(Permissions.none());
  return ref.watch(permissionsByRoleProvider(role));
});

// Takım verisi takım kimliğine göre ayrı tutulur; takım veya kullanıcı
// değişince eskisi gösterilmez, ekran kapanınca silinir.

/// S10/S11: bir takımın aktif üyeleri.
final teamMembersProvider = FutureProvider.autoDispose
    .family<List<TeamMember>, String>((ref, teamId) {
      ref.watch(authUserIdProvider);
      return ref.watch(teamRepositoryProvider).fetchMembers(teamId);
    });

/// S12: bir takımın davet kodları.
final teamInvitesProvider = FutureProvider.autoDispose
    .family<List<TeamInvite>, String>((ref, teamId) {
      ref.watch(authUserIdProvider);
      return ref.watch(inviteRepositoryProvider).fetchInvites(teamId);
    });
