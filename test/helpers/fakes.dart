import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/main.dart';
import 'package:roundzero/models/membership.dart';
import 'package:roundzero/models/permissions.dart';
import 'package:roundzero/models/profile.dart';
import 'package:roundzero/providers/repository_providers.dart';
import 'package:roundzero/repositories/auth_repository.dart';
import 'package:roundzero/repositories/profile_repository.dart';
import 'package:roundzero/repositories/team_repository.dart';
import 'package:roundzero/services/active_team_store.dart';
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
    return Profile(id: userId, fullName: name, createdAt: DateTime(2026, 12, 13));
  }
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
    memberships = [...memberships, membership(TeamRole.headCoach, team: id, name: name.trim())];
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
  Future<Permissions> fetchPermissions(TeamRole role) async =>
      const Permissions({'weight:read'});
}

class FakeActiveTeamStore implements ActiveTeamStore {
  final saved = <String, String>{};

  @override
  Future<String?> read(String userId) async => saved[userId];

  @override
  Future<void> write(String userId, String teamId) async =>
      saved[userId] = teamId;
}

Membership membership(TeamRole role, {String team = 't1', String? name}) =>
    Membership(id: 'm-$team', teamId: team, teamName: name ?? 'Takım $team', role: role);

/// Uygulamayı sahte servislerle açar. Dönen `container` ile provider'lara bakılabilir.
class TestApp {
  TestApp({
    String? userId,
    List<Membership> memberships = const [],
  }) : auth = FakeAuthRepository(userId: userId),
       profiles = FakeProfileRepository(),
       teams = FakeTeamRepository(memberships: memberships),
       store = FakeActiveTeamStore();

  final FakeAuthRepository auth;
  final FakeProfileRepository profiles;
  final FakeTeamRepository teams;
  final FakeActiveTeamStore store;

  late final ProviderContainer container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      profileRepositoryProvider.overrideWithValue(profiles),
      teamRepositoryProvider.overrideWithValue(teams),
      activeTeamStoreProvider.overrideWithValue(store),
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
