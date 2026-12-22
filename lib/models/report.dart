import '../core/constants/team_role.dart';
import 'daily_entry.dart';
import 'fight_camp.dart';
import 'pain_report.dart';
import 'sparring.dart';
import 'training_session.dart';
import 'weight_log.dart';

/// S32'de rolün gördüğü bölümler (docs/modules/reporting.md). Yalnız arayüz
/// içindir; asıl sınır RLS'tedir. Antrenman bölümünü herkes görür.
bool canSeeBodyReport(TeamRole role) => role != TeamRole.assistantCoach;

/// Sparring bölümünü Fizyo görmez.
bool canSeeSparringReport(TeamRole role) => role != TeamRole.physio;

/// Bir haftanın antrenman toplamı (`v_training_summary` satırı).
class TrainingWeek {
  const TrainingWeek({
    required this.weekStart,
    required this.completed,
    required this.missed,
    required this.load,
  });

  final DateTime weekStart;
  final int completed;
  final int missed;

  /// Tamamlanan antrenmanların RPE × süre toplamı.
  final int load;

  factory TrainingWeek.fromJson(Map<String, dynamic> json) => TrainingWeek(
    weekStart: DateTime.parse(json['week_start'] as String),
    completed: (json['completed'] as num).toInt(),
    missed: (json['missed'] as num).toInt(),
    load: (json['weekly_load'] as num).toInt(),
  );
}

class TrainingSummary {
  const TrainingSummary(this.weeks);

  /// Eskiden yeniye.
  final List<TrainingWeek> weeks;

  int get completed => weeks.fold(0, (sum, w) => sum + w.completed);
  int get missed => weeks.fold(0, (sum, w) => sum + w.missed);

  /// completed / (completed + missed), yüzde. İkisi de sıfırsa `null` ("–").
  int? get compliance {
    final total = completed + missed;
    return total == 0 ? null : (completed * 100 / total).round();
  }
}

/// Kampın sparring toplamı (`v_sparring_summary` satırı).
class SparringSummary {
  const SparringSummary({
    required this.roundCount,
    required this.strikeDiff,
    this.avgRating,
  });

  final int roundCount;

  /// Atılan − yenilen vuruş.
  final int strikeDiff;

  /// Puan girilmiş raunt yoksa `null`.
  final double? avgRating;

  factory SparringSummary.fromJson(Map<String, dynamic> json) =>
      SparringSummary(
        roundCount: (json['round_count'] as num).toInt(),
        strikeDiff: (json['strike_diff'] as num).toInt(),
        avgRating: (json['avg_rating'] as num?)?.toDouble(),
      );
}

/// Ortalama; boş listede `null`.
double? average(Iterable<num> values) {
  var sum = 0.0;
  var count = 0;
  for (final v in values) {
    sum += v;
    count++;
  }
  return count == 0 ? null : sum / count;
}

/// Ondalık gösterimi: 6.8 → "6,8"; yoksa "–".
String formatDecimal(double? value) =>
    value == null ? '–' : value.toStringAsFixed(1).replaceAll('.', ',');

/// Kamp raporu PDF'inin içeriği (FR-38). Rolün görmediği bölüm `null`dır;
/// boş liste "kayıt yok" demektir. Bütün kayıtlar kampın tarih aralığındadır.
class CampReportData {
  const CampReportData({
    required this.camp,
    required this.fighterName,
    required this.createdAt,
    required this.training,
    required this.trainings,
    this.teamName,
    this.weights,
    this.checkins,
    this.sparring,
    this.sparrings,
    this.pains,
    this.injuries,
  });

  final FightCamp camp;
  final String fighterName;
  final String? teamName;
  final DateTime createdAt;

  final TrainingSummary training;
  final List<TrainingSession> trainings;

  /// Sparring yoksa da `null`; bölümün görünüp görünmeyeceği [sparrings]'e
  /// bakılarak anlaşılır.
  final SparringSummary? sparring;
  final List<SparringSession>? sparrings;

  final List<WeightLog>? weights;
  final List<DatedCheckin>? checkins;
  final List<PainReport>? pains;
  final List<Injury>? injuries;

  /// [period] tartıları, eskiden yeniye.
  List<WeightLog> weightsOf(String period) => [
    for (final l in weights ?? const <WeightLog>[])
      if (l.period == period) l,
  ]..sort((a, b) => a.date.compareTo(b.date));

  double? get avgSleep => average([
    for (final c in checkins ?? const <DatedCheckin>[]) ?c.checkin.sleepH,
  ]);

  double? get avgFatigue => average([
    for (final c in checkins ?? const <DatedCheckin>[]) c.checkin.fatigue,
  ]);

