import '../models/daily_entry.dart';
import '../models/fight_camp.dart' show isoDate;
import '../services/supabase_service.dart';
import 'weight_repository.dart';

/// Günlük uyku, yorgunluk, su ve not (`daily_checkins`).
class CheckinRepository {
  const CheckinRepository(this._service);

  final SupabaseService _service;

  Future<DailyCheckin?> fetchDay(
    String teamId,
    String fighterId,
    DateTime date,
  ) async {
    try {
      final row = await _service.client
          .from('daily_checkins')
          .select('sleep_h, fatigue, water_l, note')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .eq('checkin_date', isoDate(date))
          .maybeSingle();
      return row == null ? null : DailyCheckin.fromJson(row);
    } catch (error) {
      throw WeightRepository.failure(error);
    }
  }

  /// [from]–[to] günleri (uçlar dahil) arasındaki kayıtlar, eskiden yeniye.
  Future<List<DatedCheckin>> fetchRange(
    String teamId,
    String fighterId,
    DateTime from,
    DateTime to,
  ) async {
    try {
      final rows = await _service.client
          .from('daily_checkins')
          .select('checkin_date, sleep_h, fatigue, water_l, note')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .gte('checkin_date', isoDate(from))
          .lte('checkin_date', isoDate(to))
          .order('checkin_date', ascending: true);
      return [
        for (final row in rows)
          DatedCheckin(
            DateTime.parse(row['checkin_date'] as String),
            DailyCheckin.fromJson(row),
          ),
      ];
    } catch (error) {
      throw WeightRepository.failure(error);
    }
  }

  /// Günde tek kayıt: varsa güncellenir.
  Future<void> save({
    required String teamId,
    required String fighterId,
    required DateTime date,
    required DailyCheckin checkin,
  }) async {
    try {
      await _service.client.from('daily_checkins').upsert({
        'team_id': teamId,
        'fighter_id': fighterId,
        'checkin_date': isoDate(date),
        'sleep_h': checkin.sleepH,
        'fatigue': checkin.fatigue,
        'water_l': checkin.waterL,
        'note': checkin.note,
      }, onConflict: 'team_id,fighter_id,checkin_date');
    } catch (error) {
      throw WeightRepository.failure(error);
    }
  }
}
