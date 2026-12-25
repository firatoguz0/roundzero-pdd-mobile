import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_failure.dart';
import '../models/fight_camp.dart' show isoDate;
import '../models/sparring.dart';
import '../services/supabase_service.dart';
import 'opponent_repository.dart';

/// Sparring listesinde bir seferde yüklenen kayıt sayısı (S24).
const sparringPageSize = 20;

/// S24'ün süzgeci. `null` alanlar süzmez.
typedef SparringFilter = ({
  String teamId,
  String? fighterId,
  String query,
  String? intensity,
  DateTime? from,
  DateTime? to,
});

/// Sparring kayıtları (`sparring_sessions`, `sparring_rounds`) ve sparring'i
/// etkileyen bayraklar.
class SparringRepository {
  const SparringRepository(this._service);

  final SupabaseService _service;

  static const _columns = '*, sparring_rounds(*)';

  /// Yeniden eskiye bir sayfa. Dövüşçü yalnız kendininkini görür (RLS).
  Future<List<SparringSession>> fetchPage(
    SparringFilter filter, {
    int offset = 0,
  }) async {
    try {
      var request = _service.client
          .from('sparring_sessions')
          .select(_columns)
          .eq('team_id', filter.teamId);
      if (filter.fighterId != null) {
        request = request.eq('fighter_id', filter.fighterId!);
      }
      if (filter.query.isNotEmpty) {
        request = request.ilike(
          'partner_name',
          '%${OpponentRepository.escapeLike(filter.query)}%',
        );
      }
      if (filter.intensity != null) {
        request = request.eq('intensity', filter.intensity!);
      }
      if (filter.from != null) {
        request = request.gte('session_date', isoDate(filter.from!));
      }
      if (filter.to != null) {
        request = request.lte('session_date', isoDate(filter.to!));
      }
      final rows = await request
          .order('session_date', ascending: false)
          .order('id', ascending: true)
          .range(offset, offset + sparringPageSize - 1);
      return [for (final row in rows) SparringSession.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün [from]–[to] günlerindeki (uçlar dahil) bütün kayıtları,
  /// yeniden eskiye (kamp raporu).
  Future<List<SparringSession>> fetchRange(
    String teamId,
    String fighterId,
    DateTime from,
    DateTime to,
  ) async {
    try {
      final rows = await _service.client
          .from('sparring_sessions')
          .select(_columns)
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .gte('session_date', isoDate(from))
          .lte('session_date', isoDate(to))
          .order('session_date', ascending: false)
          .order('id', ascending: true);
      return [for (final row in rows) SparringSession.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Yoksa veya görme yetkisi yoksa `null`.
  Future<SparringSession?> fetchById(String teamId, String id) async {
    try {
      final row = await _service.client
          .from('sparring_sessions')
          .select(_columns)
          .eq('team_id', teamId)
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : SparringSession.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün bayrakları (tıbbi detay içermez).
  Future<List<Restriction>> fetchRestrictions(
    String teamId,
    String fighterId,
  ) async {
    try {
      final rows = await _service.client
          .from('training_restrictions')
          .select('level, starts_on, ends_on, public_note')
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId);
      return [for (final row in rows) Restriction.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Yeni kaydın kimliğini döndürür (raunt ekranı açılsın diye).
  Future<String> create(SparringPlan plan, {String? campId}) async {
    try {
      final row = await _service.client
          .from('sparring_sessions')
          .insert(plan.toInsert(campId))
          .select('id')
          .single();
      return row['id'] as String;
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> update(SparringSession session, SparringPlan plan) => _changed(
    () => _service.client
        .from('sparring_sessions')
        .update({...plan.toChanges(), 'version': session.version})
        .eq('id', session.id)
        .select('id'),
  );

  Future<void> delete(String id) => _changed(
    () => _service.client
        .from('sparring_sessions')
        .delete()
        .eq('id', id)
        .select('id'),
  );

  Future<void> addRound(String sparringId, int roundNo) async {
    try {
      await _service.client.from('sparring_rounds').insert({
        'sparring_id': sparringId,
        'round_no': roundNo,
      });
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> updateRound(SparringRound round) => _changed(
    () => _service.client
        .from('sparring_rounds')
        .update({...round.toStats(), 'version': round.version})
        .eq('id', round.id)
        .select('id'),
  );

  Future<void> deleteRound(String id) => _changed(
    () => _service.client
        .from('sparring_rounds')
        .delete()
        .eq('id', id)
        .select('id'),
  );

  /// RLS izin vermezse hata gelmez, hiçbir satır değişmez.
  Future<void> _changed(
    Future<List<Map<String, dynamic>>> Function() write,
  ) async {
    final List<Map<String, dynamic>> rows;
    try {
      rows = await write();
    } catch (error) {
      throw failure(error);
    }
    if (rows.isEmpty) {
      throw const AppFailure(
        'Kayıt bulunamadı ya da bu işlem için yetkin yok.',
      );
    }
  }

  /// Modül dokümanındaki mesajlar (docs/modules/training-sparring.md, bölüm 8).
  static AppFailure failure(Object error) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23505':
          return const AppFailure('Bu raunt zaten var.');
        case '23514':
          // Hem sparring yasağı tetikleyicisi hem aralık kuralları 23514 döner.
          return error.message.contains('sparring yasağı')
              ? const AppFailure('Dövüşçüde sparring yasağı var.')
              : const AppFailure('Değer aralık dışında.');
        case 'PT422':
          return const AppFailure('Rauntlar sparring günü girilir.');
        case 'PT423':
          return const AppFailure(
            'Raundu girilmiş sparring ileri tarihe taşınamaz.',
          );
        case 'PT409':
          return const AppFailure('Kayıt değişti, yenile.');
      }
    }
    return AppFailure.from(error);
  }
}
