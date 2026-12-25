import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/models/membership.dart';
import 'package:roundzero/models/permissions.dart';
import 'package:roundzero/models/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('Profile', () {
    test('JSON satırından okunur', () {
      final profile = Profile.fromJson({
        'id': 'u1',
        'full_name': 'Emre Kaya',
        'phone': null,
        'avatar_url': null,
        'health_consent_at': '2026-12-13T10:00:00+00:00',
        'created_at': '2026-12-13T09:00:00+00:00',
      });
      expect(profile.fullName, 'Emre Kaya');
      expect(profile.firstName, 'Emre');
      expect(profile.healthConsentAt, isNotNull);
    });

    test('rıza yoksa healthConsentAt boş kalır', () {
      final profile = Profile.fromJson({
        'id': 'u1',
        'full_name': 'Can',
        'health_consent_at': null,
        'created_at': '2026-12-13T09:00:00+00:00',
      });
      expect(profile.healthConsentAt, isNull);
      expect(profile.firstName, 'Can');
    });
  });

  group('Membership', () {
    test('etikette rol ve varsa branş yazar', () {
      Membership of(TeamRole role, [String? discipline]) => Membership(
        id: 'm',
        teamId: 't',
        teamName: 'T',
        role: role,
        discipline: discipline,
      );
      expect(
        of(TeamRole.assistantCoach, 'conditioning').roleLabel,
        'Branş Antrenörü · Kondisyon',
      );
      expect(of(TeamRole.assistantCoach).roleLabel, 'Branş Antrenörü');
      expect(of(TeamRole.fighter).roleLabel, 'Dövüşçü');
    });

    test('team_members satırından okunur', () {
      final membership = Membership.tryFromJson({
        'id': 'm1',
        'team_id': 't1',
        'discipline': 'bjj',
        'teams': {'name': 'Aslan Takımı'},
        'roles': {'code': 'assistant_coach'},
      });
      expect(membership, isNotNull);
      expect(membership!.teamName, 'Aslan Takımı');
      expect(membership.role, TeamRole.assistantCoach);
      expect(membership.discipline, 'bjj');
    });

    test('rolü tanınmayan veya takımı olmayan satır atlanır', () {
      expect(
        Membership.tryFromJson({
          'id': 'm1',
          'team_id': 't1',
          'teams': {'name': 'A'},
          'roles': {'code': 'admin'},
        }),
        isNull,
      );
      expect(
        Membership.tryFromJson({
          'id': 'm1',
          'team_id': 't1',
          'teams': null,
          'roles': {'code': 'fighter'},
        }),
        isNull,
      );
    });
  });

  test('Permissions satırlardan kurulur', () {
    final permissions = Permissions.fromRows([
      {
        'permissions': {'module': 'weight', 'action': 'read'},
      },
      {
        'permissions': {'module': 'weight', 'action': 'create'},
      },
      {'permissions': null},
    ]);
    expect(permissions.can('weight', 'read'), isTrue);
    expect(permissions.can('weight', 'create'), isTrue);
    expect(permissions.can('weight', 'delete'), isFalse);
    expect(permissions.can('camps', 'read'), isFalse);
    expect(const Permissions.none().can('weight', 'read'), isFalse);
  });

  test('TeamRole.fromCode veritabanı kodlarını tanır', () {
    for (final role in TeamRole.values) {
      expect(TeamRole.fromCode(role.code), role);
    }
    expect(TeamRole.fromCode('admin'), isNull);
    expect(TeamRole.fromCode(null), isNull);
  });

  group('AppFailure — kimlik doğrulama hataları', () {
    test('yanlış giriş hesabın varlığını belli etmez', () {
      expect(
        AppFailure.from(
          const AuthApiException('x', code: 'invalid_credentials'),
        ).message,
        'E-posta veya şifre hatalı.',
      );
      // Eski sunucular kod yerine yalnız mesaj döner.
      expect(
        AppFailure.from(const AuthApiException('Invalid login credentials'))
            .message,
        'E-posta veya şifre hatalı.',
      );
    });

    test('bağlantı hatası "Bağlantı yok" olur', () {
      expect(
        AppFailure.from(AuthRetryableFetchException(message: 'x')).message,
        contains('Bağlantı yok'),
      );
    });

    test('bilinen kodlar Türkçe karşılığına çevrilir', () {
      String msg(String code) =>
          AppFailure.from(AuthApiException('x', code: code)).message;
      expect(msg('user_already_exists'), contains('zaten bir hesap'));
      expect(msg('email_not_confirmed'), contains('doğrulamadın'));
      expect(msg('over_request_rate_limit'), contains('Çok fazla'));
      expect(msg('weak_password'), contains('zayıf'));
      expect(msg('bilinmeyen_kod'), contains('tamamlanamadı'));
    });
  });
}
