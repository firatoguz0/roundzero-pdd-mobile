import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/repositories/notification_repository.dart';
import 'package:roundzero/models/app_notification.dart';
import 'package:roundzero/models/daily_entry.dart';
import 'package:roundzero/models/weight_log.dart';
import 'package:roundzero/repositories/checkin_repository.dart';
import 'package:roundzero/repositories/weight_repository.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/main.dart';
import 'package:roundzero/models/analysis.dart';
import 'package:roundzero/repositories/analysis_repository.dart';
import 'package:roundzero/models/fight_camp.dart';
import 'package:roundzero/models/fighter.dart';
import 'package:roundzero/models/fighter_profile.dart';
import 'package:roundzero/models/membership.dart';
import 'package:roundzero/models/opponent.dart';
import 'package:roundzero/models/permissions.dart';
import 'package:roundzero/models/profile.dart';
import 'package:roundzero/models/team_invite.dart';
import 'package:roundzero/models/team_member.dart';
import 'package:roundzero/providers/repository_providers.dart';
import 'package:roundzero/repositories/auth_repository.dart';
import 'package:roundzero/repositories/camp_repository.dart';
import 'package:roundzero/repositories/fighter_repository.dart';
import 'package:roundzero/models/pain_report.dart';
import 'package:roundzero/repositories/health_repository.dart';
import 'package:roundzero/repositories/invite_repository.dart';
import 'package:roundzero/repositories/opponent_repository.dart';
import 'package:roundzero/repositories/profile_repository.dart';
import 'package:roundzero/repositories/team_repository.dart';
import 'package:roundzero/models/sparring.dart';
import 'package:roundzero/models/report.dart';
import 'package:roundzero/repositories/report_repository.dart';
import 'package:roundzero/repositories/sparring_repository.dart';
import 'package:roundzero/models/training_session.dart';
import 'package:roundzero/repositories/training_repository.dart';
import 'package:roundzero/services/active_team_store.dart';
import 'package:roundzero/services/theme_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Gerçek Supabase yerine geçen sahte oturum servisi.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({String? userId}) {
    _userId = userId;
  }

  String? _userId;
  final _events = StreamController<AuthState>.broadcast();

  /// Sonraki `signIn` / `signUp` / `updatePassword` çağrısında fırlatılır.
  AppFailure? failure;

  /// `false` ise kayıt başarılı olur ama oturum açılmaz ("Confirm email" açık).
  bool signUpOpensSession = true;

  final signUpCalls = <({String email, String fullName, bool consent})>[];
  final signInCalls = <String>[];
  final resetCalls = <String>[];
  final passwordUpdates = <String>[];
  final passwordChanges = <({String current, String next})>[];
  var signOutCount = 0;

  @override
  String? get currentUserId => _userId;

  @override
  Stream<AuthState> authChanges() async* {
    yield AuthState(AuthChangeEvent.initialSession, null);
    yield* _events.stream;
  }

  void _emit(AuthChangeEvent event) => _events.add(AuthState(event, null));

  /// Sahte bir "şifre sıfırlama bağlantısına dokunuldu" olayı.
  void openRecoveryLink() {
    _userId = 'u1';
    _emit(AuthChangeEvent.passwordRecovery);
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required bool healthConsent,
  }) async {
    _throwIfFailing();
    signUpCalls.add((email: email, fullName: fullName, consent: healthConsent));
    if (!signUpOpensSession) return false;
    _userId = 'u1';
    _emit(AuthChangeEvent.signedIn);
    return true;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _throwIfFailing();
    signInCalls.add(email);
    _userId = 'u1';
    _emit(AuthChangeEvent.signedIn);
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    _userId = null;
    _emit(AuthChangeEvent.signedOut);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    _throwIfFailing();
    resetCalls.add(email);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    _throwIfFailing();
    passwordUpdates.add(newPassword);
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    _throwIfFailing();
    passwordChanges.add((current: current, next: next));
  }

  void _throwIfFailing() {
    final f = failure;
    if (f != null) throw f;
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.name = 'Emre Kaya'});

  final String name;
  AppFailure? failure;

  @override
  Future<Profile> fetch(String userId) async {
    if (failure != null) throw failure!;
    return Profile(
      id: userId,
      fullName: name,
      createdAt: DateTime(2026, 12, 13),
    );
  }

  final updates = <({String fullName, String? phone})>[];
  AppFailure? deleteFailure;
  var deleteCount = 0;

  @override
  Future<void> deleteAccount() async {
    if (deleteFailure != null) throw deleteFailure!;
    deleteCount++;
  }

  final fighterUpdates = <FighterProfile>[];

  /// Sunucuya giden sütunlar.
  final fighterChanges = <Map<String, dynamic>>[];

  /// Sunucudaki dövüşçü kaydı; boşsa boş profil döner.
  FighterProfile? fighter;

  @override
  Future<void> update(
    String userId, {
    required String fullName,
    String? phone,
  }) async => updates.add((fullName: fullName, phone: phone));

  @override
  Future<FighterProfile?> fetchFighter(String userId) async =>
      fighter ?? FighterProfile(userId: userId);

  @override
  Future<void> updateFighter(
    FighterProfile fighter, {
    FighterProfile? before,
  }) async {
    fighterUpdates.add(fighter);
    fighterChanges.add(fighter.toUpdate(before));
  }

  @override
  Future<List<WeightClass>> fetchWeightClasses() async => const [
    WeightClass(id: 1, name: 'Hafif', limitKg: 70.3),
  ];
}

