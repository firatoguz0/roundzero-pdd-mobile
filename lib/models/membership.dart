import '../core/constants/team_role.dart';
import 'team_member.dart' show disciplineLabels;

/// Kullanıcının bir takımdaki aktif üyeliği (`team_members` + `teams` + `roles`).
class Membership {
  const Membership({
    required this.id,
    required this.teamId,
    required this.teamName,
    required this.role,
    this.discipline,
  });

  final String id;
  final String teamId;
  final String teamName;
  final TeamRole role;

  /// Yalnız Branş Antrenörü için; anahtarlar [disciplineLabels] içindedir.
  final String? discipline;

  /// Rol ve varsa branş: "Branş Antrenörü · Kondisyon".
  String get roleLabel =>
      [role.label, ?disciplineLabels[discipline]].join(' · ');

  /// `from('team_members').select('id, team_id, discipline, teams(name), roles(code)')`
  /// sorgusunun bir satırından üretir. Rolü tanınmayan satır için `null` döner.
  static Membership? tryFromJson(Map<String, dynamic> json) {
    final team = json['teams'] as Map<String, dynamic>?;
    final roleRow = json['roles'] as Map<String, dynamic>?;
    final role = TeamRole.fromCode(roleRow?['code'] as String?);
    if (team == null || role == null) return null;
    return Membership(
      id: json['id'] as String,
      teamId: json['team_id'] as String,
      teamName: team['name'] as String,
      role: role,
      discipline: json['discipline'] as String?,
    );
  }
}
