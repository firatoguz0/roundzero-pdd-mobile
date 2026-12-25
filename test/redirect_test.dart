import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/redirect.dart';
import 'package:roundzero/providers/session_provider.dart';

void main() {
  const loading = SessionState(SessionPhase.loading);
  const failed = SessionState(SessionPhase.error);
  const signedOut = SessionState(SessionPhase.signedOut);
  const recovery = SessionState(SessionPhase.recovery);
  const noTeam = SessionState(SessionPhase.needsTeam);
  const fighter = SessionState(SessionPhase.ready, TeamRole.fighter);
  const head = SessionState(SessionPhase.ready, TeamRole.headCoach);

  group('oturum yok', () {
    test('giriş, kayıt, şifre sıfırlama açık', () {
      for (final path in ['/login', '/register', '/forgot']) {
        expect(computeRedirect(signedOut, path), isNull, reason: path);
      }
    });

    test('diğer her adres /login\'e döner', () {
      for (final path in ['/', '/home', '/camps/edit', '/onboarding', '/team']) {
        expect(computeRedirect(signedOut, path), '/login', reason: path);
      }
    });
  });

  group('yükleniyor veya hata', () {
    test('yalnız S01 görünür', () {
      for (final state in [loading, failed]) {
        expect(computeRedirect(state, '/'), isNull);
        expect(computeRedirect(state, '/login'), '/');
        expect(computeRedirect(state, '/home'), '/');
      }
    });
  });

  test('şifre sıfırlanırken yalnız /forgot açık', () {
    expect(computeRedirect(recovery, '/forgot'), isNull);
    expect(computeRedirect(recovery, '/home'), '/forgot');
    expect(computeRedirect(recovery, '/login'), '/forgot');
  });

  test('takımsız kullanıcı yalnız S05, geçmiş kayıtları ve Ayarlar\'ı açar', () {
    for (final path in [
      '/onboarding',
      '/reports',
      '/settings',
      '/settings/password',
    ]) {
      expect(computeRedirect(noTeam, path), isNull, reason: path);
    }
    for (final path in ['/notifications', '/health/restrictions', '/daily']) {
      expect(computeRedirect(noTeam, path), '/onboarding', reason: path);
    }
    expect(computeRedirect(noTeam, '/home'), '/onboarding');
    expect(computeRedirect(noTeam, '/login'), '/onboarding');
    expect(computeRedirect(noTeam, '/'), '/onboarding');
  });

  group('hazır kullanıcı', () {
    test('giriş ekranları ve açılış ana sayfaya yönlenir', () {
      for (final path in ['/', '/login', '/register', '/forgot']) {
        expect(computeRedirect(fighter, path), '/home', reason: path);
      }
    });

    test('"Takım ekle" için /onboarding açık kalır', () {
      expect(computeRedirect(fighter, '/onboarding'), isNull);
    });

    test('rolün erişemediği rota /home\'a döner', () {
      expect(computeRedirect(fighter, '/fighters'), '/home');
      expect(computeRedirect(fighter, '/team/invites'), '/home');
      expect(computeRedirect(fighter, '/camps/edit'), '/home');
      expect(computeRedirect(head, '/pain/new'), '/home');
    });

    test('rolün erişebildiği rota olduğu gibi kalır', () {
      expect(computeRedirect(fighter, '/weight'), isNull);
      expect(computeRedirect(fighter, '/camps/abc'), isNull);
      expect(computeRedirect(head, '/camps/edit'), isNull);
      expect(computeRedirect(head, '/team/invites'), isNull);
    });
  });
}
