import '../core/errors/app_failure.dart';
import '../models/profile.dart';
import '../services/supabase_service.dart';

class ProfileRepository {
  const ProfileRepository(this._service);

  final SupabaseService _service;

  /// Kullanıcının kendi profili. Satırı `handle_new_user` tetikleyicisi açar.
  Future<Profile> fetch(String userId) async {
    try {
      // Telefon ve rıza zamanı tablodan okunamaz (0006); kendi satırımız
      // yalnız `my_profile` ile gelir.
      final row = await _service.client.rpc('my_profile').single();
      return Profile.fromJson(row);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
