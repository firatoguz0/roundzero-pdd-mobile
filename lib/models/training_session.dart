import '../core/constants/team_role.dart';
import 'fight_camp.dart' show isoDate;
import 'team_member.dart' show conditioningDiscipline;

/// Antrenman türleri (`training_sessions.type`).
const trainingTypeLabels = {
  'striking': 'Vuruş',
  'wrestling': 'Güreş',
  'bjj': 'BJJ',
  'sparring': 'Sparring',
  'conditioning': 'Kondisyon',
  'strength': 'Kuvvet',
  'recovery': 'Toparlanma',
};

/// Antrenman durumları (`training_sessions.status`).
const trainingStatusLabels = {
  'planned': 'Planlı',
  'completed': 'Tamamlandı',
  'missed': 'Kaçırıldı',
  'cancelled': 'İptal',
};

/// Günü geçip işaretlenmeyen antrenmanın yazısı (BR-14).
const unmarkedLabel = 'İşaretlenmedi';

/// Rolün planlayabildiği türler. Boşsa rol plan yapamaz (Fizyoterapist ve
/// dövüşçü yalnız okur). [discipline] yalnız Branş Antrenörü içindir
/// (veritabanında `coach_can_plan`).
///
/// Yalnız arayüz içindir; asıl kontrol RLS'tedir.
Set<String> plannableTypes(TeamRole role, [String? discipline]) =>
    switch (role) {
      TeamRole.headCoach => trainingTypeLabels.keys.toSet(),
      TeamRole.assistantCoach => switch (discipline) {
        'striking' => const {'striking', 'sparring'},
        'wrestling' || 'bjj' => const {'wrestling', 'bjj', 'sparring'},
        conditioningDiscipline => const {
          'conditioning',
          'strength',
          'recovery',
        },
        // Branş seçilmemiş: ayar beklemeden dövüş türlerini planlayabilir.
        _ => const {'striking', 'wrestling', 'bjj', 'sparring'},
      },
      TeamRole.physio || TeamRole.fighter => const {},
    };

/// Süre 10–300 dakika (veritabanı kuralı).
String? validateDuration(String? value) {
  final minutes = int.tryParse((value ?? '').trim());
  return minutes == null || minutes < 10 || minutes > 300
      ? 'Süre 10–300 dakika olmalı.'
      : null;
}

/// Haftanın ilk günü (pazartesi, gece yarısı, yerel saat).
DateTime weekStart(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - 1));

/// [start]'tan [weeks] hafta sonrası. Gün eklenerek hesaplanır; yaz saati
/// geçişinde saat kaymaz.
DateTime addWeeks(DateTime start, int weeks) =>
    DateTime(start.year, start.month, start.day + 7 * weeks);

/// Uyum = tamamlanan / (tamamlanan + kaçırılan). İkisi de yoksa `null`.
double? adherence(Iterable<TrainingSession> sessions) {
  final completed = sessions.where((s) => s.status == 'completed').length;
  final missed = sessions.where((s) => s.status == 'missed').length;
  if (completed + missed == 0) return null;
  return completed / (completed + missed);
}

/// Haftalık yük = Σ(RPE × süre), yalnız tamamlanan ve RPE girilmiş antrenmanlar.
int trainingLoad(Iterable<TrainingSession> sessions) => sessions
    .where((s) => s.status == 'completed' && s.rpe != null)
    .fold(0, (sum, s) => sum + s.rpe! * s.durationMin);

/// Bir haftanın ilerlemesi: iptal edilmeyen antrenmanların kaçı tamam?
class WeekProgress {
  const WeekProgress(
    this.start, {
    required this.completed,
    required this.total,
  });

  /// [day] gününün haftası; [sessions] o haftanın antrenmanlarıdır.
  factory WeekProgress.of(Iterable<TrainingSession> sessions, DateTime day) {
    final active = sessions.where((s) => !s.isCancelled);
    return WeekProgress(
      weekStart(day),
      completed: active.where((s) => s.status == 'completed').length,
      total: active.length,
    );
  }

  final DateTime start;
  final int completed;
  final int total;

  /// "Bu hafta 4 antrenmanın 3'ü tamam." Eski haftada "O hafta…".
  String sentence(DateTime now) =>
      '${start == weekStart(now) ? 'Bu' : 'O'} hafta $total antrenmanın '
      "$completed'${ofSuffix(completed)} tamam.";
}

