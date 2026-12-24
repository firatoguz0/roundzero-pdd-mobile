import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/training_session.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// S22: bir haftanın antrenmanları. `fighterId` `null` ise takımın tümü.
typedef TrainingWeekKey = ({String teamId, String? fighterId, DateTime start});

final trainingWeekProvider = FutureProvider.autoDispose
    .family<List<TrainingSession>, TrainingWeekKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(trainingRepositoryProvider)
          .fetchWeek(key.teamId, key.start, fighterId: key.fighterId);
    });

typedef TrainingKey = ({String teamId, String id});

/// S23: tek antrenman.
final trainingSessionProvider = FutureProvider.autoDispose
    .family<TrainingSession?, TrainingKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(trainingRepositoryProvider)
          .fetchById(key.teamId, key.id);
    });

class TrainingActions {
  TrainingActions(this._ref);

  final Ref _ref;

  /// Yeni plan. Dövüşçünün aktif kampı varsa ve gün kamp içindeyse ona bağlanır.
  Future<void> create(TrainingPlan plan) async {
    final camp = await _ref
        .read(campRepositoryProvider)
        .fetchActive(plan.teamId, plan.fighterId);
    final campId =
        camp != null &&
            withinCamp(plan.scheduledAt, camp.startDate, camp.endDate)
        ? camp.id
        : null;
    await _ref.read(trainingRepositoryProvider).create(plan, campId: campId);
    _invalidate();
  }

  Future<void> updatePlan(TrainingSession session, TrainingPlan plan) async {
    await _ref.read(trainingRepositoryProvider).updatePlan(session, plan);
    _invalidate();
  }

  /// Dövüşçü: tamamlandı/kaçırıldı, RPE (yalnız tamamlandıysa) ve not.
  Future<void> report(
    TrainingSession session, {
    required String status,
    int? rpe,
    String? note,
  }) async {
    await _ref
        .read(trainingRepositoryProvider)
        .report(
          session,
          status: status,
          rpe: status == 'completed' ? rpe : null,
          note: note,
        );
    _invalidate();
  }

  /// Antrenmanın kendi haftasının ilerlemesi ("Eline sağlık!" kartı). Kayıt
  /// zaten yapılmıştır: okunamazsa hata vermez, `null` döner.
  Future<WeekProgress?> weekProgress(
    String teamId,
    TrainingSession session,
  ) async {
    try {
      final week = await _ref
          .read(trainingRepositoryProvider)
          .fetchWeek(
            teamId,
            weekStart(session.scheduledAt),
            fighterId: session.fighterId,
          )
          .timeout(const Duration(seconds: 5));
      return WeekProgress.of(week, session.scheduledAt);
    } catch (_) {
      return null;
    }
  }

  Future<void> cancel(TrainingSession session) async {
    await _ref.read(trainingRepositoryProvider).cancel(session);
    _invalidate();
  }

  void _invalidate() {
    _ref.invalidate(trainingWeekProvider);
    _ref.invalidate(trainingSessionProvider);
  }
}

final trainingActionsProvider = Provider<TrainingActions>(TrainingActions.new);
