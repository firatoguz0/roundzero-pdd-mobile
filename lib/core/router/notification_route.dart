/// Bildirim türüne göre açılacak adres (docs/modules/notification.md, bölüm 5).
///
/// [targetId] türe göre değişir: kamp, antrenman veya sakatlık kimliği; kilo
/// uyarısında kamp, analizde maç kimliği. Bilinmeyen tür için `null`.
String? notificationRoute(String type, String targetId) => switch (type) {
  'team' => '/team',
  'camp' => '/camps/$targetId',
  'training' => '/training/$targetId',
  'weight' => '/camps/$targetId/weight',
  'pain' => '/health',
  'injury' => '/health/injuries/$targetId',
  'restriction' => '/health/restrictions',
  'analysis' => '/fights/$targetId/analysis',
  _ => null,
};

/// Alt menünün dışındaki ekranlar listenin üstüne açılır (geri tuşu S09'a
/// döner). Diğerleri ilgili sekmeye gider; orada geri tuşu üst listeye çıkar.
bool opensOnTop(String route) =>
    route == '/health/restrictions' || route.startsWith('/fights/');
