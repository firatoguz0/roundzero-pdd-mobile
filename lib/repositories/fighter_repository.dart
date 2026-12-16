import '../core/errors/app_failure.dart';
import '../models/fighter.dart';
import '../services/supabase_service.dart';

class FighterRepository {
  const FighterRepository(this._service);

  final SupabaseService _service;

  /// Takımın aktif dövüşçüleri. Görme yetkisini veritabanı (RLS) denetler.
  Future<List<Fighter>> fetchFighters(String teamId) async {
    try {
      final rows = await _service.client
          .from('team_members')
          .select(
            'user_id, profiles(full_name, fighter_profiles(*)), '
            'roles!inner(code)',
          )
          .eq('team_id', teamId)
          .eq('status', 'active')
          .eq('roles.code', 'fighter');
      return [for (final row in rows) Fighter.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
