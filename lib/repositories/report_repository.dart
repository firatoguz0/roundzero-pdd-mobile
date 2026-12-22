import '../core/errors/app_failure.dart';
import '../models/report.dart';
import '../services/supabase_service.dart';

/// S32 özetleri (yalnız okuma). View'lar `security_invoker`: okuyanın RLS'i
/// geçerlidir, izni olmayan rol 0 satır alır (`0017`).
class ReportRepository {
  const ReportRepository(this._service);

  final SupabaseService _service;

  /// Kampın haftalık antrenman özeti, eskiden yeniye.
  Future<TrainingSummary> fetchTraining(String teamId, String campId) async {
    try {
      final rows = await _service.client
          .from('v_training_summary')
          .select('week_start, completed, missed, weekly_load')
          .eq('team_id', teamId)
          .eq('camp_id', campId)
          // Paketin varsayılanı azalan sıradır.
          .order('week_start', ascending: true);
      return TrainingSummary([
        for (final row in rows) TrainingWeek.fromJson(row),
      ]);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Kampın sparring özeti; sparring yoksa `null`.
  Future<SparringSummary?> fetchSparring(String teamId, String campId) async {
    try {
      final row = await _service.client
          .from('v_sparring_summary')
          .select('round_count, avg_rating, strike_diff')
          .eq('team_id', teamId)
          .eq('camp_id', campId)
          .maybeSingle();
      return row == null ? null : SparringSummary.fromJson(row);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