class FakeThemeStore implements ThemeStore {
  bool isLight = false;

  @override
  Future<bool> readIsLight() async => isLight;

  @override
  Future<void> write({required bool isLight}) async => this.isLight = isLight;
}

class FakeTeamRepository implements TeamRepository {
  FakeTeamRepository({this.memberships = const []});

  List<Membership> memberships;
  AppFailure? failure;
  var fetchCount = 0;

  @override
  Future<List<Membership>> fetchMemberships(String userId) async {
    fetchCount++;
    if (failure != null) throw failure!;
    return memberships;
  }

  /// Sonraki `createTeam` / `joinTeam` çağrısında fırlatılır.
  AppFailure? actionFailure;

  /// Davet kodunun verdiği rol.
  TeamRole joinRole = TeamRole.fighter;

  final createdNames = <String>[];
  final joinedCodes = <String>[];

  @override
  Future<String> createTeam(String name) async {
    if (actionFailure != null) throw actionFailure!;
    createdNames.add(name.trim());
    final id = 'new-${createdNames.length}';
    memberships = [
      ...memberships,
      membership(TeamRole.headCoach, team: id, name: name.trim()),
    ];
    return id;
  }

  @override
  Future<String> joinTeam(String code) async {
    if (actionFailure != null) throw actionFailure!;
    joinedCodes.add(code);
    final id = 'joined-${joinedCodes.length}';
    memberships = [...memberships, membership(joinRole, team: id)];
    return id;
  }

  @override
  Future<Permissions> fetchPermissions(TeamRole role) async => Permissions({
    'weight:read',
    if (role == TeamRole.headCoach) ...['invites:create', 'members:update'],
    if (role == TeamRole.headCoach) 'opponents:delete',
    if (role == TeamRole.headCoach) ...['camps:create', 'camps:update'],
    if (role == TeamRole.headCoach || role == TeamRole.assistantCoach) ...[
      'analyses:update',
      'opponents:create',
      'opponents:update',
    ],
  });

  List<TeamMember> members = [];

  final leftTeams = <String>[];
  LeaveOutcome outcome = LeaveOutcome.leave;

  @override
  Future<LeaveOutcome> leaveOutcome(String teamId) async => outcome;

  @override
  Future<void> leaveTeam(String teamId) async {
    if (actionFailure != null) throw actionFailure!;
    leftTeams.add(teamId);
    memberships = memberships.where((m) => m.teamId != teamId).toList();
  }

  final manageCalls =
      <({String memberId, TeamRole role, String? discipline, bool remove})>[];

  @override
  Future<List<TeamMember>> fetchMembers(String teamId) async => members;

  @override
  Future<void> manageMember({
    required String memberId,
    required TeamRole role,
    String? discipline,
    bool remove = false,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    manageCalls.add((
      memberId: memberId,
      role: role,
      discipline: discipline,
      remove: remove,
    ));
    if (remove) members = members.where((m) => m.id != memberId).toList();
  }
}

class FakeInviteRepository implements InviteRepository {
  List<TeamInvite> invites = [];
  final created = <({TeamRole role, int days, int maxUses})>[];
  final revoked = <String>[];

  @override
  Future<List<TeamInvite>> fetchInvites(String teamId) async => invites;

