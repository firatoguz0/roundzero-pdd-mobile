import 'package:intl/intl.dart';

import '../core/constants/team_role.dart';

/// Ağrı bildirimini Fizyo ve Baş Antrenör inceler. Yalnız arayüz içindir;
/// asıl kontrol RLS'tedir.
bool canReviewPain(TeamRole role) =>
    role == TeamRole.headCoach || role == TeamRole.physio;

/// Sakatlık ve ağrı bölgesi (`injury_categories`).
class InjuryCategory {
  const InjuryCategory({required this.id, required this.name});

  final int id;
  final String name;

  factory InjuryCategory.fromJson(Map<String, dynamic> json) =>
      InjuryCategory(id: json['id'] as int, name: json['name'] as String);
}

/// Dövüşçünün ağrı bildirimi (`pain_reports`).
class PainReport {
  const PainReport({
    required this.id,
    required this.fighterId,
    required this.categoryName,
    required this.painLevel,
    required this.isNew,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String fighterId;
  final String categoryName;
  final int painLevel;
  final String? note;

  /// `status = 'new'`; "İncelendi" ile `reviewed` olur.
  final bool isNew;
  final DateTime createdAt;

  /// `pain_reports` + `injury_categories(name)` satırı.
  factory PainReport.fromJson(Map<String, dynamic> json) => PainReport(
    id: json['id'] as String,
    fighterId: json['fighter_id'] as String,
    categoryName:
        (json['injury_categories'] as Map<String, dynamic>?)?['name']
            as String? ??
        'Bölge',
    painLevel: json['pain_level'] as int,
    note: json['note'] as String?,
    isNew: json['status'] == 'new',
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );
}

/// Ağrı şiddeti sınırları (BR-06).
const minPain = 1;
const maxPain = 10;

/// Sakatlığı yalnız Fizyo açar ve günceller (tıbbi kayıt); Baş Antrenör okur.
/// Yalnız arayüz içindir; asıl kontrol RLS'tedir (`0014`).
bool canWriteInjury(TeamRole role) => role == TeamRole.physio;

/// Kısıtlama bayrağını Fizyo ve Baş Antrenör koyar ve kapatır; herkes görür.
/// Yalnız arayüz içindir; asıl kontrol RLS'tedir.
bool canWriteRestriction(TeamRole role) =>
    role == TeamRole.headCoach || role == TeamRole.physio;

/// Sakatlık durumları (`injuries.status`, `injury_updates.status`).
const injuryActive = 'active';
const injuryRecovering = 'recovering';
const injuryHealed = 'healed';
const injuryStatusLabels = {
  injuryActive: 'Aktif',
  injuryRecovering: 'İyileşiyor',
  injuryHealed: 'İyileşti',
};

/// Sakatlık şiddeti sınırları (BR-06).
const minSeverity = 1;
const maxSeverity = 5;

/// Sakatlık kaydı (`injuries`). Teşhis notu yalnız sağlık ekibine ve
/// dövüşçüye görünür; Branş Antrenörü bu tabloyu hiç okuyamaz.
class Injury {
  const Injury({
    required this.id,
    required this.fighterId,
    required this.categoryName,
    required this.severity,
    required this.status,
    required this.occurredOn,
    this.diagnosisNote,
  });

  final String id;
  final String fighterId;
  final String categoryName;
  final int severity;
  final String status;
  final DateTime occurredOn;
  final String? diagnosisNote;

  bool get isHealed => status == injuryHealed;

  /// `injuries` + `injury_categories(name)` satırı.
  factory Injury.fromJson(Map<String, dynamic> json) => Injury(
    id: json['id'] as String,
    fighterId: json['fighter_id'] as String,
    categoryName:
        (json['injury_categories'] as Map<String, dynamic>?)?['name']
            as String? ??
        'Bölge',
    severity: json['severity'] as int,
    status: json['status'] as String,
    occurredOn: DateTime.parse(json['occurred_on'] as String),
    diagnosisNote: json['diagnosis_note'] as String?,
  );
}

/// Rehabilitasyon güncellemesi (`injury_updates`).
class InjuryUpdate {
  const InjuryUpdate({
    required this.id,
    required this.status,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String status;
  final String note;
  final DateTime createdAt;

  factory InjuryUpdate.fromJson(Map<String, dynamic> json) => InjuryUpdate(
    id: json['id'] as String,
    status: json['status'] as String,
    note: json['note'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );
}

/// Ekranda gösterilen tarih ve saat.
String formatPainTime(DateTime time) =>
    DateFormat('dd.MM.yyyy HH:mm').format(time);
