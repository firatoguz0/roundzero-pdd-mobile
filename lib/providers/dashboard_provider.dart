import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard.dart';
import '../models/training_session.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'fighter_provider.dart';
import 'health_provider.dart';
import 'repository_providers.dart';
import 'sparring_provider.dart';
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
      return weightSummary(camp, logs);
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

/// Baş Antrenör ana sayfası: halkanın altındaki bayraklı ve yeni ağrılı
/// dövüşçüler.
final teamAttentionProvider = FutureProvider.autoDispose
    .family<List<AttentionItem>, String>((ref, teamId) async {
      final fighters = ref.watch(teamFightersProvider(teamId).future)..ignore();
      final restrictions = ref.watch(restrictionsProvider(teamId).future)
        ..ignore();
      final pains = ref.watch(painReportsProvider(teamId).future)..ignore();
      return attentionItems(
        fighters: await fighters,
        restrictions: await restrictions,
        pains: await pains,
        today: DateTime.now(),
      );
    });

/// Baş Antrenör ana sayfası: yaklaşan maçlar ve kilo durumu.
final teamFightsProvider = FutureProvider.autoDispose
    .family<List<UpcomingFight>, String>((ref, teamId) async {
      final fighters = ref.watch(teamFightersProvider(teamId).future)..ignore();
      final camps = ref.watch(teamActiveCampsProvider(teamId).future)..ignore();
      final mornings = ref.watch(teamMorningsProvider(teamId).future)..ignore();
      return upcomingFights(
        fighters: await fighters,
        camps: await camps,
        mornings: await mornings,
      );
    });

/// Baş Antrenör ve Branş ana sayfası: takımın bugünkü antrenmanları.
final teamTodayTrainingProvider = FutureProvider.autoDispose
    .family<List<TeamTraining>, String>((ref, teamId) async {
      final now = DateTime.now();
      final week = ref.watch(
        trainingWeekProvider((
          teamId: teamId,
          fighterId: null,
          start: weekStart(now),
        )).future,
      )..ignore();
      final fighters = ref.watch(teamFightersProvider(teamId).future)..ignore();
      // Adlar gelmezse antrenmanlar yine görünür ("Dövüşçü" yazar); kartlar
      // birbirinin hatasından etkilenmez.
      Map<String, String> names;
      try {
        names = {for (final f in await fighters) f.userId: f.fullName};
      } catch (_) {
        names = const {};
      }
      return teamTodaysTrainings(await week, names, now);
    });

/// Dövüşçü kimliği → ad. Fizyo ve Branş kartları satırlarda ad gösterir.
Future<Map<String, String>> _names(Ref ref, String teamId) async => {
  for (final f in await ref.watch(teamFightersProvider(teamId).future))
    f.userId: f.fullName,
};

/// Bugün geçerli bayraklar (Fizyo ve Branş ana sayfası).
final teamFlagsProvider = FutureProvider.autoDispose
    .family<List<NamedFlag>, String>((ref, teamId) async {
      final restrictions = ref.watch(restrictionsProvider(teamId).future)
        ..ignore();
      final names = _names(ref, teamId)..ignore();
      return activeFlags(await restrictions, await names, DateTime.now());
    });

/// Baş Antrenör, Fizyo ve Branş ana sayfası: takım durumu halkası.
final teamReadinessProvider = FutureProvider.autoDispose
    .family<TeamReadiness, String>((ref, teamId) async {
      final fighters = ref.watch(teamFightersProvider(teamId).future)..ignore();
      final restrictions = ref.watch(restrictionsProvider(teamId).future)
        ..ignore();
      return teamReadiness(await fighters, await restrictions, DateTime.now());
    });

/// Fizyo ana sayfası: ağrı ve sakatlık haritası.
final teamBodyMapProvider = FutureProvider.autoDispose
    .family<List<BodyRegion>, String>((ref, teamId) async {
      final pains = ref.watch(painReportsProvider(teamId).future)..ignore();
      final injuries = ref.watch(injuriesProvider(teamId).future)..ignore();
      final names = _names(ref, teamId)..ignore();
      return bodyRegions(await pains, await injuries, await names);
    });

/// Fizyo ana sayfası: kilo uyarıları.
final teamWeightAlertsProvider = FutureProvider.autoDispose
    .family<List<WeightAlert>, String>((ref, teamId) async {
      final fighters = ref.watch(teamFightersProvider(teamId).future)..ignore();
      final camps = ref.watch(teamActiveCampsProvider(teamId).future)..ignore();
      final mornings = ref.watch(teamMorningsProvider(teamId).future)..ignore();
      return weightAlerts(
        fighters: await fighters,
        camps: await camps,
        mornings: await mornings,
      );
    });

/// Ana sayfadaki "Son sparringler" sayısı.
const homeSparringLimit = 3;

/// Branş ana sayfası: S24'ün ilk sayfasından en yeni 3 kayıt.
final teamRecentSparringProvider = FutureProvider.autoDispose
    .family<List<NamedSparring>, String>((ref, teamId) async {
      final page = ref.watch(
        sparringListProvider((
          teamId: teamId,
          fighterId: null,
          query: '',
          intensity: null,
          from: null,
          to: null,
        )).future,
      )..ignore();
      final names = _names(ref, teamId)..ignore();
      final resolved = await names;
      return [
        for (final s in (await page).items.take(homeSparringLimit))
          NamedSparring(resolved[s.fighterId] ?? unknownFighterName, s),
      ];
    });

/// Branş ana sayfası: taslak (yayınlanmamış) analizler, dövüşçü adıyla.
final teamDraftAnalysesProvider = FutureProvider.autoDispose
    .family<List<NamedDraft>, String>((ref, teamId) async {
      ref.watch(authUserIdProvider);
      final drafts =
          ref
              .watch(analysisRepositoryProvider)
              .fetchDrafts(teamId, DateTime.now())
            ..ignore();
      final names = _names(ref, teamId)..ignore();
      final resolved = await names;
      return [
        for (final d in await drafts)
          NamedDraft(resolved[d.fighterId] ?? unknownFighterName, d),
      ];
    });

/// Ana sayfa kartlarının kaynaklarını yeniden okutur (uygulama öne gelince).
/// "Bugün"ü hesaplayan kartlar bunları izlediği için günleri de yenilenir.
/// Sayfa sayfa yüklenen listeler ve formların kaynakları burada yoktur:
/// kaydırma yeri ve yazılanlar kaybolmasın.
void refreshDashboard(WidgetRef ref) {
  ref.invalidate(restrictionsProvider);
  ref.invalidate(painReportsProvider);
  ref.invalidate(injuriesProvider);
  ref.invalidate(trainingWeekProvider);
  ref.invalidate(activeCampProvider);
  ref.invalidate(teamActiveCampsProvider);
  ref.invalidate(teamMorningsProvider);
  ref.invalidate(weightLogsProvider);
  ref.invalidate(fighterWellnessProvider);
}
