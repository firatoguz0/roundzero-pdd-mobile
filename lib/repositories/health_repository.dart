import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/errors/app_failure.dart';
import '../models/fight_camp.dart' show isoDate;
import '../models/pain_report.dart';
import '../models/sparring.dart' show Restriction;
import '../services/supabase_service.dart';

/// Listede gösterilen en yeni ağrı bildirimi sayısı (S26).
const painReportLimit = 50;

/// Ağrı bildirimleri (`pain_reports`), sakatlıklar (`injuries`), kısıtlama
/// bayrakları (`training_restrictions`) ve bölge listesi.
class HealthRepository {
  const HealthRepository(this._service);

  final SupabaseService _service;

  Future<List<InjuryCategory>> fetchCategories() async {
    try {
      final rows = await _service.client
          .from('injury_categories')
          .select('id, name')
          .order('id', ascending: true);
      return [for (final row in rows) InjuryCategory.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// En yeni [painReportLimit] bildirim; yeniler ve eskiler birlikte gelir.
  /// Dövüşçü yalnız kendininkini görür (RLS).
  /// [fighterId], [from] ve [to] verilirse yalnız o dövüşçünün, o günlerdeki
  /// (uçlar dahil, yerel saat) bildirimleri: kamp sekmesi.
  Future<List<PainReport>> fetchPainReports(
    String teamId, {
    String? fighterId,
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      var query = _service.client
          .from('pain_reports')
          .select(
            'id, fighter_id, pain_level, note, status, created_at, '
            'injury_categories(name)',
          )
          .eq('team_id', teamId);
      if (fighterId != null) query = query.eq('fighter_id', fighterId);
      if (from != null) {
        final start = DateTime(from.year, from.month, from.day);
        query = query.gte('created_at', start.toUtc().toIso8601String());
      }
      if (to != null) {
        final next = DateTime(to.year, to.month, to.day + 1);
        query = query.lt('created_at', next.toUtc().toIso8601String());
      }
      final rows = await query
          .order('created_at', ascending: false)
          .limit(painReportLimit);
      return [for (final row in rows) PainReport.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Bildirim "yeni" olarak açılır (RLS). Fizyo ve Baş Antrenör bildirim alır.
  Future<void> reportPain({
    required String teamId,
    required String fighterId,
    required int categoryId,
    required int painLevel,
    String? note,
  }) async {
    try {
      await _service.client.from('pain_reports').insert({
        'team_id': teamId,
        'fighter_id': fighterId,
        'category_id': categoryId,
        'pain_level': painLevel,
        'note': note,
      });
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// RLS izin vermezse hata gelmez, hiçbir satır değişmez.
  Future<void> markReviewed(String id) async {
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _service.client
          .from('pain_reports')
          .update({'status': 'reviewed'})
          .eq('id', id)
          .select('id');
    } catch (error) {
      throw AppFailure.from(error);
    }
    if (rows.isEmpty) {
      throw const AppFailure(
        'Kayıt bulunamadı ya da bu işlem için yetkin yok.',
      );
    }
  }

  static const _injuryColumns =
      'id, fighter_id, severity, status, occurred_on, diagnosis_note, '
      'injury_categories(name)';

  /// Takımın sakatlıkları, yeniden eskiye. Dövüşçü yalnız kendininkini görür;
  /// Branş Antrenörü için RLS 0 satır döner.
  Future<List<Injury>> fetchInjuries(String teamId) async {
    try {
      final rows = await _service.client
          .from('injuries')
          .select(_injuryColumns)
          .eq('team_id', teamId)
          .order('occurred_on', ascending: false)
          .order('id', ascending: true);
      return [for (final row in rows) Injury.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Yoksa veya görme yetkisi yoksa `null`.
  Future<Injury?> fetchInjury(String teamId, String id) async {
    try {
      final row = await _service.client
          .from('injuries')
          .select(_injuryColumns)
          .eq('team_id', teamId)
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : Injury.fromJson(row);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Eskiden yeniye zaman çizelgesi. İzin, üst sakatlığın izninden gelir (RLS).
  Future<List<InjuryUpdate>> fetchUpdates(String injuryId) async {
    try {
      final rows = await _service.client
          .from('injury_updates')
          .select('id, status, note, created_at')
          .eq('injury_id', injuryId)
          .order('created_at', ascending: true);
      return [for (final row in rows) InjuryUpdate.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Yeni kaydın kimliğini döndürür (detay ekranı açılsın diye).
  Future<String> createInjury({
    required String teamId,
    required String fighterId,
    required int categoryId,
    required int severity,
    required DateTime occurredOn,
    String? diagnosisNote,
  }) async {
    try {
      final row = await _service.client
          .from('injuries')
          .insert({
            'team_id': teamId,
            'fighter_id': fighterId,
            'category_id': categoryId,
            'severity': severity,
            'occurred_on': isoDate(occurredOn),
            'diagnosis_note': diagnosisNote,
          })
          .select('id')
          .single();
      return row['id'] as String;
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Güncelleme eklenince veritabanı sakatlığın durumunu eşitler
  /// (`sync_injury_status`); uygulama durumu ayrıca yazmaz.
  Future<void> addUpdate({
    required String injuryId,
    required String status,
    required String note,
  }) async {
    try {
      await _service.client.from('injury_updates').insert({
        'injury_id': injuryId,
        'status': status,
        'note': note,
      });
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Takımın bayrakları, başlangıcı yeniden eskiye. Dövüşçü yalnız
  /// kendininkini görür (RLS).
  Future<List<Restriction>> fetchRestrictions(String teamId) async {
    try {
      final rows = await _service.client
          .from('training_restrictions')
          .select('id, fighter_id, level, starts_on, ends_on, public_note')
          .eq('team_id', teamId)
          .order('starts_on', ascending: false)
          .order('id', ascending: true);
      return [for (final row in rows) Restriction.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  Future<void> createRestriction({
    required String teamId,
    required String fighterId,
    required String level,
    required DateTime startsOn,
    DateTime? endsOn,
    String? publicNote,
  }) async {
    try {
      await _service.client.from('training_restrictions').insert({
        'team_id': teamId,
        'fighter_id': fighterId,
        'level': level,
        'starts_on': isoDate(startsOn),
        'ends_on': endsOn == null ? null : isoDate(endsOn),
        'public_note': publicNote,
      });
    } catch (error) {
      throw failure(error);
    }
  }

  /// Bayrak silinmez; son günü yazılarak kapatılır. RLS izin vermezse hata
  /// gelmez, hiçbir satır değişmez.
  Future<void> endRestriction(String id, DateTime endsOn) async {
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _service.client
          .from('training_restrictions')
          .update({'ends_on': isoDate(endsOn)})
          .eq('id', id)
          .select('id');
    } catch (error) {
      throw failure(error);
    }
    if (rows.isEmpty) {
      throw const AppFailure(
        'Kayıt bulunamadı ya da bu işlem için yetkin yok.',
      );
    }
  }

  static AppFailure failure(Object error) {
    // Aynı seviyede kesişen ikinci bayrak (0016).
    if (error is PostgrestException && error.code == '23P01') {
      return const AppFailure('Bu tarihlerde bu bayrak zaten var.');
    }
    return AppFailure.from(error);
  }
}
