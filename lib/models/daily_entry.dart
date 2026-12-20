/// Tartı dönemleri (`weight_logs.period`). Resmi tartı burada girilmez.
const periodLabels = {'morning': 'Sabah', 'evening': 'Akşam'};

/// Saate göre ön seçili dönem: 15.00'ten önce sabah.
String defaultPeriod(DateTime now) => now.hour < 15 ? 'morning' : 'evening';

/// Günlük durum (`daily_checkins`): günde bir kayıt.
class DailyCheckin {
  const DailyCheckin({
    required this.fatigue,
    this.sleepH,
    this.waterL,
    this.note,
  });

  final int fatigue;
  final double? sleepH;
  final double? waterL;
  final String? note;

  factory DailyCheckin.fromJson(Map<String, dynamic> json) => DailyCheckin(
    fatigue: json['fatigue'] as int,
    sleepH: (json['sleep_h'] as num?)?.toDouble(),
    waterL: (json['water_l'] as num?)?.toDouble(),
    note: json['note'] as String?,
  );
}

/// Tarihiyle birlikte günlük durum (ana sayfadaki "Son 7 gün" kartı).
class DatedCheckin {
  const DatedCheckin(this.date, this.checkin);

  final DateTime date;
  final DailyCheckin checkin;
}

/// S20 açılırken o günün daha önce girilmiş kayıtları.
class TodayEntry {
  const TodayEntry({
    required this.date,
    this.weights = const {},
    this.checkin,
    this.hasCamp = false,
  });

  final DateTime date;

  /// Aktif kampı varsa kilo zorunludur; yoksa isteğe bağlıdır.
  final bool hasCamp;

  /// Dönem → kilo.
  final Map<String, double> weights;
  final DailyCheckin? checkin;
}
