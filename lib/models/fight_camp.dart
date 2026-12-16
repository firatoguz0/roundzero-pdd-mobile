import 'package:intl/intl.dart';

/// Kamp durumları (`fight_camps.status`).
const campStatusLabels = {
  'planned': 'Planlı',
  'active': 'Aktif',
  'completed': 'Bitti',
  'cancelled': 'İptal',
};

/// Maç sonucu ve yöntemi (`fights.result`, `fights.method`).
const resultLabels = {
  'win': 'Galibiyet',
  'loss': 'Mağlubiyet',
  'draw': 'Beraberlik',
  'no_contest': 'Sayılmadı (no contest)',
};
const methodLabels = {
  'ko_tko': 'KO/TKO',
  'submission': 'Pes ettirme',
  'decision': 'Hakem kararı',
  'other': 'Diğer',
};

/// Kilo yazımı: 70 → "70", 70.3 → "70.3".
String formatKg(double kg) =>
    kg == kg.roundToDouble() ? '${kg.round()}' : '$kg';

/// Virgül ve nokta kabul edilir.
double? parseKg(String? text) =>
    double.tryParse((text ?? '').trim().replaceAll(',', '.'));

String? validateKg(String? value) {
  final kg = parseKg(value);
  return kg == null || kg < 30 || kg > 200
      ? 'Kilo 30–200 arasında olmalı.'
      : null;
}

/// Ekranda gösterilen tarih.
String formatDate(DateTime date) => DateFormat('dd.MM.yyyy').format(date);

/// Veritabanının `date` sütunu için.
String isoDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// Listede ve dövüşçü detayında gösterilen kamp: kamp, maçı ve rakibin adı.
class FightCamp {
  const FightCamp({
    required this.id,
    required this.fighterId,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.eventName,
    required this.fightDate,
    this.opponentName,
    this.fightId = '',
    this.version = 1,
    this.opponentId,
    this.weightClassId,
    this.rounds = 3,
    this.result,
    this.method,
    this.startKg = 0,
    this.targetKg = 0,
    this.notes,
    this.targets = const [],
  });

  final String id;
  final String fighterId;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final String eventName;
  final DateTime fightDate;
  final String? opponentName;
  final String fightId;

  /// Okunan sürüm; güncellerken geri gönderilir.
  final int version;
  final String? opponentId;
  final int? weightClassId;
  final int rounds;
  final String? result;
  final String? method;
  final double startKg;
  final double targetKg;
  final String? notes;

  /// Tarihe göre sıralı. Yalnız detay sorgusunda dolar.
  final List<WeightTarget> targets;

  /// Sonuç girilebilir, düzenlenebilir veya iptal edilebilir mi?
  bool get isOpen => status == 'active' || status == 'planned';

  /// `fight_camps.select('*, fights(*, opponents(full_name))')` satırı.
  factory FightCamp.fromJson(Map<String, dynamic> json) {
    final fight = json['fights'] as Map<String, dynamic>;
    final opponent = fight['opponents'] as Map<String, dynamic>?;
    return FightCamp(
      id: json['id'] as String,
      fighterId: json['fighter_id'] as String,
      status: json['status'] as String,
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      eventName: fight['event_name'] as String,
      fightDate: DateTime.parse(fight['fight_date'] as String),
      opponentName: opponent?['full_name'] as String?,
      fightId: json['fight_id'] as String,
      version: json['version'] as int,
      opponentId: fight['opponent_id'] as String?,
      weightClassId: fight['weight_class_id'] as int?,
      rounds: fight['scheduled_rounds'] as int,
      result: fight['result'] as String?,
      method: fight['method'] as String?,
      startKg: (json['start_weight_kg'] as num).toDouble(),
      targetKg: (json['target_weight_kg'] as num).toDouble(),
      notes: json['notes'] as String?,
      targets: [
        for (final row in (json['weight_targets'] as List<dynamic>? ?? []))
          WeightTarget(
            DateTime.parse((row as Map)['target_date'] as String),
            (row['target_kg'] as num).toDouble(),
          ),
      ]..sort((a, b) => a.date.compareTo(b.date)),
    );
  }
}

/// Tarihli kilo hedefi (`weight_targets`).
class WeightTarget {
  const WeightTarget(this.date, this.kg);

  final DateTime date;
  final double kg;
}

/// Düzenleme formunun gönderdikleri (`update_camp`).
class CampChanges {
  const CampChanges({
    required this.campId,
    required this.version,
    required this.startDate,
    required this.endDate,
    required this.targetKg,
    required this.targets,
    this.notes,
  });

  final String campId;
  final int version;
  final DateTime startDate;
  final DateTime endDate;
  final double targetKg;
  final List<WeightTarget> targets;
  final String? notes;

  Map<String, dynamic> toParams() => {
    'p_camp': campId,
    'p_version': version,
    'p_start': isoDate(startDate),
    'p_end': isoDate(endDate),
    'p_target_kg': targetKg,
    'p_notes': notes,
    'p_targets': [
      for (final t in targets)
        {'target_date': isoDate(t.date), 'target_kg': t.kg},
    ],
  };
}

/// S18'de doldurulan her şey; `create_camp` hepsini tek işlemde kaydeder.
class NewCamp {
  const NewCamp({
    required this.teamId,
    required this.fighterId,
    required this.opponentId,
    required this.weightClassId,
    required this.eventName,
    required this.fightDate,
    required this.rounds,
    required this.startDate,
    required this.endDate,
    required this.startKg,
    required this.targetKg,
    required this.targets,
  });

  final String teamId;
  final String fighterId;
  final String opponentId;
  final int weightClassId;
  final String eventName;
  final DateTime fightDate;
  final int rounds;
  final DateTime startDate;
  final DateTime endDate;
  final double startKg;
  final double targetKg;
  final List<WeightTarget> targets;

  /// `create_camp` parametreleri.
  Map<String, dynamic> toParams() => {
    'p_team': teamId,
    'p_fighter': fighterId,
    'p_opponent': opponentId,
    'p_weight_class': weightClassId,
    'p_event': eventName,
    'p_fight_date': isoDate(fightDate),
    'p_rounds': rounds,
    'p_start': isoDate(startDate),
    'p_end': isoDate(endDate),
    'p_start_kg': startKg,
    'p_target_kg': targetKg,
    'p_targets': [
      for (final t in targets)
        {'target_date': isoDate(t.date), 'target_kg': t.kg},
    ],
  };
}

/// Haftalık hedef önerisi: başlangıçtan 7'şer gün sonrası ve bitiş günü.
/// Kilo, başlangıçtan hedefe eşit adımlarla iner (bir ondalık).
List<WeightTarget> suggestTargets({
  required DateTime start,
  required DateTime end,
  required double startKg,
  required double targetKg,
}) {
  // UTC: yaz saati geçişleri gün sayısını bozmasın.
  final first = DateTime.utc(start.year, start.month, start.day);
  final last = DateTime.utc(end.year, end.month, end.day);
  final total = last.difference(first).inDays;
  if (total < 0) return const [];
  return [
    for (var day = 7; day < total; day += 7)
      WeightTarget(
        first.add(Duration(days: day)),
        ((startKg + (targetKg - startKg) * day / total) * 10).round() / 10,
      ),
    WeightTarget(last, targetKg),
  ];
}
