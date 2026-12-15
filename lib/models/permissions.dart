/// Aktif takımdaki rolün izinleri (`role_permissions` + `permissions`).
///
/// Yalnız ekranda buton göstermek veya gizlemek içindir. Gerçek kontrolü
/// veritabanı (RLS) yapar; bu sınıf güvenlik sayılmaz.
class Permissions {
  const Permissions(this._granted);

  const Permissions.none() : _granted = const {};

  final Set<String> _granted;

  /// `can('weight', 'create')`
  bool can(String module, String action) =>
      _granted.contains('$module:$action');

  /// `role_permissions` sorgusunun satırlarından üretir:
  /// `{permissions: {module: 'weight', action: 'read'}}`
  factory Permissions.fromRows(List<Map<String, dynamic>> rows) {
    final granted = <String>{};
    for (final row in rows) {
      final permission = row['permissions'] as Map<String, dynamic>?;
      if (permission == null) continue;
      granted.add('${permission['module']}:${permission['action']}');
    }
    return Permissions(granted);
  }
}
