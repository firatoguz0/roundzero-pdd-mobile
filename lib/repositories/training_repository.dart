import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_failure.dart';
import '../models/training_session.dart';
import '../services/supabase_service.dart';

/// Antrenmanlar (`training_sessions`).
class TrainingRepository {
  const TrainingRepository(this._service);

  final SupabaseService _service;

  /// [start]'tan başlayan haftanın antrenmanları, saate göre. [fighterId]
  /// verilirse yalnız o dövüşçü. Dövüşçü zaten yalnız kendininkini görür (RLS).
  Future<List<TrainingSession>> fetchWeek(
    String teamId,
    DateTime start, {
    String? fighterId,
  }) async {
    try {
      var request = _service.client
          .from('training_sessions')
          .select()
          .eq('team_id', teamId)
          .gte('scheduled_at', start.toUtc().toIso8601String())
          .lt('scheduled_at', addWeeks(start, 1).toUtc().toIso8601String());
      if (fighterId != null) request = request.eq('fighter_id', fighterId);
      final rows = await request
          .order('scheduled_at', ascending: true)
          .order('id', ascending: true);
      return [for (final row in rows) TrainingSession.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Dövüşçünün [from]–[to] günlerindeki (uçlar dahil) iptal edilmemiş
  /// antrenmanları, yeniden eskiye (kamp raporu).
  Future<List<TrainingSession>> fetchRange(
    String teamId,
    String fighterId,
    DateTime from,
    DateTime to,
  ) async {
    try {
      final start = DateTime(from.year, from.month, from.day);
      final end = DateTime(to.year, to.month, to.day + 1);
      final rows = await _service.client
          .from('training_sessions')
          .select()
          .eq('team_id', teamId)
          .eq('fighter_id', fighterId)
          .neq('status', 'cancelled')
          .gte('scheduled_at', start.toUtc().toIso8601String())
          .lt('scheduled_at', end.toUtc().toIso8601String())
          .order('scheduled_at', ascending: false)
          .order('id', ascending: true);
      return [for (final row in rows) TrainingSession.fromJson(row)];
    } catch (error) {
      throw failure(error);
    }
  }

  /// Yoksa veya görme yetkisi yoksa `null`.
  Future<TrainingSession?> fetchById(String teamId, String id) async {
    try {
      final row = await _service.client
          .from('training_sessions')
          .select()
          .eq('team_id', teamId)
          .eq('id', id)
          .maybeSingle();
      return row == null ? null : TrainingSession.fromJson(row);
    } catch (error) {
      throw failure(error);
    }
  }

  Future<void> create(TrainingPlan plan, {String? campId}) async {
    try {
      await _service.client
          .from('training_sessions')
          .insert(plan.toInsert(campId));
    } catch (error) {
      throw failure(error);
    }
  }

  /// Planı değiştirir (Baş Antrenör; Branş Antrenörü kendi türlerinde).
  Future<void> updatePlan(TrainingSession session, TrainingPlan plan) =>
      _update(session, plan.toChanges());

  /// Dövüşçünün girdiği durum, RPE ve not.
  Future<void> report(
    TrainingSession session, {
    required String status,
    int? rpe,
    String? note,
  }) => _update(session, {'status': status, 'rpe': rpe, 'fighter_note': note});

  Future<void> cancel(TrainingSession session) =>
      _update(session, {'status': 'cancelled'});

  /// Okunan `version` geri gönderilir; eskiyse veritabanı reddeder (PT409).
  /// Yetki yoksa RLS satırı güncellemez, hata da vermez: boş sonuç yetkisizliktir.
  Future<void> _update(
    TrainingSession session,
    Map<String, dynamic> changes,
  ) async {
    final List<Map<String, dynamic>> rows;
    try {
      rows = await _service.client
          .from('training_sessions')
          .update({...changes, 'version': session.version})
          .eq('id', session.id)
          .select('id');
    } catch (error) {
      throw failure(error);
    }
    if (rows.isEmpty) throw const AppFailure('Bu işlem için yetkin yok.');
  }

  /// Modül dokümanındaki mesajlar (docs/modules/training-sparring.md, bölüm 8).
  static AppFailure failure(Object error) {
    if (error is PostgrestException) {
      switch (error.code) {
        case '23514':
          return const AppFailure('Değer aralık dışında.');
        case 'PT400':
          return const AppFailure('Geçmiş bir güne antrenman planlanamaz.');
        case 'PT422':
          return const AppFailure('Antrenman bitmeden işaretlenemez.');
        case 'PT423':
          return const AppFailure('İşaretlenen antrenman değiştirilemez.');
        case 'PT409':
          return const AppFailure('Kayıt değişti, yenile.');
      }
    }
    return AppFailure.from(error);
  }
}
