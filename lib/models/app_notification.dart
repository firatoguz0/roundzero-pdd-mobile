/// Uygulama içi bildirim (`notifications`). Flutter'ın `Notification` sınıfıyla
/// karışmasın diye bu ad kullanılır.
///
/// Satırları yalnız veritabanı tetikleyicileri üretir; uygulama yalnız okur ve
/// `read_at` yazar.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.createdAt,
    this.teamId,
    this.body,
    this.relatedId,
    this.readAt,
  });

  final String id;
  final String userId;
  final String? teamId;

  /// `team`, `camp`, `training`, `weight`, `pain`, `injury`, `restriction`,
  /// `analysis`.
  final String type;
  final String title;
  final String? body;

  /// Bildirimi doğuran kaydın kimliği (ör. antrenman, sakatlık).
  final String? relatedId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  AppNotification markedRead(DateTime at) => AppNotification(
    id: id,
    userId: userId,
    teamId: teamId,
    type: type,
    title: title,
    body: body,
    relatedId: relatedId,
    readAt: at,
    createdAt: createdAt,
  );

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        teamId: json['team_id'] as String?,
        type: json['type'] as String,
        title: json['title'] as String,
        body: json['body'] as String?,
        relatedId: json['related_id'] as String?,
        readAt: json['read_at'] == null
            ? null
            : DateTime.parse(json['read_at'] as String).toLocal(),
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}
