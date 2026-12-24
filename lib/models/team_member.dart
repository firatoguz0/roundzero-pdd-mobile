import '../core/constants/team_role.dart';

/// Kondisyoner, bu branştaki Branş Antrenörüdür (karar 24.12.2026).
const conditioningDiscipline = 'conditioning';

/// Branş Antrenörünün branşı (`team_members.discipline`).
const disciplineLabels = {
  'striking': 'Striking',
  'wrestling': 'Güreş',
  'bjj': 'BJJ',
  conditioningDiscipline: 'Kondisyon',
};

/// Takımdaki bir aktif üye (`team_members` + `roles` + `profiles.full_name`).
class TeamMember {
  const TeamMember({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.role,
    this.discipline,
    this.phone,
  });

  final String id;
  final String userId;
  final String fullName;
  final TeamRole role;
  final String? discipline;

  /// Üye telefon yazmadıysa `null`.
  final String? phone;

  /// Rolü tanınmayan satır için `null` döner.
  static TeamMember? tryFromJson(Map<String, dynamic> json, {String? phone}) {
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
      phone: phone,
    );
  }
}
