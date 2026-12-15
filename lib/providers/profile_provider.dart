import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/profile.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// Bir kullanıcının profili. Her kullanıcı için ayrı örnektir ve oturum
/// kapanınca (kimse izlemeyince) silinir; bu yüzden önceki kullanıcının veya
/// önceki oturumun verisi yeni girişe taşınmaz (docs/03: "çıkışta önbellek temizlenir").
final profileByUserProvider = FutureProvider.autoDispose.family<Profile, String>(
  (ref, userId) => ref.watch(profileRepositoryProvider).fetch(userId),
);

/// Oturum açık kullanıcının profili. Oturum yoksa `AsyncData(null)`.
final currentProfileProvider = Provider.autoDispose<AsyncValue<Profile?>>((ref) {
  final userId = ref.watch(authUserIdProvider);
  if (userId == null) return const AsyncData(null);
  return ref.watch(profileByUserProvider(userId));
});
