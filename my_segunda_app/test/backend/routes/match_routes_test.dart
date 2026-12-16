import 'package:playmus_backend/data/db.dart';
import 'package:playmus_backend/routes/matches.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show sqfliteFfiInit;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../test_helpers.dart';

void main() {
  sqfliteFfiInit();
  group('MatchRoutes', () {
    late Database db;
    late MatchRoutes routes;
    late int creatorId;
    const creatorEmail = 'creator@test.dev';
    late String creatorAuth;

    setUp(() async {
      db = await createTestDatabase();
      routes = MatchRoutes(db);
      creatorId = await createTestUser(db, email: creatorEmail);
      creatorAuth = bearerForUser(creatorId, email: creatorEmail);
    });

    test('create inserts match and auto joins creator', () async {
      final response = await routes.router(jsonRequest('POST', '/', {
        'placeType': 'bar',
        'placeName': 'Casa Paco',
        'dateTime':
            DateTime.now().add(const Duration(hours: 2)).toIso8601String(),
        'matchType': 'amistosa',
        'capacity': 4,
      }, headers: {
        'Authorization': creatorAuth
      }));
      expect(response.statusCode, 200);
      final body = await decodeJson<Map<String, dynamic>>(response);
      final matchId = body['id'] as int;
      final matchRow =
          db.select('SELECT * FROM matches WHERE id = ?', [matchId]).first;
      expect(matchRow['place_name'], 'Casa Paco');
      final players = db.select(
          'SELECT COUNT(*) AS c FROM match_players WHERE match_id = ?',
          [matchId]).first['c'] as int;
      expect(players, 1);
    });

    test('list with available filter screens past or full matches', () async {
      final futureMatch = createTestMatch(db,
          creatorId: creatorId,
          capacity: 4,
          dateTime: DateTime.now().add(const Duration(hours: 3)));
      final fullMatch = createTestMatch(db,
          creatorId: creatorId,
          capacity: 1,
          dateTime: DateTime.now().add(const Duration(hours: 3)));
      addPlayerToMatch(db, matchId: fullMatch, userId: creatorId);
      final pastMatch = createTestMatch(db,
          creatorId: creatorId,
          capacity: 4,
          dateTime: DateTime.now().subtract(const Duration(hours: 2)));
      final request = Request(
          'GET', Uri.parse('http://localhost/?available=true'),
          headers: {'Authorization': creatorAuth});
      final response = await routes.router(request);
      expect(response.statusCode, 200);
      final body = await decodeJson<Map<String, dynamic>>(response);
      final matches = (body['matches'] as List).cast<Map<String, dynamic>>();
      final ids = matches.map((m) => m['id']).toSet();
      expect(ids.contains(futureMatch), isTrue);
      expect(ids.contains(fullMatch), isFalse);
      expect(ids.contains(pastMatch), isFalse);
    });

    test('join enforces capacity limits', () async {
      final matchId = createTestMatch(db, creatorId: creatorId, capacity: 1);
      addPlayerToMatch(db, matchId: matchId, userId: creatorId);
      final otherId = await createTestUser(db, email: 'guest@test.dev');
      final otherAuth = bearerForUser(otherId, email: 'guest@test.dev');
      final response = await routes.router(Request(
        'POST',
        Uri.parse('http://localhost/$matchId/join'),
        headers: {'Authorization': otherAuth},
      ));
      expect(response.statusCode, 400);
      final body = await decodeJson<Map<String, dynamic>>(response);
      expect(body['error'], 'full');
    });

    test('result updates winner field', () async {
      final matchId = createTestMatch(db, creatorId: creatorId);
      final response = await routes.router(jsonRequest(
          'POST', '/$matchId/result', {'winner': 'A'},
          headers: {'Authorization': creatorAuth}));
      expect(response.statusCode, 200);
      final row =
          db.select('SELECT winner FROM matches WHERE id = ?', [matchId]).first;
      expect(row['winner'], 'A');
    });

    test('rate validates participants before inserting rating', () async {
      final matchId = createTestMatch(db, creatorId: creatorId);
      final raterId = creatorId;
      final targetId = await createTestUser(db, email: 'mate@test.dev');
      addPlayerToMatch(db, matchId: matchId, userId: raterId);
      addPlayerToMatch(db, matchId: matchId, userId: targetId);
      final response = await routes.router(jsonRequest(
          'POST', '/$matchId/rate', {
        'targetUserId': targetId,
        'rating': 5,
        'comment': 'Excelente'
      }, headers: {
        'Authorization': bearerForUser(raterId, email: creatorEmail)
      }));
      expect(response.statusCode, 200);
      final ratingRow = db.select(
          'SELECT rating, comment FROM ratings WHERE match_id = ?',
          [matchId]).first;
      expect(ratingRow['rating'], 5);
      expect(ratingRow['comment'], 'Excelente');

      final outsiderId = await createTestUser(db, email: 'outsider@test.dev');
      final outsiderAuth =
          bearerForUser(outsiderId, email: 'outsider@test.dev');
      final denied = await routes.router(jsonRequest(
          'POST', '/$matchId/rate', {'targetUserId': targetId, 'rating': 5},
          headers: {'Authorization': outsiderAuth}));
      expect(denied.statusCode, 403);
      final deniedBody = await decodeJson<Map<String, dynamic>>(denied);
      expect(deniedBody['error'], 'not_in_match');
    });
  });
}
