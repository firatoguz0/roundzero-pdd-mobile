import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_failure.dart';
import '../models/fight_camp.dart' show isoDate;
import '../models/weight_log.dart';
import '../services/supabase_service.dart';

/// Sabah/akşam tartıları (`weight_logs`).
class WeightRepository {
  const WeightRepository(this._service);

  final SupabaseService _service;

  /// Bir günün tartıları: dönem → kilo.
  Future<Map<String, double>> fetchDay(
    String teamId,
    String fighterId,
    DateTime date,
  ) async {
    try {
      final rows = await _service.client
          .from('weight_logs')
          .select('period, weight_kg')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .eq('log_date', isoDate(date));
      return {
        for (final row in rows)
          row['period'] as String: (row['weight_kg'] as num).toDouble(),
      };
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün tartıları, yeniden eskiye (en çok 1000 kayıt).
  Future<List<WeightLog>> fetchLogs(String teamId, String fighterId) async {
    try {
      final rows = await _service.client
          .from('weight_logs')
          .select('id, log_date, period, weight_kg')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .order('log_date', ascending: false)
          .limit(1000);
      return [for (final row in rows) WeightLog.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Takımın [from] gününden bu yana (dahil) sabah tartıları, dövüşçüye göre
  /// gruplu (ana sayfa kilo uyarıları: dövüşçü başına sorgu yerine tek sorgu).
  Future<Map<String, List<WeightLog>>> fetchMornings(
    String teamId,
    DateTime from,
  ) async {
    try {
      final rows = await _service.client
          .from('weight_logs')
          .select('id, fighter_id, log_date, period, weight_kg')
          .eq('team_id', teamId)
          .eq('period', 'morning')
          .gte('log_date', isoDate(from))
          .order('log_date', ascending: false)
          .limit(2000);
      final byFighter = <String, List<WeightLog>>{};
      for (final row in rows) {
        byFighter
            .putIfAbsent(row['fighter_id'] as String, () => [])
            .add(WeightLog.fromJson(row));
      }
      return byFighter;
    } catch (error) {
      throw failure(error);
    }
  }

  /// Var olan tartının yalnız kilosunu değiştirir (Baş Antrenör). Yetki yoksa
  /// veritabanı satır güncellemez.
  Future<void> updateKg(String id, double kg) async {
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _service.client
          .from('weight_logs')
          .update({'weight_kg': kg})
          .eq('id', id)
          .select('id');
    } catch (error) {
      throw failure(error);
    }
    if (rows.isEmpty) throw const AppFailure('Bu işlem için yetkin yok.');
  }

  /// Aynı gün ve dönemdeki kayıt varsa güncellenir (BR-05).
  Future<void> save({
    required String teamId,
    required String fighterId,
    required String? campId,
    required DateTime date,
    required String period,
    required double kg,
  }) async {
    try {
      await _service.client.from('weight_logs').upsert({
        'team_id': teamId,
        'fighter_id': fighterId,
        'camp_id': campId,
        'log_date': isoDate(date),
        'period': period,
        'weight_kg': kg,
      }, onConflict: 'team_id,fighter_id,log_date,period');
    } catch (error) {
      throw failure(error);
    }
  }

  /// Modül dokümanındaki mesajlar (docs/modules/weight-cut.md, bölüm 8).
  static AppFailure failure(Object error) =>
      error is PostgrestException && error.code == '23514'
      ? const AppFailure('Değer aralık dışında.')
      : AppFailure.from(error);
}
