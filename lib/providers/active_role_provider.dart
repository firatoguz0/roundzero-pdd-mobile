import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/team_role.dart';
import 'team_provider.dart';

/// Aktif takımdaki rol. Alt menü bundan kurulur. Takım yoksa `null`.
final activeRoleProvider = Provider.autoDispose<TeamRole?>(
  (ref) => ref.watch(activeTeamProvider).value?.role,
);
