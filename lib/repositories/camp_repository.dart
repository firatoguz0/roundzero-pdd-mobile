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

  /// Dövüşçünün aktif kampı (kilo hedefleriyle, ana sayfa için); yoksa `null`.
  Future<FightCamp?> fetchActive(String teamId, String fighterId) async {
    try {
      final row = await _service.client
          .from('fight_camps')
          .select('$_columns, weight_targets(*)')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .eq('status', 'active')
          .maybeSingle();
      return row == null ? null : FightCamp.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  /// Takımın tüm aktif kampları, kilo hedefleriyle (Baş Antrenör ana sayfası:
  /// dövüşçü başına sorgu yerine tek sorgu).
  Future<List<FightCamp>> fetchActiveCamps(String teamId) async {
    try {
      final rows = await _service.client
          .from('fight_camps')
          .select('$_columns, weight_targets(*)')
          .eq('team_id', teamId)
          .eq('status', 'active');
      return [for (final row in rows) FightCamp.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün bütün kampları (rapor kamp seçimi), yeniden eskiye.
  Future<List<FightCamp>> fetchFighterCamps(
    String teamId,
    String fighterId,
  ) async {
    try {
      final rows = await _service.client
          .from('fight_camps')
          .select('$_columns, weight_targets(*)')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .order('start_date', ascending: false)
          .order('id', ascending: true);
      return [for (final row in rows) FightCamp.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün bütün takımlardaki kendi kampları, yeniden eskiye. Ayrıldığı
  /// takımların kayıtlarını RLS'in "kendi kaydı" kuralı açar (FR-35).
  Future<List<FightCamp>> fetchOwnCamps(String fighterId) async {
    try {
      // `fight_camps`'ın `teams`'e doğrudan bağlantısı yoktur (takıma maç
      // üzerinden bağlanır), bu yüzden takım adı `fights` içinden alınır.
      final rows = await _service.client
          .from('fight_camps')
          .select(
            '*, fights(*, opponents(full_name), teams(name)), '
            'weight_targets(*)',
          )
          .eq('fighter_id', fighterId)
          .order('start_date', ascending: false)
          .order('id', ascending: true);
      return [for (final row in rows) FightCamp.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Kamp detayı (hedefleriyle). Yoksa veya görme yetkisi yoksa `null`.
  Future<FightCamp?> fetchById(String teamId, String id) async {
    try {
      final row = await _service.client
          .from('fight_camps')
          .select(
            '$_columns, weight_targets(*), '
            'weight_logs(weight_kg, period, log_date)',
          )
          .eq('team_id', teamId)
          .eq('id', id)
          .eq('weight_logs.period', 'weigh_in')
          .maybeSingle();
      return row == null ? null : FightCamp.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  /// Maçın kampı (S31 için raunt sayısı ve durum). Yoksa veya görme yetkisi
  /// yoksa `null`.
  Future<FightCamp?> fetchByFight(String teamId, String fightId) async {
    try {
      final row = await _service.client
          .from('fight_camps')
          .select(_columns)
          .eq('team_id', teamId)
          .eq('fight_id', fightId)
          .maybeSingle();
      return row == null ? null : FightCamp.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  /// Resmi tartı: kampın bitiş (tartı) gününe yazılır (yalnız Baş Antrenör).
  Future<void> saveWeighIn(String teamId, FightCamp camp, double kg) async {
    try {
      await _service.client.from('weight_logs').upsert({
        'team_id': teamId,
        'fighter_id': camp.fighterId,
        'camp_id': camp.id,
        'log_date': isoDate(camp.endDate),
        'period': 'weigh_in',
        'weight_kg': kg,
      }, onConflict: 'team_id,fighter_id,log_date,period');
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> update(CampChanges changes) =>
      _rpc('update_camp', changes.toParams());

  /// Maç ve kampı kapatır, dövüşçünün rekorunu günceller.
  Future<void> complete(String fightId, String result, String? method) => _rpc(
    'complete_fight',
    {'p_fight': fightId, 'p_result': result, 'p_method': method},
    invalid: 'Maç günü gelmedi veya kamp zaten kapanmış. Yenile.',
  );

  Future<void> cancel(String campId) =>
      _rpc('cancel_camp', {'p_camp': campId}, invalid: _closed);

  static const _closed = 'Kamp zaten kapanmış. Yenile.';

  Future<void> _rpc(
    String name,
    Map<String, dynamic> params, {
    String? invalid,
  }) async {
    try {
      await _service.client.rpc(name, params: params);
    } on PostgrestException catch (error) {
      if (error.code == '23514' && invalid != null) throw AppFailure(invalid);
      throw failure(error);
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
        case '23P01':
          // Kamplar zamanda çakışmaz (0015).
          return const AppFailure('Bu tarihlerde dövüşçünün başka kampı var.');
        case 'PT409':
          return const AppFailure('Kayıt değişti, yenile.');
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
