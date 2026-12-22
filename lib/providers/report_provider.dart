import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/team_role.dart';
import '../models/daily_entry.dart';
import '../models/fight_camp.dart';
import '../models/pain_report.dart';
import '../models/report.dart';
import '../models/sparring.dart';
import '../models/training_session.dart' show withinCamp;
import '../models/weight_log.dart';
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

class ReportActions {
  ReportActions(this._ref);

  final Ref _ref;

  /// Kampın raporunu PDF yapar ve telefona kaydeder (FR-38). [role]ün
  /// görmediği bölüm hiç sorgulanmaz. Verilerden biri okunamazsa hata fırlatır:
  /// eksik rapor inmez. [fighterName] yoksa (dövüşçünün kendi raporu)
  /// profilden okunur.
  /// Kaydedildiyse `true` döner.
  Future<bool> downloadPdf({
    required TeamRole role,
    required String teamId,
    required FightCamp camp,
    String? fighterName,
    String? teamName,
  }) async {
    final data = await _load(role, teamId, camp, fighterName, teamName);
    final bytes = await _ref.read(reportPdfProvider)(data);
    return _ref.read(savePdfProvider)(bytes, data.fileName);
  }

  Future<CampReportData> _load(
    TeamRole role,
    String teamId,
    FightCamp camp,
    String? fighterName,
    String? teamName,
  ) async {
    final id = camp.fighterId;
    final from = camp.startDate;
    final to = camp.endDate;
    final body = canSeeBodyReport(role);
    final canSpar = canSeeSparringReport(role);
    final reports = _ref.read(reportRepositoryProvider);
    final sparrings = _ref.read(sparringRepositoryProvider);
    final health = _ref.read(healthRepositoryProvider);

    // Hepsi aynı anda okunur. `Future.wait` ilk hatayı olduğu gibi fırlatır.
    final results = await Future.wait<Object?>([
      fighterName == null
          ? _ref
                .read(profileRepositoryProvider)
                .fetch(id)
                .then((p) => p.fullName)
          : Future.value(fighterName),
      reports.fetchTraining(teamId, camp.id),
      _ref.read(trainingRepositoryProvider).fetchRange(teamId, id, from, to),
      canSpar ? reports.fetchSparring(teamId, camp.id) : Future.value(),
      canSpar ? sparrings.fetchRange(teamId, id, from, to) : Future.value(),
      body
          ? _ref.read(weightRepositoryProvider).fetchLogs(teamId, id)
          : Future.value(),
      body
          ? _ref
                .read(checkinRepositoryProvider)
                .fetchRange(teamId, id, from, to)
          : Future.value(),
      body
          ? health.fetchPainReports(teamId, fighterId: id, from: from, to: to)
          : Future.value(),
      body ? health.fetchInjuries(teamId) : Future.value(),
    ]);
    final weights = results[5] as List<WeightLog>?;
    final injuries = results[8] as List<Injury>?;
    return CampReportData(
      camp: camp,
      fighterName: results[0]! as String,
      teamName: teamName,
      createdAt: DateTime.now(),
      training: results[1]! as TrainingSummary,
      trainings: (results[2]! as List).cast(),
      sparring: results[3] as SparringSummary?,
      sparrings: results[4] as List<SparringSession>?,
      weights: weights == null
          ? null
          : [
              for (final l in weights)
                if (withinCamp(l.date, from, to)) l,
            ],
      checkins: results[6] as List<DatedCheckin>?,
      pains: results[7] as List<PainReport>?,
      injuries: injuries == null
          ? null
          : [
              for (final i in injuries)
                if (i.fighterId == id && withinCamp(i.occurredOn, from, to)) i,
            ],
    );
  }
}

final reportActionsProvider = Provider<ReportActions>(ReportActions.new);