  @override
  Future<String> createInvite({
    required String teamId,
    required TeamRole role,
    required int days,
    required int maxUses,
  }) async {
    created.add((role: role, days: days, maxUses: maxUses));
    final code = 'KOD000000${created.length}';
    invites = [
      ...invites,
      TeamInvite(
        id: 'i${created.length}',
        code: code,
        role: role,
        expiresAt: DateTime.now().add(Duration(days: days)),
        maxUses: maxUses,
        usedCount: 0,
      ),
    ];
    return code;
  }

  @override
  Future<void> revokeInvite(String inviteId) async {
    revoked.add(inviteId);
    invites = invites.where((i) => i.id != inviteId).toList();
  }
}

class FakeOpponentRepository implements OpponentRepository {
  List<Opponent> opponents = [];

  /// Sonraki kaydetme veya silmede fırlatılır.
  AppFailure? actionFailure;

  final saved = <Opponent>[];
  final deleted = <String>[];

  @override
  Future<List<Opponent>> fetchPage(
    String teamId, {
    String query = '',
    int? weightClassId,
    String? stance,
    int offset = 0,
  }) async => opponents
      .where(
        (o) =>
            o.teamId == teamId &&
            o.fullName.toLowerCase().contains(query.toLowerCase()) &&
            (weightClassId == null || o.weightClassId == weightClassId) &&
            (stance == null || o.stance == stance),
      )
      .skip(offset)
      .take(opponentPageSize)
      .toList();

  @override
  Future<Opponent?> fetchById(String teamId, String id) async =>
      opponents.where((o) => o.teamId == teamId && o.id == id).firstOrNull;

  @override
  Future<void> create(Opponent opponent) async {
    _save(opponent);
    opponents = [
      ...opponents,
      Opponent(
        id: 'new-${saved.length}',
        version: 1,
        teamId: opponent.teamId,
        fullName: opponent.fullName,
      ),
    ];
  }

  @override
  Future<void> update(Opponent opponent) async => _save(opponent);

  void _save(Opponent opponent) {
    if (actionFailure != null) throw actionFailure!;
    saved.add(opponent);
  }

  @override
  Future<void> delete(String teamId, String id) async {
    if (actionFailure != null) throw actionFailure!;
    deleted.add(id);
    opponents = opponents.where((o) => o.id != id).toList();
  }
}

/// Veritabanındaki gibi sürüm denetleyen sahte analiz deposu.
class FakeAnalysisRepository implements AnalysisRepository {
  OpponentAnalysis? analysis;

  /// Yapılan istekler: 'save', 'round 1', 'publish'.
  final calls = <String>[];

  /// Sonraki raunt kaydında bir kez fırlatılır.
  AppFailure? roundFailure;

  @override
  Future<OpponentAnalysis?> fetch(String fightId) async => analysis;

  /// `fetchDrafts`in döndürdüğü taslaklar (Branş ana sayfası).
  List<DraftAnalysis> drafts = [];

  @override
  Future<List<DraftAnalysis>> fetchDrafts(
    String teamId,
    DateTime today,
  ) async => drafts;

  void _check(int version) {
    if (version != analysis!.version) {
      throw const AppFailure(AnalysisRepository.stale);
    }
  }

  @override
  Future<OpponentAnalysis> save(OpponentAnalysis draft) async {
    calls.add('save');
    if (draft.id.isEmpty) {
      if (analysis != null) throw const AppFailure('Bu maçın analizi var.');
      return analysis = draft.copyWith(id: 'a1');
    }
    _check(draft.version);
    analysis = draft.copyWith(
      version: draft.version + 1,
      isPublished: analysis!.isPublished,
      rounds: analysis!.rounds,
    );
    return draft.copyWith(version: analysis!.version);
  }

  @override
  Future<OpponentAnalysis> publish(OpponentAnalysis draft) async {
    calls.add('publish');
    _check(draft.version);
    analysis = analysis!.copyWith(
      version: draft.version + 1,
      isPublished: true,
    );
    return draft.copyWith(version: draft.version + 1, isPublished: true);
  }

  @override
  Future<RoundAnalysis> saveRound(
    String analysisId,
    RoundAnalysis round,
  ) async {
    calls.add('round ${round.roundNo}');
    final failure = roundFailure;
    roundFailure = null;
    if (failure != null) throw failure;
    final stored = analysis!.rounds[round.roundNo];
    if (stored?.id != (round.id.isEmpty ? null : round.id) ||
        (stored != null && stored.version != round.version)) {
      throw const AppFailure(AnalysisRepository.stale);
    }
    final saved = RoundAnalysis(
      id: 'r${round.roundNo}',
      version: stored == null ? 1 : stored.version + 1,
      roundNo: round.roundNo,
      tendencies: round.tendencies,
      strengths: round.strengths,
      weaknesses: round.weaknesses,
      plan: round.plan,
    );
    analysis = analysis!.withRound(saved);
    return saved;
  }
}

class FakeFighterRepository implements FighterRepository {
  List<Fighter> fighters = [];
  AppFailure? failure;

