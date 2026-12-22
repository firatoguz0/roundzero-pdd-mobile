import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/repositories/checkin_repository.dart';
import 'package:roundzero/repositories/health_repository.dart';
import 'package:roundzero/repositories/profile_repository.dart';
import 'package:roundzero/repositories/report_repository.dart';
import 'package:roundzero/repositories/team_repository.dart';
import 'package:roundzero/repositories/training_repository.dart';
import 'package:roundzero/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _LocalService extends SupabaseService {
  const _LocalService(this._client);

  final SupabaseClient _client;

  @override
  SupabaseClient get client => _client;
}

/// Sahte depolar sorgunun kendisini denemez; burada gerçek istek yerel bir
/// sunucuya gider ve istenen sıra kontrol edilir. Supabase paketinde yön
/// yazılmazsa sıra azalandır (SQL'in tersi).
void main() {
  final day = DateTime(2026, 12, 21);
  final cases = <String, (String, Future<void> Function(SupabaseService))>{
    'raporun haftaları eskiden yeniye': (
      'week_start.asc',
      (s) => ReportRepository(s).fetchTraining('t1', 'c1'),
    ),
    'haftanın antrenmanları saate göre': (
      'scheduled_at.asc',
      (s) => TrainingRepository(s).fetchWeek('t1', day),
    ),
    'günlük durum eskiden yeniye': (
      'checkin_date.asc',
      (s) => CheckinRepository(s).fetchRange('t1', 'u1', day, day),
    ),
    'sakatlık güncellemeleri eskiden yeniye': (
      'created_at.asc',
      (s) => HealthRepository(s).fetchUpdates('i1'),
    ),
    'sakatlık bölgeleri listedeki sırasıyla': (
      'id.asc',
      (s) => HealthRepository(s).fetchCategories(),
    ),
    'sikletler hafiften ağıra': (
      'limit_kg.asc',
      (s) => ProfileRepository(s).fetchWeightClasses(),
    ),
    'takımlarım en eski katılımdan': (
      'joined_at.asc',
      (s) => TeamRepository(s).fetchMemberships('u1'),
    ),
    'üyeler en eski katılımdan': (
      'joined_at.asc',
      (s) => TeamRepository(s).fetchMembers('t1'),
    ),
  };

  for (final MapEntry(key: name, value: (order, fetch)) in cases.entries) {
    test(name, () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final orders = <String>[];
      server.listen((request) {
        // Üye listesi ayrıca bir fonksiyon çağırır; onun sırası yoktur.
        if (request.uri.queryParameters['order'] case final o?) orders.add(o);
        request.response
          ..headers.contentType = ContentType.json
          ..write('[]')
          ..close();
      });
      final client = SupabaseClient('http://127.0.0.1:${server.port}', 'test');
      addTearDown(client.dispose);

      await fetch(_LocalService(client));
      expect(orders.single, startsWith(order));
    });
  }

  test('her sorguda sıralama yönü açıkça yazılır', () {
    final missing = [
      for (final file in Directory('lib/repositories').listSync())
        if (file is File)
          for (final m in RegExp(
            r'\.order\(([^)]*)\)',
          ).allMatches(file.readAsStringSync()))
            if (!m[1]!.contains('ascending:')) '${file.path}: ${m[0]}',
    ];
    expect(missing, isEmpty);
  });
}
