import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/errors/app_failure.dart';
import '../models/analysis.dart';
import '../models/fight_camp.dart' show isoDate;
import '../services/supabase_service.dart';

/// Rakip ve raunt analizi (`opponent_analyses`, `round_analyses`).
class AnalysisRepository {
  const AnalysisRepository(this._service);

  final SupabaseService _service;

  /// Maçın analizi; yoksa (veya dövüşçü için taslaksa) `null`.
  Future<OpponentAnalysis?> fetch(String fightId) async {
    try {
      final row = await _service.client
          .from('opponent_analyses')
          .select('*, round_analyses(*)')
          .eq('fight_id', fightId)
          .maybeSingle();
      return row == null ? null : OpponentAnalysis.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  /// Takımın taslak (yayınlanmamış) analizleri; yalnız planlı ve [today] veya
  /// sonrası maçlar, en yakın maç üstte. Ana sayfa kartı için.
  Future<List<DraftAnalysis>> fetchDrafts(String teamId, DateTime today) async {
    try {
      final rows = await _service.client
          .from('opponent_analyses')
          .select(
            'fight_id, round_analyses(count), '
            'fights!inner(team_id, fighter_id, event_name, fight_date, '
            'scheduled_rounds, status, opponents(full_name))',
          )
          .eq('is_published', false)
          .eq('fights.team_id', teamId)
          .eq('fights.status', 'scheduled')
          .gte('fights.fight_date', isoDate(today));
      return [for (final row in rows) DraftAnalysis.fromJson(row)]
        ..sort((a, b) => a.fightDate.compareTo(b.fightDate));
    } catch (error) {
      throw failure(error);
    }
  }

  /// Özet ve maç planı. Yayın durumuna dokunmaz; yeni kayıt taslaktır.
  Future<OpponentAnalysis> save(OpponentAnalysis analysis) async {
    final fields = {
      'summary': analysis.summary,
      'game_plan': analysis.gamePlan,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    try {
      if (analysis.id.isEmpty) {
        final row = await _service.client
            .from('opponent_analyses')
            .insert({...fields, 'fight_id': analysis.fightId})
            .select('id, version')
            .single();
        return analysis.copyWith(
          id: row['id'] as String,
          version: row['version'] as int,
        );
      }
      return await _update(analysis, fields);
    } catch (error) {
      throw failure(error, duplicate: 'Bu maçın analizi var.');
    }
  }

  Future<OpponentAnalysis> publish(OpponentAnalysis analysis) async {
    try {
      final saved = await _update(analysis, {
        'is_published': true,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      return saved.copyWith(isPublished: true);
    } catch (error) {
      throw failure(error);
    }
  }

  Future<OpponentAnalysis> _update(
    OpponentAnalysis analysis,
    Map<String, dynamic> fields,
  ) async {
    final rows = await _service.client
        .from('opponent_analyses')
        .update({...fields, 'version': analysis.version})
        .eq('id', analysis.id)
        .select('version');
    // RLS izin vermezse hata gelmez, hiçbir satır değişmez.
    if (rows.isEmpty) throw const AppFailure(_missing);
    return analysis.copyWith(version: rows.first['version'] as int);
  }

  Future<RoundAnalysis> saveRound(
    String analysisId,
    RoundAnalysis round,
  ) async {
    try {
      final table = _service.client.from('round_analyses');
      if (round.id.isEmpty) {
        final row = await table
            .insert({
              ...round.toFields(),
              'analysis_id': analysisId,
              'round_no': round.roundNo,
            })
            .select()
            .single();
        return RoundAnalysis.fromJson(row);
      }
      final rows = await table
          .update({...round.toFields(), 'version': round.version})
          .eq('id', round.id)
          .select();
      if (rows.isEmpty) throw const AppFailure(_missing);
      return RoundAnalysis.fromJson(rows.first);
    } catch (error) {
      // Aynı raundu başkası daha önce eklemiş.
      throw failure(error, duplicate: stale);
    }
  }

  static const _missing = 'Kayıt bulunamadı ya da bu işlem için yetkin yok.';

  /// Arada başkası kaydetmiş.
  static const stale = 'Kayıt değişti, yenile.';

  /// Modül dokümanındaki mesajlar (docs/modules/opponent-analysis.md, bölüm 8).
  static AppFailure failure(Object error, {String? duplicate}) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23505' when duplicate != null:
          return AppFailure(duplicate);
        case '23514':
          return const AppFailure('Değer aralık dışında.');
        case 'PT409':
          return const AppFailure(stale);
      }
    }
    return AppFailure.from(error);
  }
}
