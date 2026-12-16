import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_failure.dart';
import '../models/opponent.dart';
import '../services/supabase_service.dart';

/// Rakip listesinde bir seferde yüklenen kayıt sayısı (S29).
const opponentPageSize = 20;

class OpponentRepository {
  const OpponentRepository(this._service);

  final SupabaseService _service;

  /// Takımın rakiplerinden bir sayfa, ada göre sıralı. [offset] atlanacak
  /// kayıt sayısıdır.
  Future<List<Opponent>> fetchPage(
    String teamId, {
    String query = '',
    int? weightClassId,
    String? stance,
    int offset = 0,
  }) async {
    try {
      var request = _service.client
          .from('opponents')
          .select()
          .eq('team_id', teamId);
      if (query.isNotEmpty) {
        request = request.ilike('full_name', '%${escapeLike(query)}%');
      }
      if (weightClassId != null) {
        request = request.eq('weight_class_id', weightClassId);
      }
      if (stance != null) request = request.eq('stance', stance);
      final rows = await request
          .order('full_name', ascending: true)
          .order('id', ascending: true)
          .range(offset, offset + opponentPageSize - 1);
      return [for (final row in rows) Opponent.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Aramadaki `%`, `_` ve `\` joker sayılmasın. PostgREST `*` işaretini de
  /// joker okuduğu için o, tek karakter jokerine (`_`) çevrilir.
  static String escapeLike(String text) => text
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_')
      .replaceAll('*', '_');

  /// Kayıt yoksa veya görme yetkisi yoksa `null`.
  Future<Opponent?> fetchById(String teamId, String id) async {
    try {
      final row = await _service.client
          .from('opponents')
          .select()
          .eq('team_id', teamId)
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : Opponent.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> create(Opponent opponent) async {
    try {
      await _service.client.from('opponents').insert({
        ...opponent.toFields(),
        'team_id': opponent.teamId,
      });
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> update(Opponent opponent) async {
    try {
      final rows = await _service.client
          .from('opponents')
          .update({...opponent.toFields(), 'version': opponent.version})
          .eq('id', opponent.id)
          .eq('team_id', opponent.teamId)
          .select('id');
      // RLS izin vermezse hata gelmez, hiçbir satır değişmez.
      if (rows.isEmpty) throw const AppFailure(_missing);
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> delete(String teamId, String id) async {
    try {
      final rows = await _service.client
          .from('opponents')
          .delete()
          .eq('id', id)
          .eq('team_id', teamId)
          .select('id');
      if (rows.isEmpty) throw const AppFailure(_missing);
    } catch (error) {
      throw failure(error);
    }
  }

  static const _missing = 'Kayıt bulunamadı ya da bu işlem için yetkin yok.';

  /// Modül dokümanındaki mesajlar (docs/modules/opponent-analysis.md, bölüm 8).
  static AppFailure failure(Object error) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23503':
          return const AppFailure('Maçı olan rakip silinemez.');
        case '23514':
          return const AppFailure('Değer aralık dışında.');
        case 'PT409':
          return const AppFailure('Kayıt değişti, yenile.');
      }
    }
    return AppFailure.from(error);
  }
}
