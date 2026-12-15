import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/auth_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/team_repository.dart';
import '../services/active_team_store.dart';
import '../services/supabase_service.dart';

// Testlerde bu provider'lar sahte (fake) sınıflarla değiştirilir.

final supabaseServiceProvider = Provider<SupabaseService>(
  (ref) => const SupabaseService(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseServiceProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseServiceProvider)),
);

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(ref.watch(supabaseServiceProvider)),
);

final activeTeamStoreProvider = Provider<ActiveTeamStore>(
  (ref) => const ActiveTeamStore(),
);
