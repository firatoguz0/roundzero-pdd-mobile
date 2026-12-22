import '../core/constants/team_role.dart';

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
