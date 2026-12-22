import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_entry.dart';
import '../models/weight_log.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'dashboard_provider.dart';
import 'repository_providers.dart';

/// S20: dövüşçünün bugünkü tartıları, günlük durumu ve aktif kampı olup olmadığı.
final todayEntryProvider = FutureProvider.autoDispose
    .family<TodayEntry, FighterKey>((ref, key) async {
      ref.watch(authUserIdProvider);
      final now = DateTime.now();
      final date = DateTime(now.year, now.month, now.day);
      // Üçü birlikte başlar; ayrı ayrı beklenir ki hata mesajı bozulmasın
      // (`.wait` hatayı ParallelWaitError'a sarar).
      final weights =
          ref
              .watch(weightRepositoryProvider)
              .fetchDay(key.teamId, key.fighterId, date)
            ..ignore();
      final checkin =
          ref
              .watch(checkinRepositoryProvider)
              .fetchDay(key.teamId, key.fighterId, date)
            ..ignore();
      final camp = ref.watch(activeCampProvider(key).future)..ignore();
      return TodayEntry(
        date: date,
        weights: await weights,
        checkin: await checkin,
        hasCamp: await camp != null,
      );
    });

/// S19: dövüşçünün tartıları.
final weightLogsProvider = FutureProvider.autoDispose
    .family<List<WeightLog>, FighterKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(weightRepositoryProvider)
          .fetchLogs(key.teamId, key.fighterId);
    });

/// Ana sayfa: takımın son 8 gündeki sabah tartıları, dövüşçüye göre (tek
/// sorgu). Kilo uyarısı son tartıya ve önceki 7 güne bakar.
final teamMorningsProvider = FutureProvider.autoDispose
    .family<Map<String, List<WeightLog>>, String>((ref, teamId) {
      ref.watch(authUserIdProvider);
      final now = DateTime.now();
      return ref
          .watch(weightRepositoryProvider)
          .fetchMornings(teamId, DateTime(now.year, now.month, now.day - 8));
    });

class DailyActions {
  DailyActions(this._ref);

  final Ref _ref;

  /// Tartıyı (varsa) ve günlük durumu kaydeder. Aktif kamp varsa tartı ona
  /// bağlanır. Kaydedince ana sayfadaki "Son 7 gün" kartı yenilenir.
  /// İkisi de "varsa güncelle" olduğu için yarıda kalırsa tekrar denenebilir.
  Future<void> save({
    required FighterKey key,
    required DateTime date,
    required DailyCheckin checkin,
    required String period,
    double? kg,
  }) async {
    // Kamp yokken kilo isteğe bağlıdır: boşsa yalnız günlük durum kaydedilir.
    if (kg != null) {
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
      _ref.invalidate(teamMorningsProvider);
    }
    await _ref
        .read(checkinRepositoryProvider)
        .save(
          teamId: key.teamId,
          fighterId: key.fighterId,
          date: date,
          checkin: checkin,
        );
    _ref.invalidate(fighterWellnessProvider);
  }

  /// S19: Baş Antrenörün kilo düzeltmesi.
  Future<void> correct(String logId, double kg) async {
    await _ref.read(weightRepositoryProvider).updateKg(logId, kg);
    _ref.invalidate(weightLogsProvider);
    _ref.invalidate(teamMorningsProvider);
  }
}

final dailyActionsProvider = Provider<DailyActions>(DailyActions.new);
