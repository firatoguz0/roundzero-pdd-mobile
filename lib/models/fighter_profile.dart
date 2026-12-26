/// Duruş (`fighter_profiles.stance`).
const stanceLabels = {
  'orthodox': 'Ortodoks',
  'southpaw': 'Solak (Southpaw)',
  'switch': 'Değişken (Switch)',
};

/// `weight_classes` satırı.
class WeightClass {
  const WeightClass({required this.id, required this.name, required this.limitKg});

  final int id;
  final String name;
  final double limitKg;

  factory WeightClass.fromJson(Map<String, dynamic> json) => WeightClass(
    id: json['id'] as int,
    name: json['name'] as String,
    limitKg: (json['limit_kg'] as num).toDouble(),
  );
}

/// `fighter_profiles` satırı: dövüşçünün sportif bilgileri.
class FighterProfile {
  const FighterProfile({
    required this.userId,
    this.nickname,
    this.weightClassId,
    this.heightCm,
    this.reachCm,
    this.stance,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  final String userId;
  final String? nickname;
  final int? weightClassId;
  final int? heightCm;
  final int? reachCm;
  final String? stance;
  final int wins;
  final int losses;
  final int draws;

  factory FighterProfile.fromJson(Map<String, dynamic> json) => FighterProfile(
    userId: json['user_id'] as String,
    nickname: json['nickname'] as String?,
    weightClassId: json['weight_class_id'] as int?,
    heightCm: json['height_cm'] as int?,
    reachCm: json['reach_cm'] as int?,
    stance: json['stance'] as String?,
    wins: json['wins'] as int,
    losses: json['losses'] as int,
    draws: json['draws'] as int,
  );

  /// Güncellenebilen sütunlar (`user_id` değiştirilemez). Rekor, [before]
  /// kaydına göre değişmediyse gönderilmez: form açıkken işlenen maç sonucu
  /// eski değerle ezilmesin.
  Map<String, dynamic> toUpdate([FighterProfile? before]) => {
    'nickname': nickname,
    'weight_class_id': weightClassId,
    'height_cm': heightCm,
    'reach_cm': reachCm,
    'stance': stance,
    if (wins != before?.wins) 'wins': wins,
    if (losses != before?.losses) 'losses': losses,
    if (draws != before?.draws) 'draws': draws,
  };
}