  /// Paylaşılan dosyanın adı: "kamp-raporu-emre-kaya-2026-12-22.pdf".
  String get fileName {
    const plain = {
      'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u', //
    };
    final lower = fighterName
        .replaceAll('İ', 'i')
        .toLowerCase()
        .split('')
        .map((c) => plain[c] ?? c)
        .join();
    final slug = lower
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return [
      'kamp-raporu',
      if (slug.isNotEmpty) slug,
      '${isoDate(createdAt)}.pdf',
    ].join('-');
  }
}

/// Kilo, rapor yazımıyla: 79.4 → "79,4 kg".
String reportKg(double kg) => '${formatKg(kg).replaceAll('.', ',')} kg';

/// PDF'in "Değerlendirme" cümleleri. Yalnız sayılardan, sabit kurallarla
/// kurulur; verisi olmayan konu yazılmaz, tıbbi yorum yapılmaz.
List<String> reportSentences(CampReportData data) {
  double round(double v) => (v * 100).round() / 100;
  final camp = data.camp;
  final sentences = <String>[];

  final mornings = data.weightsOf('morning');
  final weighIn = data.weightsOf('weigh_in').lastOrNull;
  if (mornings.isNotEmpty) {
    final last = mornings.last.kg;
    final change = round(last - camp.startKg);
    sentences.add(
      'Başlangıç kilosu ${reportKg(camp.startKg)}, son sabah tartısı '
      '${reportKg(last)}: ${change == 0
          ? 'değişiklik yok'
          : change < 0
          ? '${reportKg(-change)} düşüş'
          : '${reportKg(change)} artış'}.',
    );
    final left = round(last - camp.targetKg);
    // Tartı günü sonradan ertelendiyse eski resmi tartı kampı kapatmaz.
    if (camp.isOpen &&
        (weighIn == null || weighIn.date.isBefore(camp.endDate))) {
      sentences.add(
        left > 0
            ? 'Tartı hedefine (${reportKg(camp.targetKg)}) ${reportKg(left)} '
                  'kaldı.'
            : 'Son sabah tartısı, tartı hedefinin '
                  '(${reportKg(camp.targetKg)}) üstünde değil.',
      );
    }
  }
  if (weighIn != null) {
    final over = round(weighIn.kg - camp.targetKg);
    sentences.add(
      'Resmi tartı (${formatDate(weighIn.date)}) ${reportKg(weighIn.kg)}: '
      '${over > 0 ? 'hedefin ${reportKg(over)} üstünde' : 'hedef tutturuldu'}.',
    );
  }

  final done = data.training.completed;
  final missed = data.training.missed;
  if (done + missed > 0) {
    sentences.add(
      'Sonucu girilen ${done + missed} antrenmandan $done tanesi tamamlandı, '
      '$missed tanesi kaçırıldı (uyum %${data.training.compliance}).',
    );
  }
  final loaded = [
    for (final w in data.training.weeks)
      if (w.load > 0) w,
  ];
  if (loaded.length > 1) {
    final top = loaded.reduce((a, b) => b.load > a.load ? b : a);
    sentences.add(
      'Antrenman yükü en yüksek hafta ${formatDate(top.weekStart)} haftası '
      '(yük ${top.load}).',
    );
  }

  final checkins = data.checkins ?? const [];
  if (checkins.isNotEmpty) {
    final sleep = data.avgSleep;
    sentences.add(
      '${checkins.length} günlük kayda göre '
      '${sleep == null ? '' : 'ortalama uyku ${formatDecimal(sleep)} saat, '}'
      'ortalama yorgunluk ${formatDecimal(data.avgFatigue)}/5.',
    );
  }

  final sparring = data.sparring;
  if (sparring != null && sparring.roundCount > 0) {
    final diff = sparring.strikeDiff;
    sentences.add(
      '${sparring.roundCount} sparring rauntunda atılan ve yenilen vuruş '
      '${diff == 0
          ? 'eşit'
          : diff > 0
          ? 'farkı +$diff: atılan daha fazla'
          : 'farkı $diff: yenilen daha fazla'}.',
    );
  }

  final injuries = data.injuries ?? const [];
  if (injuries.isNotEmpty) {
    final open = injuries.where((i) => !i.isHealed).length;
    sentences.add(
      injuries.length == 1
          ? 'Kamp döneminde 1 sakatlık kaydı var, '
                '${open == 0 ? 'iyileşti' : 'henüz iyileşmedi'}.'
          : 'Kamp döneminde ${injuries.length} sakatlık kaydı var, '
                '${open == 0 ? 'hepsi iyileşti' : '$open tanesi iyileşmedi'}.',
    );
  }
  return sentences;
}
