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
    this.hasWarning = false,
  });

  /// Son sabah tartısı.
  final WeightLog latest;

  /// Kampın başlangıç ve hedef (resmi tartı) kilosu.
  final double startKg;
  final double goalKg;

  /// BR-07 kilo uyarısı var mı (çubuk sarı olur).
  final bool hasWarning;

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
    hasWarning: weightWarning(camp, logs) != null,
  );
}

/// Bir günün antrenman durumu (haftalık şerit).
enum DayState { none, planned, done, missed, unmarked }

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
/// kaçırılan varsa kırmızı, yoksa günü geçip işaretlenmeyen varsa soru işareti,
/// yoksa planlı varsa gri, hepsi tamamsa yeşil.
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
        : sessions.any((s) => s.isUnmarked(today))
        ? DayState.unmarked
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

/// Baş Antrenör ana sayfasında halkanın altındaki satır: bugün geçerli bayrağı
/// veya incelenmemiş ağrı bildirimi olan dövüşçü (en az biri doludur).
class AttentionItem {
  const AttentionItem({required this.fighter, this.flag, this.pain});

  final Fighter fighter;

  /// Bugün geçerli en ağır bayrak.
  final Restriction? flag;

  /// İncelenmemiş bildirimlerin en şiddetlisi.
  final PainReport? pain;

  /// "3 gün kaldı · yeni ağrı" veya "Diz 6/10".
  String detail(DateTime today) {
    final f = flag, p = pain;
    if (f != null) {
      return [flagRemaining(f, today), if (p != null) 'yeni ağrı'].join(' · ');
    }
    return '${p!.categoryName} ${p.painLevel}/$maxPain';
  }
}

/// Dikkat gerekenler: "Sparring yasak", "Hafif temas", yalnız yeni ağrısı
/// olanlar; aynı grupta [fighters] sırası (ada göre) korunur.
List<AttentionItem> attentionItems({
  required List<Fighter> fighters,
  required List<Restriction> restrictions,
  required List<PainReport> pains,
  required DateTime today,
}) {
  final banned = <AttentionItem>[];
  final light = <AttentionItem>[];
  final onlyPain = <AttentionItem>[];
  for (final fighter in fighters) {
    final id = fighter.userId;
    final flag = restrictionOn([
      for (final r in restrictions)
        if (r.fighterId == id) r,
    ], today);
    PainReport? pain;
    for (final p in pains) {
      if (p.fighterId != id || !p.isNew) continue;
      if (pain == null || p.painLevel > pain.painLevel) pain = p;
    }
    if (flag == null && pain == null) continue;
    (flag == null
            ? onlyPain
            : flag.level == noSparring
            ? banned
            : light)
        .add(AttentionItem(fighter: fighter, flag: flag, pain: pain));
  }
  return [...banned, ...light, ...onlyPain];
}

/// Maça bu kadar gün veya daha az kaldıysa gün sayısı kırmızı yazılır.
const urgentFightDays = 14;

/// "Yaklaşan maçlar" satırı: dövüşçü, aktif kampı ve kilo durumu.
class UpcomingFight {
  const UpcomingFight({
    required this.fighter,
    required this.camp,
    this.weight,
    this.alert,
  });

  final Fighter fighter;
  final FightCamp camp;

  /// Son günlerde sabah tartısı yoksa `null`.
  final WeightSummary? weight;

  /// BR-07 uyarısı; kilo planındaysa `null`.
  final WeightAlert? alert;

  bool isUrgent(DateTime today) =>
      daysUntil(camp.fightDate, today) <= urgentFightDays;

  /// "4 gün", "Bugün" veya "Tarihi geçti" (sonucu girilmemiş maç).
  String daysLabel(DateTime today) {
    final days = daysUntil(camp.fightDate, today);
    return days > 0
        ? '$days gün'
        : days == 0
        ? 'Bugün'
        : 'Tarihi geçti';
  }
}

/// Aktif kampı olan dövüşçülerin maçları, en yakın üstte (aynı günde
/// [fighters] sırası, yani ada göre).
List<UpcomingFight> upcomingFights({
  required List<Fighter> fighters,
  required List<FightCamp> camps,
  required Map<String, List<WeightLog>> mornings,
}) {
  final alerts = {
    for (final a in weightAlerts(
      fighters: fighters,
      camps: camps,
      mornings: mornings,
    ))
      a.fighter.userId: a,
  };
  final list = <UpcomingFight>[];
  for (final fighter in fighters) {
    final id = fighter.userId;
    final camp = camps.where((c) => c.fighterId == id).firstOrNull;
    if (camp == null) continue;
    list.add(
      UpcomingFight(
        fighter: fighter,
        camp: camp,
        weight: weightSummary(camp, mornings[id] ?? const []),
        alert: alerts[id],
      ),
    );
  }
  // Dart'ın sıralaması kararlı değildir; aynı günde sırayı elle koru.
  final order = {for (final (i, f) in list.indexed) f: i};
  return list..sort((a, b) {
    final byDate = daysUntil(a.camp.fightDate, b.camp.fightDate);
    return byDate != 0 ? byDate : order[a]!.compareTo(order[b]!);
  });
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

  bool isUrgent(DateTime today) =>
      daysUntil(draft.fightDate, today) <= urgentFightDays;
}
