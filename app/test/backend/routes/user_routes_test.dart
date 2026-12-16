import 'package:playmus_backend/data/db.dart';
import 'package:playmus_backend/routes/users.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show sqfliteFfiInit;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../test_helpers.dart';

void main() {
  sqfliteFfiInit();
  group('UserRoutes', () {
    late Database db;
    late UserRoutes routes;
    late int userId;
    const email = 'user@test.dev';
    late String authHeader;

    setUp(() async {
      db = await createTestDatabase();
      routes = UserRoutes(db);
      userId = await createTestUser(db, email: email, profile: const {
        'photo_url': 'http://img',
        'nombre': 'Player One',
        'ciudad': 'Madrid',
        'telefono': '123456789'
      });
      authHeader = bearerForUser(userId, email: email);
    });

    Request authed(String method, String path, {Map<String, dynamic>? body}) {
      if (body != null) {
        return jsonRequest(method, path, body,
            headers: {'Authorization': authHeader});
      }
      return Request(method, Uri.parse('http://localhost$path'),
          headers: {'Authorization': authHeader});
    }

    test('me returns cached payload with profile', () async {
      final response = await routes.router(authed('GET', '/me'));
      expect(response.statusCode, 200);
      final body = await decodeJson<Map<String, dynamic>>(response);
      expect(body['user']['id'], userId);
      expect(body['profile']['nombre'], 'Player One');
    });

    test('update me upserts profile and refreshes cache', () async {
      final response = await routes.router(authed('PUT', '/me', body: {
        'nombre': 'Otro',
        'ciudad': 'Barcelona',
      }));
      expect(response.statusCode, 200);
      final body = await decodeJson<Map<String, dynamic>>(response);
      expect(body['profile']['nombre'], 'Otro');
      final stored = db.select(
          'SELECT nombre, ciudad FROM profiles WHERE user_id = ?',
          [userId]).first;
      expect(stored['ciudad'], 'Barcelona');
    });

    test('change password validates current credentials', () async {
      final bad = await routes.router(authed('POST', '/me/change-password',
          body: {'currentPassword': 'wrong', 'newPassword': 'NewPass123'}));
      expect(bad.statusCode, 400);
      final badBody = await decodeJson<Map<String, dynamic>>(bad);
      expect(badBody['error'], isNotEmpty);

      final ok = await routes.router(authed('POST', '/me/change-password',
          body: {
            'currentPassword': 'Secret123!',
            'newPassword': 'NewPass123'
          }));
      expect(ok.statusCode, 200);
      final row = db.select(
          'SELECT password_hash, password_salt FROM users WHERE id = ?',
          [userId]).first;
      expect(
          db.verifyPassword('NewPass123', row['password_salt'] as String,
              row['password_hash'] as String),
          isTrue);
    });

    test('follow/unfollow endpoints manage relationships and listings',
        () async {
      final targetId = await createTestUser(db, email: 'friend@test.dev');
      final follow = await routes.router(authed('POST', '/$targetId/follow'));
      expect(follow.statusCode, 200);
      final rows = db.select(
          'SELECT * FROM followers WHERE follower_id = ? AND followee_id = ?',
          [userId, targetId]);
      expect(rows, isNotEmpty);

      final followingResp = await routes.router(authed('GET', '/me/following'));
      final list = await decodeJson<Map<String, dynamic>>(followingResp);
      expect((list['following'] as List).length, 1);

      final unfollow =
          await routes.router(authed('POST', '/$targetId/unfollow'));
      expect(unfollow.statusCode, 200);
      final remaining = db.select(
          'SELECT * FROM followers WHERE follower_id = ? AND followee_id = ?',
          [userId, targetId]);
      expect(remaining, isEmpty);
    });
  });
}
