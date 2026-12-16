import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:playmus_backend/data/db.dart';
import 'package:playmus_backend/services/auth_service.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

Future<Database> createTestDatabase() async {
  final dir = await Directory.systemTemp.createTemp('playmus_db_test');
  final db = Database(p.join(dir.path, 'test.db'));
  await db.init();
  addTearDown(() async {
    db.close();
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });
  return db;
}

Future<int> createTestUser(
  Database db, {
  required String email,
  String password = 'Secret123!',
  String role = 'Jugador',
  Map<String, Object?> profile = const {},
}) async {
  final salt = db.generateSalt();
  final hash = db.hashPassword(password, salt);
  final id = db.insert(
    'INSERT INTO users (email, password_hash, password_salt, role, created_at) VALUES (?, ?, ?, ?, datetime("now"))',
    [email.toLowerCase(), hash, salt, role],
  );
  if (profile.isNotEmpty) {
    db.execute(
      'INSERT INTO profiles (user_id, photo_url, nombre, ciudad, telefono) VALUES (?, ?, ?, ?, ?)',
      [
        id,
        profile['photo_url'],
        profile['nombre'],
        profile['ciudad'],
        profile['telefono'],
      ],
    );
  }
  return id;
}

int createTestMatch(
  Database db, {
  required int creatorId,
  String placeType = 'bar',
  String? placeName,
  String matchType = 'amistosa',
  DateTime? dateTime,
  int capacity = 4,
}) {
  final dt = (dateTime ?? DateTime.now().add(const Duration(hours: 1)))
      .toUtc()
      .toIso8601String();
  return db.insert(
    'INSERT INTO matches (place_type, place_name, date_time, match_type, created_by, capacity, created_at) VALUES (?, ?, ?, ?, ?, ?, datetime("now"))',
    [placeType, placeName, dt, matchType, creatorId, capacity],
  );
}

void addPlayerToMatch(Database db, {required int matchId, required int userId, String? team}) {
  db.execute(
    'INSERT OR IGNORE INTO match_players (match_id, user_id, team, joined_at) VALUES (?, ?, ?, datetime("now"))',
    [matchId, userId, team],
  );
}

void addFollower(Database db, {required int followerId, required int followeeId}) {
  db.execute(
    'INSERT OR IGNORE INTO followers (follower_id, followee_id, created_at) VALUES (?, ?, datetime("now"))',
    [followerId, followeeId],
  );
}

String bearerForUser(int userId, {required String email, String secret = 'dev_secret_playmus'}) {
  final token = AuthService(secret).signToken(userId, email);
  return 'Bearer $token';
}

Request jsonRequest(
  String method,
  String path,
  Map<String, dynamic> body, {
  Map<String, String>? headers,
}) {
  final uri = Uri.parse('http://localhost$path');
  final allHeaders = {
    'content-type': 'application/json',
    if (headers != null) ...headers,
  };
  return Request(method, uri, body: jsonEncode(body), headers: allHeaders);
}

Future<String> responseBody(Response response) async {
  final buffer = BytesBuilder();
  await for (final chunk in response.read()) {
    buffer.add(chunk);
  }
  return utf8.decode(buffer.takeBytes());
}

Future<T> decodeJson<T>(Response response) async {
  final body = await responseBody(response);
  return jsonDecode(body) as T;
}
