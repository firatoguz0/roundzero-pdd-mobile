import 'fighter_profile.dart';

/// Takımın aktif dövüşçüsü: üyelik, ad ve sportif bilgiler (S14, S15).
class Fighter {
  const Fighter({required this.fullName, required this.profile});

  final String fullName;
  final FighterProfile profile;

  String get userId => profile.userId;

  /// `team_members` + `profiles(full_name, fighter_profiles(*))` satırı.
  factory Fighter.fromJson(Map<String, dynamic> json) {
    final userId = json['user_id'] as String;
    final person = json['profiles'] as Map<String, dynamic>?;
    // Bire bir ilişki nesne olarak gelir; liste gelirse ilk satır alınır.
    final raw = person?['fighter_profiles'];
    final sport = raw is List ? raw.firstOrNull : raw;
    return Fighter(
      fullName: person?['full_name'] as String? ?? 'İsimsiz üye',
      profile: sport == null
          ? FighterProfile(userId: userId)
          : FighterProfile.fromJson(sport as Map<String, dynamic>),
    );
  }
}
