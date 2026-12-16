import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_failure.dart';
import '../models/fight_camp.dart';
import '../services/supabase_service.dart';

/// Kamp listesinde bir seferde yüklenen kayıt sayısı (S16).
const campPageSize = 20;

class CampRepository {
  const CampRepository(this._service);

  final SupabaseService _service;

  static const _columns = '*, fights(*, opponents(full_name))';

  /// Takımın kampları, yeniden eskiye. Dövüşçü yalnız kendininkini görür (RLS).
  Future<List<FightCamp>> fetchPage(
    String teamId, {
    String? status,
    int offset = 0,
  }) async {
    try {
      var request = _service.client
          .from('fight_camps')
          .select(_columns)
          .eq('team_id', teamId);
      if (status != null) request = request.eq('status', status);
      final rows = await request
          .order('start_date', ascending: false)
          .order('id', ascending: true)
          .range(offset, offset + campPageSize - 1);
      return [for (final row in rows) FightCamp.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün aktif kampı; yoksa `null`.
  Future<FightCamp?> fetchActive(String teamId, String fighterId) async {
    try {
      final row = await _service.client
          .from('fight_camps')
          .select(_columns)
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .eq('status', 'active')
          .maybeSingle();
      return row == null ? null : FightCamp.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  /// Maç, kamp ve kilo hedeflerini tek işlemde açar.
  Future<void> create(NewCamp camp) async {
    try {
      await _service.client.rpc('create_camp', params: camp.toParams());
    } catch (error) {
      throw failure(error);
    }
  }

  /// Modül dokümanındaki mesajlar (docs/modules/fight-camp.md, bölüm 8).
  static AppFailure failure(Object error) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23505':
          return const AppFailure('Bu dövüşçünün aktif kampı var.');
        case '23514':
          return const AppFailure(
            'Değer aralık dışında: kilo 30–200 olmalı, bitiş başlangıçtan '
            'önce olamaz.',
          );
      }
    }
    return AppFailure.from(error);
  }
}