  @override
  Future<List<Fighter>> fetchFighters(String teamId) async {
    if (failure != null) throw failure!;
    return fighters;
  }
}

class FakeCampRepository implements CampRepository {
  List<FightCamp> camps = [];
  AppFailure? actionFailure;
  final created = <NewCamp>[];
  final updated = <CampChanges>[];
  final completed = <({String fightId, String result, String? method})>[];
  final cancelled = <String>[];
  final weighIns = <({String campId, double kg})>[];

  @override
  Future<void> saveWeighIn(String teamId, FightCamp camp, double kg) async {
    if (actionFailure != null) throw actionFailure!;
    weighIns.add((campId: camp.id, kg: kg));
  }

  @override
  Future<FightCamp?> fetchById(String teamId, String id) async =>
      camps.where((c) => c.id == id).firstOrNull;

  @override
  Future<void> update(CampChanges changes) async {
    if (actionFailure != null) throw actionFailure!;
    updated.add(changes);
  }

  @override
  Future<void> complete(String fightId, String result, String? method) async {
    if (actionFailure != null) throw actionFailure!;
    completed.add((fightId: fightId, result: result, method: method));
  }

  @override
  Future<void> cancel(String campId) async {
    if (actionFailure != null) throw actionFailure!;
    cancelled.add(campId);
  }

  @override
  Future<FightCamp?> fetchByFight(String teamId, String fightId) async =>
      camps.where((c) => c.fightId == fightId).firstOrNull;

  @override
  Future<List<FightCamp>> fetchFighterCamps(
    String teamId,
    String fighterId,
  ) async {
    return [
      for (final c in camps)
        if (c.fighterId == fighterId) c,
    ]..sort((a, b) => b.startDate.compareTo(a.startDate));
  }

  @override
  Future<List<FightCamp>> fetchOwnCamps(String fighterId) =>
      fetchFighterCamps('', fighterId);

  @override
  Future<List<FightCamp>> fetchPage(
    String teamId, {
    String? status,
    int offset = 0,
  }) async => camps
      .where((c) => status == null || c.status == status)
      .skip(offset)
      .take(campPageSize)
      .toList();

  @override
  Future<List<FightCamp>> fetchActiveCamps(String teamId) async => [
    for (final c in camps)
      if (c.status == 'active') c,
  ];

  @override
  Future<FightCamp?> fetchActive(String teamId, String fighterId) async => camps
      .where((c) => c.fighterId == fighterId && c.status == 'active')
      .firstOrNull;

  @override
  Future<void> create(NewCamp camp) async {
    if (actionFailure != null) throw actionFailure!;
    created.add(camp);
  }
}

class FakeWeightRepository implements WeightRepository {
  Map<String, double> today = {};
  List<WeightLog> logs = [];
  final corrected = <({String id, double kg})>[];

  /// `fetchMornings`in döndürdüğü: dövüşçü → sabah tartıları.
  Map<String, List<WeightLog>> mornings = {};

  @override
  Future<Map<String, List<WeightLog>>> fetchMornings(
    String teamId,
    DateTime from,
  ) async => mornings;

  /// `fetchLogs` çağrı sayısı ve (verilirse) fırlattığı hata.
  var logFetches = 0;
  AppFailure? fetchFailure;

  @override
  Future<List<WeightLog>> fetchLogs(String teamId, String fighterId) async {
    logFetches++;
    if (fetchFailure != null) throw fetchFailure!;
    return logs;
  }

  @override
  Future<void> updateKg(String id, double kg) async {
    if (actionFailure != null) throw actionFailure!;
    corrected.add((id: id, kg: kg));
  }

  AppFailure? actionFailure;
  final saved = <({String? campId, String period, double kg})>[];

  @override
  Future<Map<String, double>> fetchDay(
    String teamId,
    String fighterId,
    DateTime date,
  ) async => today;

  @override
  Future<void> save({
    required String teamId,
    required String fighterId,
    required String? campId,
    required DateTime date,
    required String period,
    required double kg,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    saved.add((campId: campId, period: period, kg: kg));
  }
}

class FakeCheckinRepository implements CheckinRepository {
  DailyCheckin? today;
  final saved = <DailyCheckin>[];

