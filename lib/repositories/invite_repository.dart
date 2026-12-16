import '../core/constants/team_role.dart';
import '../core/errors/app_failure.dart';
import '../models/team_invite.dart';
import '../services/supabase_service.dart';
import 'team_repository.dart';

/// Davet kodları. Tabloya doğrudan yazma yoktur; yalnız RPC.
class InviteRepository {
  const InviteRepository(this._service);

  final SupabaseService _service;

  Future<List<TeamInvite>> fetchInvites(String teamId) async {
    try {
      final rows = await _service.client
          .from('team_invites')
          .select('id, code, expires_at, max_uses, used_count, revoked_at, roles(code)')
          .eq('team_id', teamId)
          .order('expires_at', ascending: false);
      return [for (final row in rows) ?TeamInvite.tryFromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Yeni kod üretir ve döndürür.
  Future<String> createInvite({
    required String teamId,
    required TeamRole role,
    required int days,
    required int maxUses,
  }) async {
    try {
      final code = await _service.client.rpc(
        'create_invite',
        params: {
          'p_team': teamId,
          'p_role': role.code,
          'p_days': days,
          'p_max_uses': maxUses,
        },
      );
      return code as String;
    } catch (error) {
      throw TeamRepository.rpcFailure(
        error,
        invalidValue: 'Süre 1–30 gün, kullanım sayısı 1–50 olmalı.',
      );
    }
  }

  Future<void> revokeInvite(String inviteId) async {
    try {
      await _service.client.rpc('revoke_invite', params: {'p_invite': inviteId});
    } catch (error) {
      throw TeamRepository.rpcFailure(error);
    }
  }
}
