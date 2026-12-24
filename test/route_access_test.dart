import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/constants/team_role.dart';
import 'package:roundzero/core/router/route_access.dart';
import 'package:roundzero/core/router/screens.dart';

/// docs/05 ekran tablosundaki "–" (erişemez) hücreleri. Bu liste tablodan elle
/// çıkarıldı; `screens.dart` ile çelişirse test kırılır.
const _forbidden = <TeamRole, Set<String>>{
  TeamRole.headCoach: {'/pain/new', '/health/injuries/new'},
  TeamRole.assistantCoach: {
    '/health/restrictions/new',
    '/team/members/ornek',
    '/team/invites',
    '/camps/edit',
    '/camps/ornek/weight',
    '/weight',
    '/daily',
    '/pain/new',
    '/health',
    '/health/injuries/ornek',
    '/health/injuries/new',
  },
  TeamRole.physio: {
    '/team/members/ornek',
    '/team/invites',
    '/camps/edit',
    '/daily',
    '/pain/new',
    '/training/new',
    '/sparring',
    '/sparring/new',
    '/sparring/ornek',
    '/opponents',
    '/opponents/new',
    '/opponents/ornek',
    '/fights/ornek/analysis',
  },
  TeamRole.fighter: {
    '/health/restrictions/new',
    '/team/members/ornek',
    '/team/invites',
    '/fighters',
    '/fighters/ornek',
    '/camps/edit',
    '/opponents',
    '/opponents/new',
    '/training/new',
    '/sparring/new',
    '/health/injuries/new',
  },
};

void main() {
  for (final role in TeamRole.values) {
    test('${role.label}: erişim tablosu docs/05 ile aynı', () {
      for (final screen in screens) {
        final expected = !_forbidden[role]!.contains(screen.example);
        expect(
          canAccess(role, screen.example),
          expected,
          reason: '${screen.id} ${screen.example}',
        );
      }
    });
  }

  test('/camps/edit, /camps/:id kalıbına takılmaz', () {
    // Dövüşçü kamp detayını görür ama kamp formunu göremez.
    expect(canAccess(TeamRole.fighter, '/camps/ornek'), isTrue);
    expect(canAccess(TeamRole.fighter, '/camps/edit'), isFalse);
  });

  test('tabloda olmayan adres engellenmez (sayfa bulunamadı gösterilir)', () {
    expect(canAccess(TeamRole.fighter, '/olmayan/sayfa'), isTrue);
  });

  test('alt menüdeki her sekme rolün kendi erişimindedir', () {
    for (final role in TeamRole.values) {
      for (final tab in role.tabs) {
        expect(canAccess(role, tab.path), isTrue, reason: '${role.label} ${tab.path}');
      }
    }
  });
}
