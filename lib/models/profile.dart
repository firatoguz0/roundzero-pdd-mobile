/// `profiles` tablosunun bir satırı.
class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    this.phone,
    this.avatarUrl,
    this.healthConsentAt,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? avatarUrl;
  final DateTime? healthConsentAt;
  final DateTime createdAt;

  /// "Emre Kaya" → "Emre"
  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  factory Profile.fromJson(Map<String, dynamic> json) {
    final consent = json['health_consent_at'] as String?;
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      healthConsentAt: consent == null ? null : DateTime.parse(consent),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
