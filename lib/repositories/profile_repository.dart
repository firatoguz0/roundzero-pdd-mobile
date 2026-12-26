import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import '../core/errors/app_failure.dart';
import '../models/fighter_profile.dart';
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

  /// Yalnız `full_name` ve `phone` değiştirilir (sütun izinleri).
  Future<void> update(
    String userId, {
    required String fullName,
    String? phone,
  }) async {
    try {
      await _service.client
          .from('profiles')
          .update({'full_name': fullName, 'phone': phone})
          .eq('id', userId);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Dövüşçü satırı yoksa `null` (satırı `join_team` açar).
  Future<FighterProfile?> fetchFighter(String userId) async {
    try {
      final row = await _service.client
          .from('fighter_profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      return row == null ? null : FighterProfile.fromJson(row);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// [before]: formun açıldığı kayıt; değişmeyen rekor yazılmaz.
  Future<void> updateFighter(
    FighterProfile fighter, {
    FighterProfile? before,
  }) async {
    try {
      await _service.client
          .from('fighter_profiles')
          .update(fighter.toUpdate(before))
          .eq('user_id', fighter.userId);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  Future<List<WeightClass>> fetchWeightClasses() async {
    try {
      final rows = await _service.client
          .from('weight_classes')
          .select('id, name, limit_kg')
          .order('limit_kg', ascending: true);
      return [for (final row in rows) WeightClass.fromJson(row)];
    } catch (error) {
      throw AppFailure.from(error);
    }
  }

  /// Oturumdaki hesabı siler. Kimliği sunucu oturumdan okur; parametre yoktur.
  Future<void> deleteAccount() async {
    try {
      await _service.client.functions.invoke('delete-account');
    } on FunctionException catch (error) {
      final details = error.details;
      if (error.status == 409 && details is Map && details['team'] != null) {
        throw AppFailure(
          '${details['team']} takımının tek Baş Antrenörüsün. '
          'Önce başka bir Baş Antrenör ata.',
        );
      }
      throw AppFailure.from(error);
    } catch (error) {
      throw AppFailure.from(error);
    }
  }
}