/// Sayının okunuşuna göre iyelik eki: 1'i, 2'si, 3'ü, 6'sı, 10'u.
String ofSuffix(int number) => switch (number % 10) {
  1 || 5 || 8 => 'i',
  2 || 7 => 'si',
  3 || 4 => 'ü',
  6 => 'sı',
  9 => 'u',
  // Onluklar: sıfır, on, yirmi, otuz, kırk, elli, altmış, yetmiş…
  _ => switch (number % 100) {
    10 || 30 => 'u',
    20 || 50 => 'si',
    70 || 80 => 'i',
    _ => 'ı',
  },
};

/// Bir antrenman (S22, S23).
class TrainingSession {
  const TrainingSession({
    required this.id,
    required this.version,
    required this.fighterId,
    required this.type,
    required this.title,
    required this.scheduledAt,
    required this.durationMin,
    required this.status,
    this.campId,
    this.rpe,
    this.coachNote,
    this.fighterNote,
  });

  final String id;

  /// Okunan sürüm; güncellerken geri gönderilir.
  final int version;
  final String fighterId;
  final String type;
  final String title;

  /// Yerel saat.
  final DateTime scheduledAt;
  final int durationMin;
  final String status;
  final String? campId;
  final int? rpe;
  final String? coachNote;
  final String? fighterNote;

  bool get isCancelled => status == 'cancelled';

  /// Dövüşçü "tamamlandı" veya "kaçırıldı" dedi. Kayıt artık geçmiştir:
  /// antrenör değiştiremez (BR-16, veritabanında `guard_training_locked`).
  bool get isReported => status == 'completed' || status == 'missed';

  /// Başlangıç + süre.
  DateTime get endsAt => scheduledAt.add(Duration(minutes: durationMin));

  /// Dövüşçü antrenmanı bitince işaretler, çünkü RPE sonunda verilir; sonrası
  /// serbesttir (BR-14). Asıl kontrol veritabanındadır (`guard_training_update`).
  bool canBeReported(DateTime now) => !isCancelled && !endsAt.isAfter(now);

  /// Günü geçti ama dövüşçü "tamamlandı" veya "kaçırıldı" demedi. Veritabanında
  /// ayrı bir durum değildir (`planned` kalır), tarihten anlaşılır.
  bool isUnmarked(DateTime now) =>
      status == 'planned' &&
      canBeReported(now) &&
      isoDate(scheduledAt).compareTo(isoDate(now)) < 0;

  /// Ekranda ve PDF'te yazan durum.
  String statusLabel(DateTime now) =>
      isUnmarked(now) ? unmarkedLabel : trainingStatusLabels[status] ?? status;

  factory TrainingSession.fromJson(Map<String, dynamic> json) =>
      TrainingSession(
        id: json['id'] as String,
        version: json['version'] as int,
        fighterId: json['fighter_id'] as String,
        type: json['type'] as String,
        title: json['title'] as String,
        scheduledAt: DateTime.parse(json['scheduled_at'] as String).toLocal(),
        durationMin: json['duration_min'] as int,
        status: json['status'] as String,
        campId: json['camp_id'] as String?,
        rpe: json['rpe'] as int?,
        coachNote: json['coach_note'] as String?,
        fighterNote: json['fighter_note'] as String?,
      );
}

/// Planlayanın girdiği alanlar (S23 formu).
class TrainingPlan {
  const TrainingPlan({
    required this.teamId,
    required this.fighterId,
    required this.type,
    required this.title,
    required this.scheduledAt,
    required this.durationMin,
    this.coachNote,
  });

  final String teamId;
  final String fighterId;
  final String type;
  final String title;
  final DateTime scheduledAt;
  final int durationMin;
  final String? coachNote;

  /// Plan değişikliğinde gönderilenler (dövüşçü ve takım değişmez).
  Map<String, dynamic> toChanges() => {
    'type': type,
    'title': title,
    'scheduled_at': scheduledAt.toUtc().toIso8601String(),
    'duration_min': durationMin,
    'coach_note': coachNote,
  };

  /// Yeni kayıt; aktif kamp varsa [campId] ile ona bağlanır.
  Map<String, dynamic> toInsert(String? campId) => {
    ...toChanges(),
    'team_id': teamId,
    'fighter_id': fighterId,
    'camp_id': campId,
  };
}

/// Antrenman günü kampın tarihleri içinde mi (gün olarak)?
bool withinCamp(DateTime when, DateTime start, DateTime end) {
  final day = isoDate(when);
  return day.compareTo(isoDate(start)) >= 0 && day.compareTo(isoDate(end)) <= 0;
}
