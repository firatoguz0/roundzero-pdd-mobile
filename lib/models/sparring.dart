import '../core/constants/team_role.dart';
import 'fight_camp.dart' show isoDate;

/// Sparring'i Baş ve Branş Antrenörü yazar. Yalnız arayüz içindir; asıl
/// kontrol RLS'tedir.
bool canEditSparring(TeamRole role) =>
    role == TeamRole.headCoach || role == TeamRole.assistantCoach;

/// Yoğunluk (`sparring_sessions.intensity`).
const intensityLabels = {'light': 'Hafif', 'medium': 'Orta', 'hard': 'Sert'};

/// Kısıtlama seviyeleri (`training_restrictions.level`).
const noSparring = 'no_sparring';
const lightContact = 'light_contact';

/// Bir raunt (`sparring_rounds`).
class SparringRound {
  const SparringRound({
    required this.id,
    required this.version,
    required this.roundNo,
    this.strikesLanded = 0,
    this.strikesAbsorbed = 0,
    this.takedownsLanded = 0,
    this.takedownsConceded = 0,
    this.subAttempts = 0,
    this.rating,
    this.note,
  });

  final String id;

  /// Okunan sürüm; güncellerken geri gönderilir.
  final int version;
  final int roundNo;
  final int strikesLanded;
  final int strikesAbsorbed;
  final int takedownsLanded;
  final int takedownsConceded;
  final int subAttempts;
  final int? rating;
  final String? note;

  factory SparringRound.fromJson(Map<String, dynamic> json) => SparringRound(
    id: json['id'] as String,
    version: json['version'] as int,
    roundNo: json['round_no'] as int,
    strikesLanded: json['strikes_landed'] as int,
    strikesAbsorbed: json['strikes_absorbed'] as int,
    takedownsLanded: json['takedowns_landed'] as int,
    takedownsConceded: json['takedowns_conceded'] as int,
    subAttempts: json['sub_attempts'] as int,
    rating: json['rating'] as int?,
    note: json['note'] as String?,
  );

  /// Sayaçlar, puan ve not (raunt numarası ve sparring değişmez).
  Map<String, dynamic> toStats() => {
    'strikes_landed': strikesLanded,
    'strikes_absorbed': strikesAbsorbed,
    'takedowns_landed': takedownsLanded,
    'takedowns_conceded': takedownsConceded,
    'sub_attempts': subAttempts,
    'rating': rating,
    'note': note,
  };
}

/// Bir sparring kaydı, rauntlarıyla.
class SparringSession {
  const SparringSession({
    required this.id,
    required this.version,
    required this.fighterId,
    required this.date,
    required this.partnerName,
    required this.intensity,
    this.campId,
    this.note,
    this.rounds = const [],
  });

  final String id;
  final int version;
  final String fighterId;
  final DateTime date;
  final String partnerName;
  final String intensity;
  final String? campId;
  final String? note;

  /// Raunt numarasına göre sıralı.
  final List<SparringRound> rounds;

  /// Sparring günü henüz gelmedi: raunt girilemez (BR-17).
  bool isUpcoming(DateTime now) =>
      date.isAfter(DateTime(now.year, now.month, now.day));

  factory SparringSession.fromJson(Map<String, dynamic> json) =>
      SparringSession(
        id: json['id'] as String,
        version: json['version'] as int,
        fighterId: json['fighter_id'] as String,
        date: DateTime.parse(json['session_date'] as String),
        partnerName: json['partner_name'] as String,
        intensity: json['intensity'] as String,
        campId: json['camp_id'] as String?,
        note: json['note'] as String?,
        rounds: [
          for (final row in (json['sparring_rounds'] as List<dynamic>? ?? []))
            SparringRound.fromJson(row as Map<String, dynamic>),
        ]..sort((a, b) => a.roundNo.compareTo(b.roundNo)),
      );
}

/// Formda girilen alanlar.
class SparringPlan {
  const SparringPlan({
    required this.teamId,
    required this.fighterId,
    required this.date,
    required this.partnerName,
    required this.intensity,
    this.note,
  });

  final String teamId;
  final String fighterId;
  final DateTime date;
  final String partnerName;
  final String intensity;
  final String? note;

  Map<String, dynamic> toChanges() => {
    'session_date': isoDate(date),
    'partner_name': partnerName,
    'intensity': intensity,
    'note': note,
  };

  Map<String, dynamic> toInsert(String? campId) => {
    ...toChanges(),
    'team_id': teamId,
    'fighter_id': fighterId,
    'camp_id': campId,
  };
}

const restrictionLabels = {
  noSparring: 'Sparring Yasak',
  lightContact: 'Hafif Temas',
};

/// Kısıtlama açıklamasının en çok uzunluğu (veritabanı kuralı).
const restrictionNoteLimit = 140;

/// Sakatlık bayrağı (`training_restrictions`): tıbbi detay içermez. S28'de
/// açılır ve kapatılır; sparring formu ve dövüşçü ana sayfası okur.
class Restriction {
  const Restriction({
    this.id = '',
    this.fighterId = '',
    required this.level,
    required this.startsOn,
    this.endsOn,
    this.publicNote,
  });

  final String id;
  final String fighterId;
  final String level;
  final DateTime startsOn;
  final DateTime? endsOn;
  final String? publicNote;

  factory Restriction.fromJson(Map<String, dynamic> json) {
    final ends = json['ends_on'] as String?;
    return Restriction(
      id: json['id'] as String? ?? '',
      fighterId: json['fighter_id'] as String? ?? '',
      level: json['level'] as String,
      startsOn: DateTime.parse(json['starts_on'] as String),
      endsOn: ends == null ? null : DateTime.parse(ends),
      publicNote: json['public_note'] as String?,
    );
  }

  /// Bitiş günü [day] gününden önce mi? (Başlamamış bayrak bitmiş sayılmaz.)
  bool endedBy(DateTime day) =>
      endsOn != null && isoDate(endsOn!).compareTo(isoDate(day)) < 0;

  /// Bayrağın süresi [from]–[to] günleriyle kesişiyor mu (uçlar dahil)?
  bool overlaps(DateTime from, DateTime to) =>
      isoDate(startsOn).compareTo(isoDate(to)) <= 0 && !endedBy(from);

  /// Bayrak o gün geçerli mi? Başlangıç ve bitiş günleri dahil
  /// (veritabanındaki `guard_sparring` ile aynı).
  bool activeOn(DateTime day) {
    final d = isoDate(day);
    return d.compareTo(isoDate(startsOn)) >= 0 &&
        (endsOn == null || d.compareTo(isoDate(endsOn!)) <= 0);
  }
}

/// O gün geçerli en ağır bayrak: "Sparring Yasak" varsa o, yoksa "Hafif
/// Temas", hiç yoksa `null`.
Restriction? restrictionOn(List<Restriction> list, DateTime day) {
  final active = list.where((r) => r.activeOn(day));
  return active.where((r) => r.level == noSparring).firstOrNull ??
      active.firstOrNull;
}

/// Sparring farkı = vurulan − yenilen (tüm rauntlar).
int strikeDiff(Iterable<SparringRound> rounds) =>
    rounds.fold(0, (sum, r) => sum + r.strikesLanded - r.strikesAbsorbed);

/// "+5", "-3", "0".
String signed(int value) => value > 0 ? '+$value' : '$value';

/// Sıradaki raunt numarası (1'den başlar).
int nextRoundNo(Iterable<SparringRound> rounds) =>
    rounds.fold(0, (max, r) => r.roundNo > max ? r.roundNo : max) + 1;

/// En çok raunt sayısı (veritabanı kuralı).
const maxRounds = 20;
