import '../core/constants/team_role.dart';

/// Branş Antrenörünün branşı (`team_members.discipline`).
const disciplineLabels = {
  'striking': 'Striking',
  'wrestling': 'Güreş',
  'bjj': 'BJJ',
};

/// Takımdaki bir aktif üye (`team_members` + `roles` + `profiles.full_name`).
class TeamMember {
  const TeamMember({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.role,
    this.discipline,
  });

  final String id;
  final String userId;
  final String fullName;
  final TeamRole role;
  final String? discipline;

  /// Rolü tanınmayan satır için `null` döner.
  static TeamMember? tryFromJson(Map<String, dynamic> json) {
    final roleRow = json['roles'] as Map<String, dynamic>?;
    final role = TeamRole.fromCode(roleRow?['code'] as String?);
    if (role == null) return null;
    final profile = json['profiles'] as Map<String, dynamic>?;
    return TeamMember(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      fullName: profile?['full_name'] as String? ?? 'İsimsiz üye',
      role: role,
      discipline: json['discipline'] as String?,
    );
  }
}