  /// `fetchRange`in döndürdüğü kayıtlar (ana sayfa "Son 7 gün" kartı).
  List<DatedCheckin> range = [];

  @override
  Future<List<DatedCheckin>> fetchRange(
    String teamId,
    String fighterId,
    DateTime from,
    DateTime to,
  ) async => range;

  @override
  Future<DailyCheckin?> fetchDay(
    String teamId,
    String fighterId,
    DateTime date,
  ) async => today;

  @override
  Future<void> save({
    required String teamId,
    required String fighterId,
    required DateTime date,
    required DailyCheckin checkin,
  }) async => saved.add(checkin);
}

class FakeTrainingRepository implements TrainingRepository {
  List<TrainingSession> sessions = [];
  AppFailure? actionFailure;
  final created = <({TrainingPlan plan, String? campId})>[];
  final planUpdates = <({String id, TrainingPlan plan})>[];
  final reports = <({String id, String status, int? rpe, String? note})>[];
  final cancelled = <String>[];

  /// Dolu ise haftanın sorgusu bu hatayı verir.
  AppFailure? weekFailure;

  /// Haftaya bakılmaz; testler yalnız bu haftanın kayıtlarını verir.
  @override
  Future<List<TrainingSession>> fetchWeek(
    String teamId,
    DateTime start, {
    String? fighterId,
  }) async {
    if (weekFailure != null) throw weekFailure!;
    return sessions
        .where((s) => fighterId == null || s.fighterId == fighterId)
        .toList();
  }

  @override
  Future<List<TrainingSession>> fetchRange(
    String teamId,
    String fighterId,
    DateTime from,
    DateTime to,
  ) async => [
    for (final s in sessions)
      if (s.fighterId == fighterId &&
          !s.isCancelled &&
          withinCamp(s.scheduledAt, from, to))
        s,
  ];

  @override
  Future<TrainingSession?> fetchById(String teamId, String id) async =>
      sessions.where((s) => s.id == id).firstOrNull;

  @override
  Future<void> create(TrainingPlan plan, {String? campId}) async {
    if (actionFailure != null) throw actionFailure!;
    created.add((plan: plan, campId: campId));
  }

  @override
  Future<void> updatePlan(TrainingSession session, TrainingPlan plan) async {
    if (actionFailure != null) throw actionFailure!;
    planUpdates.add((id: session.id, plan: plan));
  }

  @override
  Future<void> report(
    TrainingSession session, {
    required String status,
    int? rpe,
    String? note,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    reports.add((id: session.id, status: status, rpe: rpe, note: note));
    // Sunucu gibi: kayıt değişir, sürüm artar.
    sessions = [
      for (final s in sessions)
        if (s.id != session.id)
          s
        else
          TrainingSession(
            id: s.id,
            version: s.version + 1,
            fighterId: s.fighterId,
            type: s.type,
            title: s.title,
            scheduledAt: s.scheduledAt,
            durationMin: s.durationMin,
            status: status,
            campId: s.campId,
            rpe: rpe,
            coachNote: s.coachNote,
            fighterNote: note,
          ),
    ];
  }

  @override
  Future<void> cancel(TrainingSession session) async {
    if (actionFailure != null) throw actionFailure!;
    cancelled.add(session.id);
  }
}

class FakeSparringRepository implements SparringRepository {
  List<SparringSession> sessions = [];
  List<Restriction> restrictions = [];
  AppFailure? actionFailure;
  final filters = <SparringFilter>[];
  final created = <({SparringPlan plan, String? campId})>[];
  final updated = <SparringPlan>[];
  final deleted = <String>[];
  final addedRounds = <int>[];
  final updatedRounds = <SparringRound>[];
  final deletedRounds = <String>[];

  void _throwIfFailing() {
    if (actionFailure != null) throw actionFailure!;
  }

  @override
  Future<List<SparringSession>> fetchPage(
    SparringFilter filter, {
    int offset = 0,
  }) async {
    filters.add(filter);
    return sessions
        .where(
          (s) =>
              (filter.fighterId == null || s.fighterId == filter.fighterId) &&
              (filter.intensity == null || s.intensity == filter.intensity) &&
              (filter.from == null || !s.date.isBefore(filter.from!)) &&
              (filter.to == null || !s.date.isAfter(filter.to!)) &&
              s.partnerName.toLowerCase().contains(filter.query.toLowerCase()),
        )
        .skip(offset)
        .take(sparringPageSize)
        .toList();
  }

