import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pain_report.dart';
import '../models/sparring.dart' show Restriction;
import 'auth_provider.dart';
import 'camp_provider.dart' show FighterKey;
import 'repository_providers.dart';
import 'sparring_provider.dart' show fighterRestrictionsProvider;

/// S21: bölge listesi (sistem verisi, sık değişmez).
final injuryCategoriesProvider =
    FutureProvider.autoDispose<List<InjuryCategory>>((ref) {
      ref.watch(authUserIdProvider);
      return ref.watch(healthRepositoryProvider).fetchCategories();
    });

/// S26: takımın ağrı bildirimleri (dövüşçüde yalnız kendisininkiler).
final painReportsProvider = FutureProvider.autoDispose
    .family<List<PainReport>, String>((ref, teamId) {
      ref.watch(authUserIdProvider);
      return ref.watch(healthRepositoryProvider).fetchPainReports(teamId);
    });

typedef CampPainKey = ({
  String teamId,
  String fighterId,
  DateTime from,
  DateTime to,
});

/// S17 "Sağlık" sekmesi: bir dövüşçünün kamp tarihlerindeki bildirimleri.
final campPainReportsProvider = FutureProvider.autoDispose
    .family<List<PainReport>, CampPainKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(healthRepositoryProvider)
          .fetchPainReports(
            key.teamId,
            fighterId: key.fighterId,
            from: key.from,
            to: key.to,
          );
    });

/// S26: takımın sakatlıkları (dövüşçüde yalnız kendisininkiler).
final injuriesProvider = FutureProvider.autoDispose
    .family<List<Injury>, String>((ref, teamId) {
      ref.watch(authUserIdProvider);
      return ref.watch(healthRepositoryProvider).fetchInjuries(teamId);
    });

typedef InjuryKey = ({String teamId, String id});

/// S27: tek sakatlık.
final injuryProvider = FutureProvider.autoDispose
    .family<Injury?, InjuryKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref.watch(healthRepositoryProvider).fetchInjury(key.teamId, key.id);
    });

/// S27: sakatlığın güncelleme zaman çizelgesi.
final injuryUpdatesProvider = FutureProvider.autoDispose
    .family<List<InjuryUpdate>, String>((ref, injuryId) {
      ref.watch(authUserIdProvider);
      return ref.watch(healthRepositoryProvider).fetchUpdates(injuryId);
    });

/// S28 ve dövüşçü ana sayfası: takımın bayrakları (dövüşçüde kendisininkiler).
final restrictionsProvider = FutureProvider.autoDispose
    .family<List<Restriction>, String>((ref, teamId) {
      ref.watch(authUserIdProvider);
      return ref.watch(healthRepositoryProvider).fetchRestrictions(teamId);
    });

class HealthActions {
  HealthActions(this._ref);

  final Ref _ref;

  Future<void> reportPain({
    required FighterKey key,
    required int categoryId,
    required int painLevel,
    String? note,
  }) async {
    await _ref
        .read(healthRepositoryProvider)
        .reportPain(
          teamId: key.teamId,
          fighterId: key.fighterId,
          categoryId: categoryId,
          painLevel: painLevel,
          note: note,
        );
    _refreshPainReports();
  }

  Future<String> createInjury({
    required String teamId,
    required String fighterId,
    required int categoryId,
    required int severity,
    required DateTime occurredOn,
    String? diagnosisNote,
  }) async {
    final id = await _ref
        .read(healthRepositoryProvider)
        .createInjury(
          teamId: teamId,
          fighterId: fighterId,
          categoryId: categoryId,
          severity: severity,
          occurredOn: occurredOn,
          diagnosisNote: diagnosisNote,
        );
    _ref.invalidate(injuriesProvider);
    return id;
  }

  Future<void> addUpdate({
    required String injuryId,
    required String status,
    required String note,
  }) async {
    await _ref
        .read(healthRepositoryProvider)
        .addUpdate(injuryId: injuryId, status: status, note: note);
    // Durum sakatlıkta da değiştiği için ikisi birden yenilenir.
    _ref.invalidate(injuryUpdatesProvider);
    _ref.invalidate(injuryProvider);
    _ref.invalidate(injuriesProvider);
  }

  Future<void> createRestriction({
    required String teamId,
    required String fighterId,
    required String level,
    required DateTime startsOn,
    DateTime? endsOn,
    String? publicNote,
  }) async {
    await _ref
        .read(healthRepositoryProvider)
        .createRestriction(
          teamId: teamId,
          fighterId: fighterId,
          level: level,
          startsOn: startsOn,
          endsOn: endsOn,
          publicNote: publicNote,
        );
    _refreshRestrictions();
  }

  Future<void> endRestriction(String id, DateTime endsOn) async {
    await _ref.read(healthRepositoryProvider).endRestriction(id, endsOn);
    _refreshRestrictions();
  }

  /// Sparring formundaki uyarı da aynı tabloyu okur.
  void _refreshRestrictions() {
    _ref.invalidate(restrictionsProvider);
    _ref.invalidate(fighterRestrictionsProvider);
  }

  Future<void> markReviewed(String id) async {
    await _ref.read(healthRepositoryProvider).markReviewed(id);
    _refreshPainReports();
  }

  void _refreshPainReports() {
    _ref.invalidate(painReportsProvider);
    _ref.invalidate(campPainReportsProvider);
  }
}

final healthActionsProvider = Provider<HealthActions>(HealthActions.new);
