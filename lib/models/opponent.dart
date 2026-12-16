/// `opponents` satırı: takımın rakip kaydı.
class Opponent {
  const Opponent({
    required this.id,
    required this.version,
    required this.teamId,
    required this.fullName,
    this.weightClassId,
    this.stance,
    this.reachCm,
    this.record,
    this.notes,
  });

  /// Henüz kaydedilmemiş rakip için boş metin.
  final String id;

  /// Okunan sürüm. Güncellerken geri gönderilir; arada başkası kaydettiyse
  /// veritabanı reddeder (PT409).
  final int version;
  final String teamId;
  final String fullName;
  final int? weightClassId;
  final String? stance;
  final int? reachCm;
  final String? record;
  final String? notes;

  factory Opponent.fromJson(Map<String, dynamic> json) => Opponent(
    id: json['id'] as String,
    version: json['version'] as int,
    teamId: json['team_id'] as String,
    fullName: json['full_name'] as String,
    weightClassId: json['weight_class_id'] as int?,
    stance: json['stance'] as String?,
    reachCm: json['reach_cm'] as int?,
    record: json['record'] as String?,
    notes: json['notes'] as String?,
  );

  /// Kullanıcının doldurduğu sütunlar.
  Map<String, dynamic> toFields() => {
    'full_name': fullName,
    'weight_class_id': weightClassId,
    'stance': stance,
    'reach_cm': reachCm,
    'record': record,
    'notes': notes,
  };
}
