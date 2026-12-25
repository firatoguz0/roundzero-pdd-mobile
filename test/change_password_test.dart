import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roundzero/core/errors/app_failure.dart';
import 'package:roundzero/repositories/auth_repository.dart';
import 'package:roundzero/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _LocalService extends SupabaseService {
  const _LocalService(this._client);

  final SupabaseClient _client;

  @override
  SupabaseClient get client => _client;
}

const _password = 'kaplan2026';
const _user = {
  'id': 'u1',
  'aud': 'authenticated',
  'email': 'a@example.test',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'created_at': '2026-12-01T00:00:00Z',
};

String _jwt() {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': 'u1', 'exp': exp})}.${part('imza')}';
}

/// Sahte depo mevcut şifre denetimini denemez; burada gerçek istekler yerel
/// bir sunucuya gider.
void main() {
  late HttpServer server;
  late SupabaseClient client;
  late AuthRepository auth;
  final updates = <Map<String, dynamic>>[];

  setUp(() async {
    updates.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final body = jsonDecode(
        await utf8.decoder.bind(request).join(),
      ) as Map<String, dynamic>;
      final Object reply;
      if (request.uri.path.endsWith('/token')) {
        final ok = body['password'] == _password;
        request.response.statusCode = ok ? 200 : 400;
        reply = ok
            ? {
                'access_token': _jwt(),
                'refresh_token': 'r',
                'token_type': 'bearer',
                'expires_in': 3600,
                'user': _user,
              }
            : {
                'code': 400,
                'error_code': 'invalid_credentials',
                'msg': 'Invalid login credentials',
              };
      } else {
        updates.add(body);
        reply = _user;
      }
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(reply));
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'anahtar',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    auth = AuthRepository(_LocalService(client));
    await auth.signIn(email: 'a@example.test', password: _password);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('mevcut şifre yanlışsa şifre değişmez, oturum açık kalır', () async {
    await expectLater(
      auth.changePassword(current: 'yanlis123', next: 'kaplan2027'),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.message,
          'message',
          'Mevcut şifre hatalı.',
        ),
      ),
    );
    expect(updates, isEmpty);
    expect(auth.currentUserId, 'u1');
  });

  test('mevcut şifre doğruysa yenisi kaydedilir', () async {
    await auth.changePassword(current: _password, next: 'kaplan2027');
    expect(updates.single['password'], 'kaplan2027');
    expect(updates.single['current_password'], _password);
    expect(auth.currentUserId, 'u1');
  });
}
