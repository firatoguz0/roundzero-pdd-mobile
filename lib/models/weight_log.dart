import 'fight_camp.dart';

/// Tartı listesindeki bir kayıt (`weight_logs`).
class WeightLog {
  const WeightLog({
    required this.id,
    required this.date,
    required this.period,
    required this.kg,
  });

  final String id;
  final DateTime date;

  /// `morning`, `evening` veya `weigh_in` (resmi tartı).
  final String period;
  final double kg;

  factory WeightLog.fromJson(Map<String, dynamic> json) => WeightLog(
    id: json['id'] as String,
    date: DateTime.parse(json['log_date'] as String),
    period: json['period'] as String,
    kg: (json['weight_kg'] as num).toDouble(),
  );
}

int _day(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

/// "Günün hedefi": o güne eşit veya sonraki ilk hedef; hepsi geçmişse
/// sonuncusu. [targets] tarihe göre sıralıdır. Hedef yoksa `null`.
double? targetFor(List<WeightTarget> targets, DateTime date) {
  if (targets.isEmpty) return null;
  for (final t in targets) {
    if (_day(t.date) >= _day(date)) return t.kg;
  }
  return targets.last.kg;
}

/// Tarih son kesme döneminde mi (kesme başlangıcı ≤ tarih ≤ tartı günü)?
bool inCut(FightCamp camp, DateTime date) =>
    camp.cutStart != null &&
    _day(date) >= _day(camp.cutStart!) &&
    _day(date) <= _day(camp.endDate);

/// BR-07 uyarısının nedenleri.
class WeightWarning {
  const WeightWarning({required this.overTarget, required this.fastDrop});

  /// Sabah tartısı günün hedefinin %2'sinden fazla üstünde.
  final bool overTarget;

  /// Son 7 günün en yüksek sabah tartısından %1,5'ten fazla düşüş.
  final bool fastDrop;
}

/// BR-07, BR-12: son sabah tartısına bakar. Aktif kamp veya hedef yoksa,
/// kesme dönemindeyse, tartı günü geçtiyse ya da iki koşul da sağlanmıyorsa `null`.
/// Uygulama sabitidir, tıbbi ölçüt değildir.
WeightWarning? weightWarning(FightCamp? camp, List<WeightLog> logs) {
  if (camp == null || camp.status != 'active') return null;
  final mornings = [
    for (final l in logs)
      if (l.period == 'morning') l,
  ]..sort((a, b) => a.date.compareTo(b.date));
  if (mornings.isEmpty) return null;
  final latest = mornings.last;
  final target = targetFor(camp.targets, latest.date);
  if (target == null || inCut(camp, latest.date)) return null;
  // Tartıdan sonra kilo almak beklenir.
  if (_day(latest.date) > _day(camp.endDate)) return null;

  // Tam sınırdaki değer uyarı sayılmaz (küsurat hatasına karşı pay).
  final over = latest.kg > target * 1.02 + 1e-9;
  var highest = latest.kg;
  for (final l in mornings) {
    final age = _day(latest.date) - _day(l.date);
    if (age <= 7 && l.kg > highest) highest = l.kg;
  }
  final drop = highest - latest.kg > highest * 0.015 + 1e-9;
  return over || drop
      ? WeightWarning(overTarget: over, fastDrop: drop)
      : null;
}
