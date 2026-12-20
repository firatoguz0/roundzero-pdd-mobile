import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard.dart';
import '../models/training_session.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'repository_providers.dart';
import 'training_provider.dart';
import 'weight_provider.dart';

// Ana sayfa kartları mevcut repository'leri kullanır (yeni repository yok); her
// kart kendi provider'ını izler, biri hata verse diğerleri etkilenmez.

/// İki sorguyu birlikte başlatır, sırayla bekler. `(a, b).wait` kullanılmaz:
/// hata olursa ParallelWaitError'a sarılır ve kullanıcıya yanlış mesaj gider.
Future<(A, B)> _both<A, B>(Future<A> a, Future<B> b) async {
  a.ignore();
  b.ignore();
  return (await a, await b);
}

/// Dövüşçü ana sayfası: kilo kartı. Yalnız aktif kampı olan dövüşçüde sorulur.
/// Hiç sabah tartısı girilmemişse `null`.
final fighterWeightProvider = FutureProvider.autoDispose
    .family<WeightSummary?, FighterKey>((ref, key) async {
      final (camp, logs) = await _both(
        ref.watch(activeCampProvider(key).future),
        ref.watch(weightLogsProvider(key).future),
      );
      if (camp == null) return null;
      return weightSummary(camp, logs, DateTime.now());
    });

/// Dövüşçü ana sayfası: bu haftanın şeridi ve bugünün antrenmanları.
final fighterWeekProvider = FutureProvider.autoDispose
    .family<FighterWeek, FighterKey>((ref, key) async {
      final now = DateTime.now();
      final week = await ref.watch(
        trainingWeekProvider((
          teamId: key.teamId,
          fighterId: key.fighterId,
          start: weekStart(now),
        )).future,
      );
      return FighterWeek(weekStrip(week, now), todaysTrainings(week, now));
    });

/// Kampı olmayan dövüşçünün "Son 7 gün" kartı: uyku, yorgunluk, ağrı.
final fighterWellnessProvider = FutureProvider.autoDispose
    .family<Wellness, FighterKey>((ref, key) async {
      ref.watch(authUserIdProvider);
      final now = DateTime.now();
      final from = DateTime(now.year, now.month, now.day - 6);
      final (checkins, pains) = await _both(
        ref
            .watch(checkinRepositoryProvider)
            .fetchRange(key.teamId, key.fighterId, from, now),
        ref
            .watch(healthRepositoryProvider)
            .fetchPainReports(
              key.teamId,
              fighterId: key.fighterId,
              from: from,
              to: now,
            ),
      );
      return wellnessWeek(checkins, pains, now);
    });
