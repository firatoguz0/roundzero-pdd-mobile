import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fighter_profile.dart';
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

typedef ProfileFormKey = ({String userId, bool isFighter});

/// S07 formunun ihtiyaç duyduğu her şey.
class ProfileFormData {
  const ProfileFormData(
    this.profile, {
    this.fighter,
    this.weightClasses = const [],
  });

  final Profile profile;
  final FighterProfile? fighter;
  final List<WeightClass> weightClasses;
}

final profileFormProvider = FutureProvider.autoDispose
    .family<ProfileFormData, ProfileFormKey>((ref, key) async {
      final repository = ref.watch(profileRepositoryProvider);
      final profile = await repository.fetch(key.userId);
      if (!key.isFighter) return ProfileFormData(profile);
      return ProfileFormData(
        profile,
        fighter: await repository.fetchFighter(key.userId),
        weightClasses: await repository.fetchWeightClasses(),
      );
    });

class ProfileActions {
  ProfileActions(this._ref);

  final Ref _ref;

  /// Hesabı siler, ardından cihazdaki oturumu kapatır (router `/login` açar).
  Future<void> deleteAccount() async {
    await _ref.read(profileRepositoryProvider).deleteAccount();
    await _ref.read(authRepositoryProvider).signOut();
  }

  Future<void> save({
    required String fullName,
    String? phone,
    FighterProfile? fighter,
    FighterProfile? fighterBefore,
  }) async {
    final userId = _ref.read(authUserIdProvider);
    if (userId == null) return;
    final repository = _ref.read(profileRepositoryProvider);
    await repository.update(userId, fullName: fullName, phone: phone);
    if (fighter != null) {
      await repository.updateFighter(fighter, before: fighterBefore);
    }
    _ref.invalidate(profileByUserProvider(userId));
    _ref.invalidate(profileFormProvider);
  }
}

final profileActionsProvider = Provider<ProfileActions>(ProfileActions.new);
