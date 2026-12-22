import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_entry.dart';
import '../models/fight_camp.dart';
import '../models/report.dart';
import 'auth_provider.dart';
import 'camp_provider.dart';
import 'repository_providers.dart';

typedef CampKey = ({String teamId, String campId});

typedef CheckinRange = ({
  String teamId,
  String fighterId,
  DateTime from,
  DateTime to,
});

/// S32 kamp seçimi: dövüşçünün kampları, yeniden eskiye (kilo hedefleriyle).
final reportCampsProvider = FutureProvider.autoDispose
    .family<List<FightCamp>, FighterKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(campRepositoryProvider)
          .fetchFighterCamps(key.teamId, key.fighterId);
    });

/// Dövüşçünün kamp seçimi: bütün takımlardaki kendi kampları (FR-35).
final ownCampsProvider = FutureProvider.autoDispose
    .family<List<FightCamp>, String>((ref, fighterId) {
      ref.watch(authUserIdProvider);
      return ref.watch(campRepositoryProvider).fetchOwnCamps(fighterId);
    });

final trainingReportProvider = FutureProvider.autoDispose
    .family<TrainingSummary, CampKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(reportRepositoryProvider)
          .fetchTraining(key.teamId, key.campId);
    });

final sparringReportProvider = FutureProvider.autoDispose
    .family<SparringSummary?, CampKey>((ref, key) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(reportRepositoryProvider)
          .fetchSparring(key.teamId, key.campId);
    });

/// Kampın tarih aralığındaki günlük durum kayıtları, eskiden yeniye.
final checkinReportProvider = FutureProvider.autoDispose
    .family<List<DatedCheckin>, CheckinRange>((ref, range) {
      ref.watch(authUserIdProvider);
      return ref
          .watch(checkinRepositoryProvider)
          .fetchRange(range.teamId, range.fighterId, range.from, range.to);
    });
