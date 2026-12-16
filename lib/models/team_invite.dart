import '../core/constants/team_role.dart';

/// Bir davet kodu (`team_invites`).
class TeamInvite {
  const TeamInvite({
    required this.id,
    required this.code,
    required this.role,
    required this.expiresAt,
    required this.maxUses,
    required this.usedCount,
    this.revokedAt,
  });

  final String id;
  final String code;
  final TeamRole role;
  final DateTime expiresAt;
  final int maxUses;
  final int usedCount;
  final DateTime? revokedAt;

  /// İptal edilmemiş, süresi dolmamış ve kullanım hakkı kalmış.
  bool isActive(DateTime now) =>
      revokedAt == null && expiresAt.isAfter(now) && usedCount < maxUses;

  /// gg.aa.yyyy (cihazın saat diliminde).
  String get expiryLabel {
    final d = expiresAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year}';
  }

  /// "Paylaş" metni (docs/modules/role-management.md, bölüm 4).
  String shareText(String teamName) =>
      "RoundZero'da $teamName takımına ${role.label} olarak davetlisin. "
      'Davet kodun: $code (son kullanma: $expiryLabel).';

  static TeamInvite? tryFromJson(Map<String, dynamic> json) {
    final roleRow = json['roles'] as Map<String, dynamic>?;
    final role = TeamRole.fromCode(roleRow?['code'] as String?);
    if (role == null) return null;
    final revoked = json['revoked_at'] as String?;
    return TeamInvite(
      id: json['id'] as String,
      code: json['code'] as String,
      role: role,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      maxUses: json['max_uses'] as int,
      usedCount: json['used_count'] as int,
      revokedAt: revoked == null ? null : DateTime.parse(revoked),
    );
  }
}
