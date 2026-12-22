import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/team_role.dart';
import '../core/errors/app_failure.dart';
import '../models/membership.dart';
import '../models/permissions.dart';
import '../models/team_member.dart';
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
          .order('joined_at', ascending: true);
      return [for (final row in rows) ?Membership.tryFromJson(row)];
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
      throw rpcFailure(
        error,
        invalidValue: 'Takım adı 2–60 karakter olmalı.',
        duplicate: 'Zaten bir takımda Baş Antrenörsün.',
      );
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
  static AppFailure rpcFailure(
    Object error, {
    String? invalidValue,
    String duplicate =
        'Zaten bu takımdasın ya da başka bir takımda dövüşçüsün.',
  }) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23505':
          return AppFailure(duplicate);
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

  /// Takımın aktif üyeleri. Dövüşçü yalnız ekibi ve kendini görür (RLS).
  Future<List<TeamMember>> fetchMembers(String teamId) async {
    try {
      final rows = await _service.client
          .from('team_members')
          .select('id, user_id, discipline, roles(code), profiles(full_name)')
          .eq('team_id', teamId)
          .eq('status', 'active')
          .order('joined_at', ascending: true);
      // Telefon sütunu tablodan okunamaz; yalnız bu fonksiyon döndürür (0008).
      final phoneRows = await _service.client.rpc(
        'team_phones',
        params: {'p_team': teamId},
      ) as List<dynamic>;
      final phones = {
        for (final row in phoneRows.cast<Map<String, dynamic>>())
          row['user_id'] as String: row['phone'] as String,
      };
      return [
        for (final row in rows)
          ?TeamMember.tryFromJson(row, phone: phones[row['user_id']]),
      ];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Rol/branş değiştirir veya üyeyi çıkarır. Kurallar veritabanındadır.
  Future<void> manageMember({
    required String memberId,
    required TeamRole role,
    String? discipline,
    bool remove = false,
  }) async {
    try {
      await _service.client.rpc(
        'manage_member',
        params: {
          'p_member': memberId,
          'p_role': role.code,
          'p_discipline': discipline,
          'p_remove': remove,
        },
      );
    } catch (error) {
      throw rpcFailure(
        error,
        invalidValue: 'Önce başka bir Baş Antrenör ata.',
        duplicate: 'Bu kişi başka bir takımda Baş Antrenör.',
      );
    }
  }

  /// Ayrılınca takıma ne olacağı; onay penceresi buna göre uyarır.
  Future<LeaveOutcome> leaveOutcome(String teamId) async {
    try {
      final value = await _service.client.rpc(
        'leave_outcome',
        params: {'p_team': teamId},
      );
      return switch (value) {
        'delete' => LeaveOutcome.deleteTeam,
        'close' => LeaveOutcome.closeTeam,
        _ => LeaveOutcome.leave,
      };
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Takımdan ayrılır. Takımda başkaları varken tek Baş Antrenör ayrılamaz.
  Future<void> leaveTeam(String teamId) async {
    try {
      await _service.client.rpc('leave_team', params: {'p_team': teamId});
    } catch (error) {
      throw rpcFailure(error, invalidValue: 'Önce başka bir Baş Antrenör ata.');
    }
  }
}

/// Son kişi ayrılınca takıma ne olur (migration `0010`).
enum LeaveOutcome {
  /// Takımda başka aktif üye var; yalnız kişi ayrılır.
  leave,

  /// Başka aktif üye yok ama eski üyeler var: takım kalır, kodlar iptal.
  closeTeam,

  /// Takımda kişiden başka kimse olmadı: takım ve kayıtları silinir.
  deleteTeam,
}
