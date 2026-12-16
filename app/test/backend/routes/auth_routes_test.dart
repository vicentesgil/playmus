import 'package:playmus_backend/data/db.dart';
import 'package:playmus_backend/routes/auth.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show sqfliteFfiInit;
import 'package:playmus_backend/services/auth_service.dart';
import 'package:playmus_backend/services/email_service.dart';
import 'package:test/test.dart';

import '../test_helpers.dart';

void main() {
  sqfliteFfiInit();
  group('AuthRoutes', () {
    late Database db;
    late AuthRoutes routes;
    late AuthService authService;
    late RecordingEmailService emailService;

    setUp(() async {
      db = await createTestDatabase();
      authService = AuthService('test_secret');
      emailService = RecordingEmailService();
      routes = AuthRoutes(
        db,
        authService: authService,
        emailService: emailService,
      );
    });

    test('register creates a user and returns jwt', () async {
      final request = jsonRequest('POST', '/register', {
        'email': 'new@test.dev',
        'password': 'Secret123!',
        'role': 'Organizador',
      });
      final response = await routes.router(request);
      expect(response.statusCode, 200);
      final body = await decodeJson<Map<String, dynamic>>(response);
      expect(body['token'], isNotEmpty);
      expect(body['user']['email'], 'new@test.dev');
      expect(body['user']['role'], 'Organizador');

      final count = db.select('SELECT COUNT(*) as c FROM users WHERE email = ?',
          ['new@test.dev']).first['c'] as int;
      expect(count, 1);
    });

    test('register rejects duplicated emails', () async {
      final payload = {'email': 'dup@test.dev', 'password': 'Secret123!'};
      final first =
          await routes.router(jsonRequest('POST', '/register', payload));
      expect(first.statusCode, 200);
      final dup =
          await routes.router(jsonRequest('POST', '/register', payload));
      expect(dup.statusCode, 400);
      final body = await decodeJson<Map<String, dynamic>>(dup);
      expect(body['error'], 'email_exists');
    });

    test('login validates credentials', () async {
      final userId = await createTestUser(db,
          email: 'login@test.dev', password: 'Secret123!');
      final ok = await routes.router(jsonRequest('POST', '/login',
          {'email': 'login@test.dev', 'password': 'Secret123!'}));
      expect(ok.statusCode, 200);
      final okBody = await decodeJson<Map<String, dynamic>>(ok);
      expect(okBody['user']['id'], userId);

      final fail = await routes.router(jsonRequest('POST', '/login',
          {'email': 'login@test.dev', 'password': 'nope123'}));
      expect(fail.statusCode, 401);
      final failBody = await decodeJson<Map<String, dynamic>>(fail);
      expect(failBody['error'], 'invalid_credentials');
    });

    test('forgot generates a new password and emails it', () async {
      await createTestUser(db, email: 'recover@test.dev', password: 'Old123!');
      final response = await routes.router(
          jsonRequest('POST', '/forgot', {'email': 'recover@test.dev'}));
      expect(response.statusCode, 200);
      expect(emailService.lastRecipient, 'recover@test.dev');
      expect(emailService.lastPassword, isNotNull);
      expect(emailService.lastPassword!.length, 12);

      final row = db.select(
          'SELECT password_hash, password_salt FROM users WHERE email = ?',
          ['recover@test.dev']).first;
      final valid = db.verifyPassword(
        emailService.lastPassword!,
        row['password_salt'] as String,
        row['password_hash'] as String,
      );
      expect(valid, isTrue);
    });

    test('forgot returns 500 when email sending fails', () async {
      emailService.shouldFail = true;
      await createTestUser(db, email: 'boom@test.dev');
      final response = await routes
          .router(jsonRequest('POST', '/forgot', {'email': 'boom@test.dev'}));
      expect(response.statusCode, 500);
      final body = await decodeJson<Map<String, dynamic>>(response);
      expect(body['error'], 'email_failed');
    });
  });
}

class RecordingEmailService implements EmailService {
  String? lastPassword;
  String? lastRecipient;
  bool shouldFail = false;

  @override
  Future<void> sendNewPassword(
      {required String to, required String password}) async {
    if (shouldFail) {
      throw Exception('smtp down');
    }
    lastRecipient = to;
    lastPassword = password;
  }
}
