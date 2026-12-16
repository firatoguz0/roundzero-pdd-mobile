import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  /// Yeni takım kurar; kuran kişi Baş Antrenör olur. Yeni takımın kimliği döner.
  Future<String> createTeam(String name) async {
    try {
      final id = await _service.client.rpc(
        'create_team',
        params: {'p_name': name.trim()},
      );
      return id as String;
    } catch (error) {
      throw rpcFailure(error, invalidValue: 'Takım adı 2–60 karakter olmalı.');
    }
  }

  /// Davet koduyla takıma katılır; rol kodun rolüdür. Takımın kimliği döner.
  Future<String> joinTeam(String code) async {
    try {
      final id = await _service.client.rpc(
        'join_team',
        params: {'p_code': code.trim().toUpperCase()},
      );
      return id as String;
    } catch (error) {
      throw rpcFailure(error);
    }
  }

  /// Takım RPC'lerinin hata kodlarını modül dokümanındaki mesajlara çevirir
  /// (docs/modules/role-management.md, bölüm 8). Diğer hatalar genel eşlemeden geçer.
  @visibleForTesting
  static AppFailure rpcFailure(Object error, {String? invalidValue}) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23505':
          return const AppFailure(
            'Zaten bu takımdasın ya da başka bir takımda dövüşçüsün.',
          );
        case '23514' when invalidValue != null:
          return AppFailure(invalidValue);
      }
    }
    return AppFailure.from(error);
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