  /// Kaç kez okunduğu: rolün görmediği bölüm sorgulanmamalı.
  var rangeFetches = 0;

  @override
  Future<List<SparringSession>> fetchRange(
    String teamId,
    String fighterId,
    DateTime from,
    DateTime to,
  ) async {
    rangeFetches++;
    return [
      for (final s in sessions)
        if (s.fighterId == fighterId && withinCamp(s.date, from, to)) s,
    ];
  }

  @override
  Future<SparringSession?> fetchById(String teamId, String id) async =>
      sessions.where((s) => s.id == id).firstOrNull;

  @override
  Future<List<Restriction>> fetchRestrictions(
    String teamId,
    String fighterId,
  ) async => restrictions;

  @override
  Future<String> create(SparringPlan plan, {String? campId}) async {
    _throwIfFailing();
    created.add((plan: plan, campId: campId));
    return 'yeni';
  }

  @override
  Future<void> update(SparringSession session, SparringPlan plan) async {
    _throwIfFailing();
    updated.add(plan);
  }

  @override
  Future<void> delete(String id) async {
    _throwIfFailing();
    deleted.add(id);
  }

  @override
  Future<void> addRound(String sparringId, int roundNo) async {
    _throwIfFailing();
    addedRounds.add(roundNo);
  }

  @override
  Future<void> updateRound(SparringRound round) async {
    _throwIfFailing();
    updatedRounds.add(round);
  }

  @override
  Future<void> deleteRound(String id) async {
    _throwIfFailing();
    deletedRounds.add(id);
  }
}

class FakeHealthRepository implements HealthRepository {
  /// Verilirse `reportPain` bu tamamlanana kadar bekler (yavaş bağlantı).
  Completer<void>? holdSave;

  List<InjuryCategory> categories = const [
    InjuryCategory(id: 1, name: 'Diz'),
    InjuryCategory(id: 2, name: 'Omuz'),
  ];
  List<PainReport> reports = [];

  /// Verilirse ağrı bildirimleri okunurken fırlatılır.
  AppFailure? painFailure;
  AppFailure? actionFailure;
  final reported =
      <
        ({
          String teamId,
          String fighterId,
          int categoryId,
          int level,
          String? note,
        })
      >[];
  final reviewed = <String>[];
  List<Injury> injuries = [];
  List<InjuryUpdate> updates = [];
  List<Restriction> restrictions = [];
  final createdRestrictions =
      <
        ({
          String fighterId,
          String level,
          DateTime startsOn,
          DateTime? endsOn,
          String? note,
        })
      >[];
  final endedRestrictions = <({String id, DateTime endsOn})>[];

  @override
  Future<List<Restriction>> fetchRestrictions(String teamId) async =>
      restrictions;

