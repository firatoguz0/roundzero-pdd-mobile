import '../core/errors/app_failure.dart';
import '../models/app_notification.dart';
import '../services/supabase_service.dart';

/// S09 listesinde bir seferde getirilen bildirim sayısı.
const notificationPageSize = 20;

/// Zil sayacının baktığı en yeni bildirim sayısı; sayaç en çok "99+" gösterir.
const unreadScanLimit = 100;

/// Uygulama içi bildirimler (`notifications`). Başkasının bildirimi RLS
/// yüzünden zaten gelmez (`nt_sel`, `nt_upd`).
class NotificationRepository {
  const NotificationRepository(this._service);

  final SupabaseService _service;

  /// Yeniden eskiye [notificationPageSize] bildirim; [offset] kadarını atlar.
  Future<List<AppNotification>> fetchPage(int offset) async {
    try {
      final rows = await _service.client
          .from('notifications')
          .select()
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .range(offset, offset + notificationPageSize - 1);
      return rows.map(AppNotification.fromJson).toList();
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Okunmamış bildirim sayısı. Supabase Realtime sayesinde yeni bildirim
  /// gelince veya biri okununca kendiliğinden yeni değer üretir.
  Stream<int> watchUnreadCount(String userId) => _service.client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', userId)
      .order('created_at', ascending: false)
      .limit(unreadScanLimit)
      .map((rows) => rows.where((row) => row['read_at'] == null).length);

  Future<void> markRead(String id) async {
    try {
      await _service.client
          .from('notifications')
          .update({'read_at': _now()})
          .eq('id', id)
          .isFilter('read_at', null);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _service.client
          .from('notifications')
          .update({'read_at': _now()})
          .isFilter('read_at', null);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Bildirimin açacağı ekran için gereken kimlik. İlgili kayıt silinmiş veya
  /// artık görülemiyorsa (RLS) `null`.
  Future<String?> findTargetId(AppNotification n) async {
    final team = n.teamId;
    final id = n.relatedId;
    if (team == null) return null;
    // Üye listesi (S10) her zaman açılır.
    if (n.type == 'team') return team;
    if (id == null) return null;
    try {
      return await switch (n.type) {
        'camp' => _findInTeam('fight_camps', team, id),
        'training' => _findInTeam('training_sessions', team, id),
        'pain' => _findInTeam('pain_reports', team, id),
        'injury' => _findInTeam('injuries', team, id),
        'restriction' => _findInTeam('training_restrictions', team, id),
        'weight' => _campOfWeightLog(team, id),
        'analysis' => _fightOfAnalysis(id),
        _ => Future<String?>.value(),
      };
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  Future<String?> _findInTeam(String table, String teamId, String id) async {
    final row = await _service.client
        .from(table)
        .select('id')
        .eq('team_id', teamId)
        .eq('id', id)
        .maybeSingle();
    return row?['id'] as String?;
  }

  /// Kilo uyarısı tartı kaydını gösterir; açılacak ekran o günün kampıdır.
  Future<String?> _campOfWeightLog(String teamId, String logId) async {
    final log = await _service.client
        .from('weight_logs')
        .select('fighter_id, log_date, camp_id')
        .eq('team_id', teamId)
        .eq('id', logId)
        .maybeSingle();
    if (log == null) return null;
    final campId = log['camp_id'] as String?;
    if (campId != null) return campId;
    final camps = await _service.client
        .from('fight_camps')
        .select('id, status, start_date, end_date')
        .eq('team_id', teamId)
        .eq('fighter_id', log['fighter_id'] as String)
        .neq('status', 'cancelled');
    return campForDate(camps, log['log_date'] as String);
  }

  Future<String?> _fightOfAnalysis(String id) async {
    final row = await _service.client
        .from('opponent_analyses')
        .select('fight_id')
        .eq('id', id)
        .maybeSingle();
    return row?['fight_id'] as String?;
  }

  String _now() => DateTime.now().toUtc().toIso8601String();
}

/// Tarihi (`yyyy-MM-dd`) içine alan kamp; yoksa aktif kamp (bildirimi üreten
/// tetikleyici aktif kampın hedefine bakar). Kamplar zamanda çakışmaz.
String? campForDate(List<Map<String, dynamic>> camps, String date) {
  for (final camp in camps) {
    if ((camp['start_date'] as String).compareTo(date) <= 0 &&
        (camp['end_date'] as String).compareTo(date) >= 0) {
      return camp['id'] as String;
    }
  }
  for (final camp in camps) {
    if (camp['status'] == 'active') return camp['id'] as String;
  }
  return null;
}
