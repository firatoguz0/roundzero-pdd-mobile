import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/repositories/report_repository.dart';
import 'package:roundzero/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _LocalService extends SupabaseService {
  const _LocalService(this._client);

  final SupabaseClient _client;

  @override
  SupabaseClient get client => _client;
}

/// Sahte depolar sorgunun kendisini denemez; burada gerçek istek yerel bir
/// sunucuya gider ve istenen sıra kontrol edilir.
void main() {
  test('haftalık özet sunucudan eskiden yeniye istenir', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final orders = <String?>[];
    server.listen((request) {
      orders.add(request.uri.queryParameters['order']);
      request.response
        ..headers.contentType = ContentType.json
        ..write('[]')
        ..close();
    });
    final client = SupabaseClient('http://127.0.0.1:${server.port}', 'test');
    addTearDown(client.dispose);

    await ReportRepository(_LocalService(client)).fetchTraining('t1', 'c1');
    expect(orders.single, startsWith('week_start.asc'));
  });
}
