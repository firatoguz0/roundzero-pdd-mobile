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
  if ((value ?? '').trim().isEmpty) return 'Kilo girmelisin.';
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
    this.cutStart,
    this.cutKg,
    this.weighInKg,
    this.teamId,
    this.teamName,
  });

  final String id;

  /// Kampın takımı. Ad yalnız dövüşçünün kendi kamp listesinde dolar
  /// (ayrıldığı takımlar da listelenir).
  final String? teamId;
  final String? teamName;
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

  /// Son kesme başlangıcı ve kesmeye başlama kilosu; kesme yoksa `null`.
  final DateTime? cutStart;
  final double? cutKg;

  /// Resmi tartı; girilmediyse (veya görme yetkisi yoksa) `null`.
  /// Yalnız detay sorgusunda dolar.
  final double? weighInKg;

  /// Resmi tartı hedefin kaç kg üstünde (BR-13: tolerans yok).
  double? get weighInOver =>
      weighInKg == null ? null : ((weighInKg! - targetKg) * 100).round() / 100;

  /// Sonuç girilebilir, düzenlenebilir veya iptal edilebilir mi?
  bool get isOpen => status == 'active' || status == 'planned';

  /// "Galibiyet · KO/TKO"; sonuç girilmediyse `null`.
  String? get resultText {
    final label = resultLabels[result];
    return label == null ? null : [label, ?methodLabels[method]].join(' · ');
  }

  /// `fight_camps.select('*, fights(*, opponents(full_name))')` satırı.
  factory FightCamp.fromJson(Map<String, dynamic> json) {
    final fight = json['fights'] as Map<String, dynamic>;
    final opponent = fight['opponents'] as Map<String, dynamic>?;
    final cutStart = json['cut_start_date'] as String?;
    // Bitiş tarihi sonradan değiştiyse birden çok kayıt olabilir: sonuncusu.
    final weighIns = [
      for (final row in (json['weight_logs'] as List<dynamic>? ?? []))
        if ((row as Map)['period'] == 'weigh_in') row,
    ]..sort((a, b) => '${a['log_date']}'.compareTo('${b['log_date']}'));
    return FightCamp(
      id: json['id'] as String,
      teamId: json['team_id'] as String?,
      teamName: (fight['teams'] as Map<String, dynamic>?)?['name'] as String?,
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
      cutStart: cutStart == null ? null : DateTime.parse(cutStart),
      cutKg: (json['cut_start_kg'] as num?)?.toDouble(),
      weighInKg: weighIns.isEmpty
          ? null
          : (weighIns.last['weight_kg'] as num).toDouble(),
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
    this.cutStart,
    this.cutKg,
  });

  final String campId;
  final int version;
  final DateTime startDate;
  final DateTime endDate;
  final double targetKg;
  final List<WeightTarget> targets;
  final String? notes;
  final DateTime? cutStart;
  final double? cutKg;

  Map<String, dynamic> toParams() => {
    'p_camp': campId,
    'p_version': version,
    'p_start': isoDate(startDate),
    'p_end': isoDate(endDate),
    'p_target_kg': targetKg,
    'p_notes': notes,
    'p_cut_start': cutStart == null ? null : isoDate(cutStart!),
    'p_cut_kg': cutKg,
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
    this.cutStart,
    this.cutKg,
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
  final DateTime? cutStart;
  final double? cutKg;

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
    'p_cut_start': cutStart == null ? null : isoDate(cutStart!),
    'p_cut_kg': cutKg,
    'p_targets': [
      for (final t in targets)
        {'target_date': isoDate(t.date), 'target_kg': t.kg},
    ],
  };
}

/// Haftalık hedef önerisi: başlangıçtan 7'şer gün sonrası ve bitiş (tartı)
/// günü. Kilo eşit adımlarla iner (bir ondalık); öneri yukarı doğru gitmez.
/// Kesme verilirse adımlar kesme kilosuna iner, kesme başlangıcından tartı
/// gününe kadar ara hedef konmaz.
List<WeightTarget> suggestTargets({
  required DateTime start,
  required DateTime end,
  required double startKg,
  required double targetKg,
  DateTime? cutStart,
  double? cutKg,
}) {
  // UTC: yaz saati geçişleri gün sayısını bozmasın.
  DateTime utc(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final first = utc(start);
  final last = utc(end);
  final total = last.difference(first).inDays;
  if (total < 0) return const [];
  final hasCut = cutStart != null && cutKg != null;
  // Kademeli kısmın bittiği gün ve o gün olunması gereken kilo.
  final until = hasCut ? utc(cutStart).difference(first).inDays : total;
  final goal = hasCut ? cutKg : targetKg;
  return [
    if (hasCut || startKg > targetKg)
      for (var day = 7; day < until; day += 7)
        WeightTarget(
          first.add(Duration(days: day)),
          ((startKg + (goal - startKg) * day / until) * 10).round() / 10,
        ),
    if (hasCut && until >= 0 && until < total)
      WeightTarget(first.add(Duration(days: until)), cutKg),
    WeightTarget(last, targetKg),
  ];
}

/// Elle düzenlenmiş listeyi kesme planına uydurur: kesme başlangıcında kesme
/// kilosu hedeftir, tartı gününe kadar başka ara hedef kalmaz.
List<WeightTarget> applyCut(
  List<WeightTarget> targets, {
  required DateTime end,
  DateTime? cutStart,
  double? cutKg,
}) {
  if (cutStart == null || cutKg == null) return targets;
  String day(DateTime d) => isoDate(d);
  return [
    for (final t in targets)
      if (day(t.date).compareTo(day(cutStart)) < 0 ||
          day(t.date).compareTo(day(end)) >= 0)
        t,
    WeightTarget(cutStart, cutKg),
  ]..sort((a, b) => day(a.date).compareTo(day(b.date)));
}

/// Varsayılan kesme başlangıcı: tartı gününden 3 gün önce.
DateTime defaultCutStart(DateTime end) =>
    DateTime(end.year, end.month, end.day - 3);

/// Kesme tarihi kampın içinde ve tartı gününden önce olmalı.
String? cutDateError(DateTime start, DateTime end, DateTime cutStart) =>
    cutStart.isBefore(DateTime(start.year, start.month, start.day)) ||
        !cutStart.isBefore(DateTime(end.year, end.month, end.day))
    ? 'Kesme başlangıcı kamp içinde ve tartı gününden önce olmalı.'
    : null;

/// Kesme kilosu hedef ile başlangıç kilosu arasında olmalı.
String? validateCutKg(String? value, double? startKg, double? targetKg) {
  final kg = parseKg(value);
  if (kg == null) return validateKg(value);
  if (startKg == null || targetKg == null) return validateKg(value);
  return kg < targetKg || kg > startKg
      ? 'Kesme kilosu hedef ile başlangıç kilosu arasında olmalı.'
      : null;
}
