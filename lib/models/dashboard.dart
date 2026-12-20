import 'daily_entry.dart';
import 'fight_camp.dart';
import 'pain_report.dart';
import 'training_session.dart';
import 'weight_log.dart';

/// [to] ile [from] arasındaki takvim günü farkı (saat ve yaz saati sayılmaz).
int daysUntil(DateTime to, DateTime from) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Haftalık hedef: bugüne eşit veya sonraki ilk hedef satırı; yoksa `null`
/// (çağıran kampın hedef kilosuna döner). docs/modules/dashboard.md, bölüm 5.
WeightTarget? nextTarget(FightCamp camp, DateTime today) {
  for (final target in camp.targets) {
    if (daysUntil(target.date, today) >= 0) return target;
  }
  return null;
}

/// "+1.2" / "-0.4" / "0" (bir ondalık).
String signedNumber(double kg) {
  final rounded = (kg * 10).round() / 10;
  return '${rounded > 0 ? '+' : ''}${formatKg(rounded)}';
}

/// "+1.2 kg" / "-0.4 kg" / "0 kg".
String signedKg(double kg) => '${signedNumber(kg)} kg';

/// Dövüşçü ana sayfasındaki kilo kartı (yalnız aktif kampı olan dövüşçü).
class WeightSummary {
  const WeightSummary({
    required this.latest,
    required this.startKg,
    required this.goalKg,
    required this.weighInDate,
    this.target,
    this.targetDate,
    this.change,
  });

  /// Son sabah tartısı.
  final WeightLog latest;

  /// Kampın başlangıç ve hedef (resmi tartı) kilosu.
  final double startKg;
  final double goalKg;

  /// Resmi tartı günü (kampın bitişi).
  final DateTime weighInDate;

  /// Haftalık hedef ve tarihi; hedef satırı kalmadıysa tarih `null`.
  final double? target;
  final DateTime? targetDate;

  /// Son 7 günde sabah kilosunun değişimi (eksi = verdi). Karşılaştıracak
  /// ikinci bir tartı yoksa `null`.
  final double? change;

  /// Son tartı haftalık hedefin kaç kg üstünde (altındaysa eksi).
  double? get diff => target == null ? null : latest.kg - target!;

  /// Başlangıçtan hedefe ilerleme, 0–1. Başlangıç hedefin üstünde değilse `null`.
  double? get progress => startKg > goalKg
      ? ((startKg - latest.kg) / (startKg - goalKg)).clamp(0.0, 1.0)
      : null;

  /// Tartı hedefine kalan kg; hedefteyse 0.
  double get remainingKg {
    final left = ((latest.kg - goalKg) * 10).round() / 10;
    return left < 0 ? 0 : left;
  }
}

/// Sabah tartısı yoksa `null`.
WeightSummary? weightSummary(
  FightCamp camp,
  List<WeightLog> logs,
  DateTime today,
) {
  final mornings = [
    for (final log in logs)
      if (log.period == 'morning') log,
  ]..sort((a, b) => a.date.compareTo(b.date));
  if (mornings.isEmpty) return null;
  final latest = mornings.last;
  // Son tartıdan en çok 7 gün önceki en eski sabah tartısı.
  final before = mornings
      .where((log) => log != latest && daysUntil(latest.date, log.date) <= 7)
      .firstOrNull;
  final next = nextTarget(camp, today);
  return WeightSummary(
    latest: latest,
    startKg: camp.startKg,
    goalKg: camp.targetKg,
    weighInDate: camp.endDate,
    target: next?.kg ?? camp.targetKg,
    targetDate: next?.date,
    change: before == null ? null : latest.kg - before.kg,
  );
}

/// Bir günün antrenman durumu (haftalık şerit).
enum DayState { none, planned, done, missed }

class WeekDay {
  const WeekDay(this.date, this.state, {required this.isToday});

  final DateTime date;
  final DayState state;
  final bool isToday;
}

/// Pazartesi–pazar şeridi ve sayaç ("3/5").
class WeekStrip {
  const WeekStrip(this.days, {required this.completed, required this.total});

  final List<WeekDay> days;
  final int completed;

  /// İptal edilmeyen antrenman sayısı.
  final int total;
}

/// Haftanın iptal edilmemiş antrenmanlarından şerit çıkarır. Bir günde
/// kaçırılan varsa kırmızı, yoksa planlı varsa gri, hepsi tamamsa yeşil.
WeekStrip weekStrip(Iterable<TrainingSession> week, DateTime today) {
  final start = weekStart(today);
  final active = [
    for (final session in week)
      if (!session.isCancelled) session,
  ];
  final days = <WeekDay>[];
  for (var i = 0; i < 7; i++) {
    final date = DateTime(start.year, start.month, start.day + i);
    final sessions = [
      for (final s in active)
        if (daysUntil(s.scheduledAt, date) == 0) s,
    ];
    final state = sessions.isEmpty
        ? DayState.none
        : sessions.any((s) => s.status == 'missed')
        ? DayState.missed
        : sessions.any((s) => s.status != 'completed')
        ? DayState.planned
        : DayState.done;
    days.add(WeekDay(date, state, isToday: daysUntil(today, date) == 0));
  }
  return WeekStrip(
    days,
    completed: active.where((s) => s.status == 'completed').length,
    total: active.length,
  );
}

/// Bugünün (yerel gün) iptal edilmemiş antrenmanları, saate göre.
List<TrainingSession> todaysTrainings(
  Iterable<TrainingSession> sessions,
  DateTime today,
) =>
    [
      for (final session in sessions)
        if (!session.isCancelled && daysUntil(session.scheduledAt, today) == 0)
          session,
    ]..sort((a, b) {
      final byTime = a.scheduledAt.compareTo(b.scheduledAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });

/// Haftalık şerit ve bugünün antrenmanları (tek kart).
class FighterWeek {
  const FighterWeek(this.strip, this.today);

  final WeekStrip strip;
  final List<TrainingSession> today;
}

/// "Son 7 gün" kartındaki bir gün.
class WellnessDay {
  const WellnessDay(
    this.date, {
    this.sleepH,
    this.fatigue,
    this.hasPain = false,
  });

  final DateTime date;
  final double? sleepH;
  final int? fatigue;
  final bool hasPain;
}

/// "Son 7 gün" kartı: bugün dahil 7 gün (eskiden yeniye) ve ağrı bildirim sayısı.
class Wellness {
  const Wellness(this.days, this.painCount);

  final List<WellnessDay> days;
  final int painCount;

  /// Hiçbir günde uyku, yorgunluk veya ağrı kaydı yok.
  bool get isEmpty =>
      days.every((d) => d.sleepH == null && d.fatigue == null && !d.hasPain);
}

Wellness wellnessWeek(
  Iterable<DatedCheckin> checkins,
  Iterable<PainReport> pains,
  DateTime today,
) {
  final days = <WellnessDay>[];
  var painCount = 0;
  for (var back = 6; back >= 0; back--) {
    final date = DateTime(today.year, today.month, today.day - back);
    final checkin = checkins
        .where((c) => daysUntil(c.date, date) == 0)
        .firstOrNull
        ?.checkin;
    final dayPains = pains.where((p) => daysUntil(p.createdAt, date) == 0);
    painCount += dayPains.length;
    days.add(
      WellnessDay(
        date,
        sleepH: checkin?.sleepH,
        fatigue: checkin?.fatigue,
        hasPain: dayPains.isNotEmpty,
      ),
    );
  }
  return Wellness(days, painCount);
}
