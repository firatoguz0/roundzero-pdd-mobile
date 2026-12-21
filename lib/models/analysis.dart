/// `round_analyses` satırı: tek rauntun analizi.
class RoundAnalysis {
  const RoundAnalysis({
    required this.roundNo,
    this.id = '',
    this.version = 1,
    this.tendencies,
    this.strengths,
    this.weaknesses,
    this.plan,
  });

  /// Henüz kaydedilmemiş raunt için boş metin.
  final String id;

  /// Okunan sürüm; güncellerken geri gönderilir (PT409).
  final int version;
  final int roundNo;
  final String? tendencies;
  final String? strengths;
  final String? weaknesses;
  final String? plan;

  bool get isEmpty =>
      tendencies == null &&
      strengths == null &&
      weaknesses == null &&
      plan == null;

  bool sameText(RoundAnalysis other) =>
      tendencies == other.tendencies &&
      strengths == other.strengths &&
      weaknesses == other.weaknesses &&
      plan == other.plan;

  /// Aynı metinler, [saved] kaydının kimliği ve sürümüyle.
  RoundAnalysis on(RoundAnalysis saved) => RoundAnalysis(
    id: saved.id,
    version: saved.version,
    roundNo: roundNo,
    tendencies: tendencies,
    strengths: strengths,
    weaknesses: weaknesses,
    plan: plan,
  );

  factory RoundAnalysis.fromJson(Map<String, dynamic> json) => RoundAnalysis(
    id: json['id'] as String,
    version: json['version'] as int,
    roundNo: json['round_no'] as int,
    tendencies: json['tendencies'] as String?,
    strengths: json['strengths'] as String?,
    weaknesses: json['weaknesses'] as String?,
    plan: json['plan'] as String?,
  );

  /// Kullanıcının doldurduğu sütunlar.
  Map<String, dynamic> toFields() => {
    'tendencies': tendencies,
    'strengths': strengths,
    'weaknesses': weaknesses,
    'plan': plan,
  };
}

/// `opponent_analyses` satırı ve rauntları: bir maçın planı (BR-11).
class OpponentAnalysis {
  const OpponentAnalysis({
    required this.fightId,
    this.id = '',
    this.version = 1,
    this.summary = '',
    this.gamePlan,
    this.isPublished = false,
    this.rounds = const {},
  });

  /// Henüz kaydedilmemiş analiz için boş metin.
  final String id;
  final int version;
  final String fightId;
  final String summary;
  final String? gamePlan;
  final bool isPublished;

  /// Raunt numarası → kayıt. Yazılmamış raunt burada yoktur.
  final Map<int, RoundAnalysis> rounds;

  RoundAnalysis round(int no) => rounds[no] ?? RoundAnalysis(roundNo: no);

  OpponentAnalysis copyWith({
    String? id,
    int? version,
    String? summary,
    String? Function()? gamePlan,
    bool? isPublished,
    Map<int, RoundAnalysis>? rounds,
  }) => OpponentAnalysis(
    fightId: fightId,
    id: id ?? this.id,
    version: version ?? this.version,
    summary: summary ?? this.summary,
    gamePlan: gamePlan == null ? this.gamePlan : gamePlan(),
    isPublished: isPublished ?? this.isPublished,
    rounds: rounds ?? this.rounds,
  );

  OpponentAnalysis withRound(RoundAnalysis round) =>
      copyWith(rounds: {...rounds, round.roundNo: round});

  /// `opponent_analyses.select('*, round_analyses(*)')` satırı.
  factory OpponentAnalysis.fromJson(Map<String, dynamic> json) {
    final rows = json['round_analyses'] as List<dynamic>? ?? const [];
    final rounds = [
      for (final row in rows)
        RoundAnalysis.fromJson(row as Map<String, dynamic>),
    ];
    return OpponentAnalysis(
      id: json['id'] as String,
      version: json['version'] as int,
      fightId: json['fight_id'] as String,
      summary: json['summary'] as String,
      gamePlan: json['game_plan'] as String?,
      isPublished: json['is_published'] as bool,
      rounds: {for (final r in rounds) r.roundNo: r},
    );
  }
}

/// Yayınlanmamış (taslak) analizin ana sayfadaki özeti.
class DraftAnalysis {
  const DraftAnalysis({
    required this.fightId,
    required this.fighterId,
    required this.eventName,
    required this.fightDate,
    this.opponentName,
    this.scheduledRounds = 3,
    this.writtenRounds = 0,
  });

  final String fightId;
  final String fighterId;
  final String eventName;
  final DateTime fightDate;
  final String? opponentName;

  /// Maçın planlanan raunt sayısı (3 veya 5).
  final int scheduledRounds;

  /// Analizde yazılmış raunt sayısı.
  final int writtenRounds;

  /// `opponent_analyses` + `round_analyses(count)` + `fights(...)` satırı.
  factory DraftAnalysis.fromJson(Map<String, dynamic> json) {
    final fight = json['fights'] as Map<String, dynamic>;
    final opponent = fight['opponents'] as Map<String, dynamic>?;
    final rounds = json['round_analyses'] as List<dynamic>? ?? const [];
    return DraftAnalysis(
      fightId: json['fight_id'] as String,
      fighterId: fight['fighter_id'] as String,
      eventName: fight['event_name'] as String,
      fightDate: DateTime.parse(fight['fight_date'] as String),
      opponentName: opponent?['full_name'] as String?,
      scheduledRounds: fight['scheduled_rounds'] as int? ?? 3,
      writtenRounds: rounds.isEmpty
          ? 0
          : (rounds.first as Map<String, dynamic>)['count'] as int? ?? 0,
    );
  }
}
