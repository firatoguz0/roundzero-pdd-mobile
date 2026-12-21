import 'analysis.dart';
import 'daily_entry.dart';
import 'fight_camp.dart';
import 'fighter.dart';
import 'pain_report.dart';
import 'sparring.dart';
import 'training_session.dart';
import 'weight_log.dart';

/// [to] ile [from] arasındaki takvim günü farkı (saat ve yaz saati sayılmaz).
int daysUntil(DateTime to, DateTime from) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Dövüşçü ana sayfasındaki kilo kartı (yalnız aktif kampı olan dövüşçü).
/// Ayrıntı (hedef eğrisi, fark, uyarı) Kilo sekmesindedir.
class WeightSummary {
  const WeightSummary({
    required this.latest,
    required this.startKg,
    required this.goalKg,
  });

  /// Son sabah tartısı.
  final WeightLog latest;

  /// Kampın başlangıç ve hedef (resmi tartı) kilosu.
  final double startKg;
  final double goalKg;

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
WeightSummary? weightSummary(FightCamp camp, List<WeightLog> logs) {
  WeightLog? latest;
  for (final log in logs) {
    if (log.period != 'morning') continue;
    if (latest == null || log.date.isAfter(latest.date)) latest = log;
  }
  if (latest == null) return null;
  return WeightSummary(
    latest: latest,
    startKg: camp.startKg,
    goalKg: camp.targetKg,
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

/// Baş Antrenör durum listesindeki etiket. Sıra önceliktir: önce bayrak, sonra
/// yeni ağrı, sonra kilo uyarısı, sorunsuzlar en sonda.
enum FighterAlert { restriction, newPain, weight, none }

/// Durum listesindeki bir dövüşçü.
class FighterStatus {
  const FighterStatus({
    required this.fighter,
    required this.alert,
    this.camp,
    this.restriction,
  });

  final Fighter fighter;

  /// En ağır sorun; sorun yoksa [FighterAlert.none].
  final FighterAlert alert;
  final FightCamp? camp;

  /// [alert] bayrak ise geçerli bayrak ("Sparring yasak" veya "Hafif temas").
  final Restriction? restriction;

  String get label => switch (alert) {
    FighterAlert.restriction =>
      restriction?.level == noSparring ? 'Sparring yasak' : 'Hafif temas',
    FighterAlert.newPain => 'Yeni ağrı',
    FighterAlert.weight => 'Kilo planın dışında',
    FighterAlert.none => 'Sorun yok',
  };

  /// "Maça 12 gün", "Maç bugün" veya "Kampı yok".
  String campLine(DateTime today) {
    final c = camp;
    if (c == null) return 'Kampı yok';
    final days = daysUntil(c.fightDate, today);
    return days > 0
        ? 'Maça $days gün'
        : days == 0
        ? 'Maç bugün'
        : 'Maç tarihi geçti';
  }
}

/// Dövüşçülerin durumu, dikkat gerekenler üstte (aynı grupta [fighters]
/// sırası, yani ada göre, korunur). Kilo uyarısı yalnız verilen sabah
/// tartılarından ve aktif kamptan hesaplanır (BR-07, BR-12).
List<FighterStatus> fighterStatuses({
  required List<Fighter> fighters,
  required List<Restriction> restrictions,
  required List<PainReport> pains,
  required List<FightCamp> camps,
  required Map<String, List<WeightLog>> mornings,
  required DateTime today,
}) {
  final list = <FighterStatus>[];
  for (final fighter in fighters) {
    final id = fighter.userId;
    final camp = camps.where((c) => c.fighterId == id).firstOrNull;
    final restriction = restrictionOn([
      for (final r in restrictions)
        if (r.fighterId == id) r,
    ], today);
    final alert = restriction != null
        ? FighterAlert.restriction
        : pains.any((p) => p.fighterId == id && p.isNew)
        ? FighterAlert.newPain
        : weightWarning(camp, mornings[id] ?? const []) != null
        ? FighterAlert.weight
        : FighterAlert.none;
    list.add(
      FighterStatus(
        fighter: fighter,
        alert: alert,
        camp: camp,
        restriction: restriction,
      ),
    );
  }
  // Dart'ın sıralaması kararlı değildir; aynı öncelikte sırayı elle koru.
  final order = {for (var i = 0; i < list.length; i++) list[i]: i};
  list.sort((a, b) {
    final byAlert = a.alert.index.compareTo(b.alert.index);
    return byAlert != 0 ? byAlert : order[a]!.compareTo(order[b]!);
  });
  return list;
}

/// Takımın bugünkü bir antrenmanı, dövüşçünün adıyla.
class TeamTraining {
  const TeamTraining(this.session, this.fighterName);

  final TrainingSession session;
  final String fighterName;
}

/// Bugünün (yerel gün) iptal edilmemiş antrenmanları, saate göre; dövüşçü adı
/// [names] içinden (bulunamazsa "Dövüşçü").
List<TeamTraining> teamTodaysTrainings(
  Iterable<TrainingSession> week,
  Map<String, String> names,
  DateTime today,
) => [
  for (final s in todaysTrainings(week, today))
    TeamTraining(s, names[s.fighterId] ?? unknownFighterName),
];

/// Ana sayfa listelerinde dövüşçü adı bulunamazsa yazılan ad.
const unknownFighterName = 'Dövüşçü';

/// Bayrak satırı: dövüşçünün adı ve geçerli bayrağı.
class NamedFlag {
  const NamedFlag(this.fighterName, this.restriction);

  final String fighterName;
  final Restriction restriction;
}

/// [today] günü geçerli bayraklar, dövüşçü başına yalnız en ağırı: "Sparring
/// yasak" önce, kendi içinde ada göre.
List<NamedFlag> activeFlags(
  Iterable<Restriction> restrictions,
  Map<String, String> names,
  DateTime today,
) {
  final byFighter = <String, List<Restriction>>{};
  for (final r in restrictions) {
    (byFighter[r.fighterId] ??= []).add(r);
  }
  final list = <NamedFlag>[];
  for (final MapEntry(key: id, value: own) in byFighter.entries) {
    final worst = restrictionOn(own, today);
    if (worst != null) {
      list.add(NamedFlag(names[id] ?? unknownFighterName, worst));
    }
  }
  int rank(NamedFlag f) => f.restriction.level == noSparring ? 0 : 1;
  list.sort((a, b) {
    final byLevel = rank(a).compareTo(rank(b));
    return byLevel != 0
        ? byLevel
        : a.fighterName.toLowerCase().compareTo(b.fighterName.toLowerCase());
  });
  return list;
}

/// Bayrağın bitmesine kalan: "3 gün kaldı", "Bugün bitiyor", "Bitiş günü yok".
String flagRemaining(Restriction flag, DateTime today) {
  final end = flag.endsOn;
  if (end == null) return 'Bitiş günü yok';
  final days = daysUntil(end, today);
  return days > 0 ? '$days gün kaldı' : 'Bugün bitiyor';
}

/// Fizyo ana sayfasındaki halka: dövüşçülerin bugünkü bayrak durumu.
class TeamReadiness {
  const TeamReadiness({
    required this.ready,
    required this.light,
    required this.banned,
  });

  /// Bugün geçerli bayrağı olmayanlar (ağrısı olabilir).
  final int ready;

  /// En ağır bayrağı "Hafif temas" olanlar.
  final int light;

  /// "Sparring yasak" bayrağı olanlar.
  final int banned;

  int get total => ready + light + banned;
}

/// Her dövüşçü, bugünkü en ağır bayrağına göre bir kez sayılır.
TeamReadiness teamReadiness(
  List<Fighter> fighters,
  List<Restriction> restrictions,
  DateTime today,
) {
  var ready = 0, light = 0, banned = 0;
  for (final fighter in fighters) {
    final flag = restrictionOn([
      for (final r in restrictions)
        if (r.fighterId == fighter.userId) r,
    ], today);
    if (flag == null) {
      ready++;
    } else if (flag.level == noSparring) {
      banned++;
    } else {
      light++;
    }
  }
  return TeamReadiness(ready: ready, light: light, banned: banned);
}

/// Vücut haritasındaki bir kayıt: "Emre Kaya, yeni ağrı 6/10".
class BodyMark {
  const BodyMark(this.fighterName, this.detail, {required this.isNewPain});

  final String fighterName;
  final String detail;
  final bool isNewPain;
}

/// Vücut haritasındaki bir bölge (`injury_categories` adı) ve kayıtları.
class BodyRegion {
  const BodyRegion(this.name, this.marks);

  final String name;

  /// Yeni ağrılar önce.
  final List<BodyMark> marks;

  /// Bölgede incelenmemiş ağrı varsa kırmızı, yalnız sakatlık varsa sarı.
  bool get hasNewPain => marks.any((m) => m.isNewPain);
}

/// İncelenmemiş ağrılar ve iyileşmemiş sakatlıklar, bölgeye göre. Yeni ağrı
/// olan bölgeler önce, sonra kaydı çok olan, eşitlikte ada göre.
List<BodyRegion> bodyRegions(
  Iterable<PainReport> pains,
  Iterable<Injury> injuries,
  Map<String, String> names,
) {
  final marks = <String, List<BodyMark>>{};
  for (final p in pains) {
    if (!p.isNew) continue;
    (marks[p.categoryName] ??= []).add(
      BodyMark(
        names[p.fighterId] ?? unknownFighterName,
        'yeni ağrı ${p.painLevel}/$maxPain',
        isNewPain: true,
      ),
    );
  }
  for (final i in injuries) {
    if (i.isHealed) continue;
    (marks[i.categoryName] ??= []).add(
      BodyMark(
        names[i.fighterId] ?? unknownFighterName,
        i.status == injuryRecovering ? 'iyileşiyor' : 'aktif sakatlık',
        isNewPain: false,
      ),
    );
  }
  int rank(BodyRegion r) => r.hasNewPain ? 0 : 1;
  return [
    for (final MapEntry(:key, :value) in marks.entries) BodyRegion(key, value),
  ]..sort((a, b) {
    final byPain = rank(a).compareTo(rank(b));
    if (byPain != 0) return byPain;
    final byCount = b.marks.length.compareTo(a.marks.length);
    return byCount != 0 ? byCount : a.name.compareTo(b.name);
  });
}

/// Kilo uyarısı satırı (BR-07).
class WeightAlert {
  const WeightAlert(this.fighter, this.camp, this.warning, this.recentKg);

  final Fighter fighter;
  final FightCamp camp;
  final WeightWarning warning;

  /// Son sabah tartısı ve önceki 7 günün sabah tartıları, eskiden yeniye.
  final List<double> recentKg;

  /// Son 7 günün en yüksek tartısından bugünküne düşüş (kg).
  double get dropKg {
    final highest = recentKg.reduce((a, b) => a > b ? a : b);
    return ((highest - recentKg.last) * 10).round() / 10;
  }

  /// "Hedefin üstünde", "7 günde 1,8 kg düşüş" veya ikisi birden.
  String get label => [
    if (warning.overTarget) 'Hedefin üstünde',
    if (warning.fastDrop) '7 günde ${formatKg(dropKg)} kg düşüş',
  ].join(', ');
}

/// Son sabah tartısı ile ondan önceki 7 günün sabah tartıları (kg).
List<double> _recentMornings(List<WeightLog> logs) {
  final mornings = [
    for (final l in logs)
      if (l.period == 'morning') l,
  ]..sort((a, b) => a.date.compareTo(b.date));
  return [
    for (final l in mornings)
      if (daysUntil(mornings.last.date, l.date) <= 7) l.kg,
  ];
}

/// Aktif kampı olup kilosu uyarı veren dövüşçüler, [fighters] sırasıyla.
List<WeightAlert> weightAlerts({
  required List<Fighter> fighters,
  required List<FightCamp> camps,
  required Map<String, List<WeightLog>> mornings,
}) {
  final list = <WeightAlert>[];
  for (final fighter in fighters) {
    final camp = camps.where((c) => c.fighterId == fighter.userId).firstOrNull;
    final logs = mornings[fighter.userId] ?? const <WeightLog>[];
    final warning = weightWarning(camp, logs);
    if (camp != null && warning != null) {
      list.add(WeightAlert(fighter, camp, warning, _recentMornings(logs)));
    }
  }
  return list;
}

/// Son sparring satırı.
class NamedSparring {
  const NamedSparring(this.fighterName, this.session);

  final String fighterName;
  final SparringSession session;

  /// Raunt girilmemişse çubuk çizilmez.
  bool get hasRounds => session.rounds.isNotEmpty;

  /// Tüm rauntlarda atılan ve yenilen vuruş.
  int get landed => session.rounds.fold(0, (sum, r) => sum + r.strikesLanded);
  int get absorbed =>
      session.rounds.fold(0, (sum, r) => sum + r.strikesAbsorbed);

  /// Atılan − yenilen.
  int get diff => strikeDiff(session.rounds);
}

/// Çubukların ölçeği: verilen kayıtlardaki en büyük vuruş sayısı (en az 1).
int maxStrikes(Iterable<NamedSparring> list) {
  var max = 1;
  for (final s in list) {
    if (s.landed > max) max = s.landed;
    if (s.absorbed > max) max = s.absorbed;
  }
  return max;
}

/// Bitmeyen maç planı satırı: taslak analiz ve dövüşçünün adı.
class NamedDraft {
  const NamedDraft(this.fighterName, this.draft);

  final String fighterName;
  final DraftAnalysis draft;

  /// Maça kalan gün bu sayı veya altındaysa satır kırmızı yazılır.
  static const urgentDays = 14;

  bool isUrgent(DateTime today) =>
      daysUntil(draft.fightDate, today) <= urgentDays;
}
