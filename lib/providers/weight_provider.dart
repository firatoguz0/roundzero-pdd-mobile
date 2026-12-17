import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_entry.dart';
import '../models/weight_log.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'repository_providers.dart';

/// S20: dövüşçünün bugünkü tartıları ve günlük durumu.
final todayEntryProvider = FutureProvider.autoDispose
    .family<TodayEntry, FighterKey>((ref, key) async {
      ref.watch(authUserIdProvider);
      final now = DateTime.now();
      final date = DateTime(now.year, now.month, now.day);
      final weights = ref
          .watch(weightRepositoryProvider)
          .fetchDay(key.teamId, key.fighterId, date);
      final checkin = ref
          .watch(checkinRepositoryProvider)
          .fetchDay(key.teamId, key.fighterId, date);
      final (w, c) = await (weights, checkin).wait;
      return TodayEntry(date: date, weights: w, checkin: c);
    });

/// S19: dövüşçünün tartıları.
final weightLogsProvider = FutureProvider.autoDispose
    .family<List<WeightLog>, FighterKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(weightRepositoryProvider)
          .fetchLogs(key.teamId, key.fighterId);
    });

class DailyActions {
  DailyActions(this._ref);

  final Ref _ref;

  /// Tartıyı ve günlük durumu kaydeder. Aktif kamp varsa tartı ona bağlanır.
  /// İkisi de "varsa güncelle" olduğu için yarıda kalırsa tekrar denenebilir.
  Future<void> save({
    required FighterKey key,
    required DateTime date,
    required String period,
    required double kg,
    required DailyCheckin checkin,
  }) async {
    final camp = await _ref
        .read(campRepositoryProvider)
        .fetchActive(key.teamId, key.fighterId);
    await _ref
        .read(weightRepositoryProvider)
        .save(
          teamId: key.teamId,
          fighterId: key.fighterId,
          campId: camp?.id,
          date: date,
          period: period,
          kg: kg,
        );
    // Tartı kaydedildiyse grafik yenilenir (günlük durum sonradan hata verse de).
    _ref.invalidate(weightLogsProvider);
    await _ref
        .read(checkinRepositoryProvider)
        .save(
          teamId: key.teamId,
          fighterId: key.fighterId,
          date: date,
          checkin: checkin,
        );
  }

  /// S19: Baş Antrenörün kilo düzeltmesi.
  Future<void> correct(String logId, double kg) async {
    await _ref.read(weightRepositoryProvider).updateKg(logId, kg);
    _ref.invalidate(weightLogsProvider);
  }
}

final dailyActionsProvider = Provider<DailyActions>(DailyActions.new);
