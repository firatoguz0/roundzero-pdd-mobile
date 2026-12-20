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
      .order('created_at')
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

  String _now() => DateTime.now().toUtc().toIso8601String();
}