  @override
  Future<void> createRestriction({
    required String teamId,
    required String fighterId,
    required String level,
    required DateTime startsOn,
    DateTime? endsOn,
    String? publicNote,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    createdRestrictions.add((
      fighterId: fighterId,
      level: level,
      startsOn: startsOn,
      endsOn: endsOn,
      note: publicNote,
    ));
    restrictions = [
      Restriction(
        id: 'r${restrictions.length}',
        fighterId: fighterId,
        level: level,
        startsOn: startsOn,
        endsOn: endsOn,
        publicNote: publicNote,
      ),
      ...restrictions,
    ];
  }

  @override
  Future<void> endRestriction(String id, DateTime endsOn) async {
    if (actionFailure != null) throw actionFailure!;
    endedRestrictions.add((id: id, endsOn: endsOn));
    restrictions = [
      for (final r in restrictions)
        if (r.id == id)
          Restriction(
            id: r.id,
            fighterId: r.fighterId,
            level: r.level,
            startsOn: r.startsOn,
            endsOn: endsOn,
            publicNote: r.publicNote,
          )
        else
          r,
    ];
  }

  final createdInjuries =
      <({String fighterId, int categoryId, int severity, String? note})>[];
  final addedUpdates = <({String injuryId, String status, String note})>[];

  @override
  Future<List<Injury>> fetchInjuries(String teamId) async => injuries;

  @override
  Future<Injury?> fetchInjury(String teamId, String id) async =>
      injuries.where((i) => i.id == id).firstOrNull;

  @override
  Future<List<InjuryUpdate>> fetchUpdates(String injuryId) async => updates;

  @override
  Future<String> createInjury({
    required String teamId,
    required String fighterId,
    required int categoryId,
    required int severity,
    required DateTime occurredOn,
    String? diagnosisNote,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    createdInjuries.add((
      fighterId: fighterId,
      categoryId: categoryId,
      severity: severity,
      note: diagnosisNote,
    ));
    injuries = [
      Injury(
        id: 'new-injury',
        fighterId: fighterId,
        categoryName: 'Diz',
        severity: severity,
        status: injuryActive,
        occurredOn: occurredOn,
        diagnosisNote: diagnosisNote,
      ),
      ...injuries,
    ];
    return 'new-injury';
  }

  @override
  Future<void> addUpdate({
    required String injuryId,
    required String status,
    required String note,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    addedUpdates.add((injuryId: injuryId, status: status, note: note));
    updates = [
      ...updates,
      InjuryUpdate(
        id: 'u${updates.length}',
        status: status,
        note: note,
        createdAt: DateTime(2026, 12, 18, 10),
      ),
    ];
    injuries = [
      for (final i in injuries)
        if (i.id == injuryId)
          Injury(
            id: i.id,
            fighterId: i.fighterId,
            categoryName: i.categoryName,
            severity: i.severity,
            status: status,
            occurredOn: i.occurredOn,
            diagnosisNote: i.diagnosisNote,
          )
        else
          i,
    ];
  }

  @override
  Future<List<InjuryCategory>> fetchCategories() async => categories;

  @override
  Future<List<PainReport>> fetchPainReports(
    String teamId, {
    String? fighterId,
    DateTime? from,
    DateTime? to,
  }) async {
    if (painFailure case final failure?) throw failure;
    return [
      for (final r in reports)
        if ((fighterId == null || r.fighterId == fighterId) &&
            (from == null || !r.createdAt.isBefore(from)) &&
            (to == null ||
                r.createdAt.isBefore(DateTime(to.year, to.month, to.day + 1))))
          r,
    ];
  }

  @override
  Future<void> reportPain({
    required String teamId,
    required String fighterId,
    required int categoryId,
    required int painLevel,
    String? note,
  }) async {
    if (actionFailure != null) throw actionFailure!;
    await holdSave?.future;
    reported.add((
      teamId: teamId,
      fighterId: fighterId,
      categoryId: categoryId,
      level: painLevel,
      note: note,
    ));
  }

  @override
  Future<void> markReviewed(String id) async {
    if (actionFailure != null) throw actionFailure!;
    reviewed.add(id);
    reports = [
      for (final r in reports)
        if (r.id == id)
          PainReport(
            id: r.id,
            fighterId: r.fighterId,
            categoryName: r.categoryName,
            painLevel: r.painLevel,
            note: r.note,
            isNew: false,
            createdAt: r.createdAt,
          )
        else
          r,
    ];
  }
}

class FakeReportRepository implements ReportRepository {
  /// Kamp kimliğine göre; yoksa boş özet.
  final training = <String, TrainingSummary>{};
  final sparring = <String, SparringSummary>{};
  AppFailure? trainingFailure;

  @override
  Future<TrainingSummary> fetchTraining(String teamId, String campId) async {
    if (trainingFailure != null) throw trainingFailure!;
    return training[campId] ?? const TrainingSummary([]);
  }

  @override
  Future<SparringSummary?> fetchSparring(String teamId, String campId) async =>
      sparring[campId];
}

class FakeNotificationRepository implements NotificationRepository {
  /// Yeniden eskiye sıralı bildirimler.
  List<AppNotification> items = [];
  AppFailure? fetchError;
  AppFailure? markError;
  final _counts = StreamController<int>.broadcast();

  int get _unread => items.where((n) => n.isUnread).length;

  /// Silinmiş veya görülemeyen kayıtların kimlikleri.
  final missing = <String>{};

  @override
  Future<String?> findTargetId(AppNotification n) async =>
      missing.contains(n.relatedId) ? null : n.relatedId;

  /// Sunucuda yeni bildirim oluşmuş gibi: listeye ekler, sayacı günceller.
  void push(AppNotification notification) {
    items = [notification, ...items];
    _counts.add(_unread);
  }

  @override
  Future<List<AppNotification>> fetchPage(int offset) async {
    if (fetchError != null) throw fetchError!;
    return items.skip(offset).take(notificationPageSize).toList();
  }

  @override
  Stream<int> watchUnreadCount(String userId) async* {
    yield _unread;
    yield* _counts.stream;
  }

  @override
  Future<void> markRead(String id) async => _mark((n) => n.id == id);

  @override
  Future<void> markAllRead() async => _mark((_) => true);

  void _mark(bool Function(AppNotification n) matches) {
    if (markError != null) throw markError!;
    items = [
      for (final n in items)
        n.isUnread && matches(n) ? n.markedRead(DateTime(2026, 12, 20)) : n,
    ];
  }
}

class FakeActiveTeamStore implements ActiveTeamStore {
  final saved = <String, String>{};

  @override
  Future<String?> read(String userId) async => saved[userId];

  @override
  Future<void> write(String userId, String teamId) async =>
      saved[userId] = teamId;
}

Membership membership(
  TeamRole role, {
  String team = 't1',
  String? name,
  String? discipline,
}) => Membership(
  id: 'm-$team',
  teamId: team,
  teamName: name ?? 'Takım $team',
  role: role,
  discipline: discipline,
);

/// Uygulamayı sahte servislerle açar. Dönen `container` ile provider'lara bakılabilir.
class TestApp {
  TestApp({String? userId, List<Membership> memberships = const []})
    : auth = FakeAuthRepository(userId: userId),
      profiles = FakeProfileRepository(),
      teams = FakeTeamRepository(memberships: memberships),
      store = FakeActiveTeamStore(),
      invites = FakeInviteRepository(),
      theme = FakeThemeStore(),
      opponents = FakeOpponentRepository(),
      fighters = FakeFighterRepository(),
      camps = FakeCampRepository(),
      weights = FakeWeightRepository(),
      checkins = FakeCheckinRepository(),
      trainings = FakeTrainingRepository(),
      sparrings = FakeSparringRepository(),
      health = FakeHealthRepository(),
      analyses = FakeAnalysisRepository(),
      notifications = FakeNotificationRepository(),
      reports = FakeReportRepository();

  final FakeAuthRepository auth;
  final FakeProfileRepository profiles;
  final FakeTeamRepository teams;
  final FakeActiveTeamStore store;
  final FakeInviteRepository invites;
  final FakeThemeStore theme;
  final FakeOpponentRepository opponents;
  final FakeFighterRepository fighters;
  final FakeReportRepository reports;
  final FakeCampRepository camps;
  final FakeWeightRepository weights;
  final FakeCheckinRepository checkins;
  final FakeTrainingRepository trainings;
  final FakeSparringRepository sparrings;
  final FakeHealthRepository health;
  final FakeAnalysisRepository analyses;
  final FakeNotificationRepository notifications;
  final shared = <String>[];

  /// İndirilen raporların içeriği ve dosya adları (PDF gerçekten çizilmez).
  final pdfReports = <CampReportData>[];
  final savedFiles = <String>[];

  /// Kayıt yeri seçmekten vazgeçildi.
  var cancelSave = false;

  late final ProviderContainer container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      profileRepositoryProvider.overrideWithValue(profiles),
      teamRepositoryProvider.overrideWithValue(teams),
      activeTeamStoreProvider.overrideWithValue(store),
      inviteRepositoryProvider.overrideWithValue(invites),
      themeStoreProvider.overrideWithValue(theme),
      opponentRepositoryProvider.overrideWithValue(opponents),
      fighterRepositoryProvider.overrideWithValue(fighters),
      campRepositoryProvider.overrideWithValue(camps),
      weightRepositoryProvider.overrideWithValue(weights),
      checkinRepositoryProvider.overrideWithValue(checkins),
      trainingRepositoryProvider.overrideWithValue(trainings),
      sparringRepositoryProvider.overrideWithValue(sparrings),
      healthRepositoryProvider.overrideWithValue(health),
      analysisRepositoryProvider.overrideWithValue(analyses),
      notificationRepositoryProvider.overrideWithValue(notifications),
      reportRepositoryProvider.overrideWithValue(reports),
      shareTextProvider.overrideWithValue((text) async => shared.add(text)),
      reportPdfProvider.overrideWithValue((data) async {
        pdfReports.add(data);
        return Uint8List(0);
      }),
      savePdfProvider.overrideWithValue((bytes, name) async {
        if (cancelSave) return false;
        savedFiles.add(name);
        return true;
      }),
    ],
  );

  Future<void> pump(WidgetTester tester) async {
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RoundZeroApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Uzun formların kaydırma gerektirmeden sığması için dik bir ekran.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
