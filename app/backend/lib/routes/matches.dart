import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../data/db.dart';
import '../services/auth_service.dart';

class MatchRoutes {
  final Database db;
  final AuthService auth = AuthService();
  late final Router router;

  MatchRoutes(this.db) {
    router = Router()
      ..post('/', _withAuth(_create))
      ..get('/', _withAuth(_list))
      ..post('/<id|[0-9]+>/join', _withAuth(_join))
      ..post('/<id|[0-9]+>/result', _withAuth(_result))
      ..post('/<id|[0-9]+>/rate', _withAuth(_rate));
  }

  Handler _withAuth(Future<Response> Function(Request, int) handler) {
    return (Request req) async {
      final uid = _userIdFromHeader(req);
      if (uid == null) {
        return Response(401, body: jsonEncode({'error': 'unauthorized'}), headers: {'content-type': 'application/json'});
      }
      return handler(req, uid);
    };
  }

  int? _userIdFromHeader(Request req) {
    final authz = req.headers['authorization'] ?? req.headers['Authorization'];
    if (authz == null || !authz.startsWith('Bearer ')) return null;
    final token = authz.substring(7);
    final jwt = auth.verify(token);
    if (jwt == null) return null;
    final payload = jwt.payload as Map<String, dynamic>;
    final uid = payload['uid'];
    if (uid is int) return uid;
    if (uid is String) return int.tryParse(uid);
    return null;
  }

  Future<Response> _create(Request req, int uid) async {
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final placeType = data['placeType'] as String?; // bar | privada
    final placeName = data['placeName'] as String?;
    final dateTime = data['dateTime'] as String?; // ISO
    final matchType = data['matchType'] as String?; // amistosa | puntuable
    final capacity = (data['capacity'] as int?) ?? 4;
    if (placeType == null || dateTime == null || matchType == null) {
      return Response(400, body: jsonEncode({'error': 'invalid_input'}), headers: {'content-type': 'application/json'});
    }
    final id = db.insert(
      'INSERT INTO matches (place_type, place_name, date_time, match_type, created_by, capacity, created_at) VALUES (?, ?, ?, ?, ?, ?, datetime("now"))',
      [placeType, placeName, dateTime, matchType, uid, capacity],
    );
    // Creador se une por defecto
    db.execute('INSERT OR IGNORE INTO match_players (match_id, user_id, joined_at) VALUES (?, ?, datetime("now"))', [id, uid]);
    return Response.ok(jsonEncode({'id': id}), headers: {'content-type': 'application/json'});
  }

  Future<Response> _list(Request req, int uid) async {
    final available = req.url.queryParameters['available'] == 'true';
    final rows = db.select('''
      SELECT m.*, (
        SELECT COUNT(*) FROM match_players mp WHERE mp.match_id = m.id
      ) AS players
      FROM matches m
      ORDER BY datetime(m.date_time) ASC
    ''');
    final list = rows.map((r) => {
          'id': r['id'],
          'place_type': r['place_type'],
          'place_name': r['place_name'],
          'date_time': r['date_time'],
          'match_type': r['match_type'],
          'created_by': r['created_by'],
          'capacity': r['capacity'],
          'winner': r['winner'],
          'created_at': r['created_at'],
          'players': r['players'],
        }).where((m) {
      if (!available) return true;
      final players = (m['players'] as int?) ?? 0;
      final capacity = m['capacity'] as int? ?? 4;
      final hasSpace = players < capacity;
      final notPast = DateTime.tryParse(m['date_time'] as String? ?? '')?.isAfter(DateTime.now().subtract(const Duration(minutes: 1))) ?? true;
      return hasSpace && notPast;
    }).toList();
    return Response.ok(jsonEncode({'matches': list}), headers: {'content-type': 'application/json'});
  }

  Future<Response> _join(Request req, int uid) async {
    final id = int.parse(req.params['id']!);
    // comprobar plazas
    final r = db.select('SELECT capacity FROM matches WHERE id = ?', [id]);
    if (r.isEmpty) return Response.notFound(jsonEncode({'error': 'not_found'}), headers: {'content-type': 'application/json'});
    final capacity = r.first['capacity'] as int;
    final c = db.select('SELECT COUNT(*) AS c FROM match_players WHERE match_id = ?', [id]).first['c'] as int;
    if (c >= capacity) {
      return Response(400, body: jsonEncode({'error': 'full'}), headers: {'content-type': 'application/json'});
    }
    db.execute('INSERT OR IGNORE INTO match_players (match_id, user_id, joined_at) VALUES (?, ?, datetime("now"))', [id, uid]);
    return Response.ok(jsonEncode({'status': 'ok'}), headers: {'content-type': 'application/json'});
  }

  Future<Response> _result(Request req, int uid) async {
    final id = int.parse(req.params['id']!);
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final winner = data['winner'] as String?; // A | B
    if (winner != 'A' && winner != 'B') {
      return Response(400, body: jsonEncode({'error': 'invalid_winner'}), headers: {'content-type': 'application/json'});
    }
    db.execute('UPDATE matches SET winner = ? WHERE id = ?', [winner, id]);
    return Response.ok(jsonEncode({'status': 'ok'}), headers: {'content-type': 'application/json'});
  }

  Future<Response> _rate(Request req, int uid) async {
    final id = int.parse(req.params['id']!);
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final targetUserId = data['targetUserId'] as int?;
    final rating = data['rating'] as int?;
    final comment = data['comment'] as String?;
    if (targetUserId == null || rating == null || rating < 1 || rating > 5) {
      return Response(400, body: jsonEncode({'error': 'invalid_input'}), headers: {'content-type': 'application/json'});
    }
    // comprobar que ambos participaron
    final rows = db.select('SELECT 1 FROM match_players WHERE match_id = ? AND user_id = ?', [id, uid]);
    final rows2 = db.select('SELECT 1 FROM match_players WHERE match_id = ? AND user_id = ?', [id, targetUserId]);
    if (rows.isEmpty || rows2.isEmpty) {
      return Response(403, body: jsonEncode({'error': 'not_in_match'}), headers: {'content-type': 'application/json'});
    }
    db.insert('INSERT INTO ratings (match_id, rater_id, target_user_id, rating, comment, created_at) VALUES (?, ?, ?, ?, ?, datetime("now"))',
        [id, uid, targetUserId, rating, comment]);
    return Response.ok(jsonEncode({'status': 'ok'}), headers: {'content-type': 'application/json'});
  }
}
