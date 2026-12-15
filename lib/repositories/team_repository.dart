import '../core/constants/team_role.dart';
import '../core/errors/app_failure.dart';
import '../models/membership.dart';
import '../models/permissions.dart';
import '../services/supabase_service.dart';

class TeamRepository {
  const TeamRepository(this._service);

  final SupabaseService _service;

  /// Kullanıcının aktif üyelikleri, en eski katılımdan başlayarak.
  /// Ayrılmış veya çıkarılmış üyelikler (`status <> 'active'`) gelmez.
  Future<List<Membership>> fetchMemberships(String userId) async {
    try {
      final rows = await _service.client
          .from('team_members')
          .select('id, team_id, discipline, teams(name), roles(code)')
          .eq('user_id', userId)
          .eq('status', 'active')
          .order('joined_at');
      return [
        for (final row in rows) ?Membership.tryFromJson(row),
      ];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Bir rolün izinleri. İzinler role bağlıdır, takıma değil.
  Future<Permissions> fetchPermissions(TeamRole role) async {
    try {
      final rows = await _service.client
          .from('role_permissions')
          .select('permissions(module, action), roles!inner(code)')
          .eq('roles.code', role.code);
      return Permissions.fromRows(rows);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
