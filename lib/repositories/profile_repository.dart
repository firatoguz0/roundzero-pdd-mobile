import '../core/errors/app_failure.dart';
import '../models/profile.dart';
import '../services/supabase_service.dart';

class ProfileRepository {
  const ProfileRepository(this._service);

  final SupabaseService _service;

  /// Kullanıcının kendi profili. Satırı `handle_new_user` tetikleyicisi açar.
  Future<Profile> fetch(String userId) async {
    try {
      final row = await _service.client
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      return Profile.fromJson(row);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
