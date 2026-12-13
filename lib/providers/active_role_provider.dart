import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/team_role.dart';

/// Aktif takımdaki rol.
///
/// GEÇİCİ: Giriş henüz olmadığı için rol, geliştirici menüsünden seçilir.
/// Adım 3-4'te üyelik bilgisinden okunacak.
class ActiveRole extends Notifier<TeamRole> {
  @override
  TeamRole build() => TeamRole.fighter;

  void preview(TeamRole role) => state = role;
}

final activeRoleProvider = NotifierProvider<ActiveRole, TeamRole>(
  ActiveRole.new,
);
