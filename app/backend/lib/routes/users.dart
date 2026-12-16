import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../data/db.dart';
import '../services/auth_service.dart';

class UserRoutes {
  final Database db;
  final AuthService auth = AuthService();
  late final Router router;
  final Map<int, Map<String, dynamic>> _profileCache = {};

  UserRoutes(this.db) {
    router = Router()
      ..get('/me', _withAuth(_me))
      ..put('/me', _withAuth(_updateMe))
      ..post('/me/change-password', _withAuth(_changePassword))
      ..post('/<id|[0-9]+>/follow', _withAuth(_follow))
      ..post('/<id|[0-9]+>/unfollow', _withAuth(_unfollow))
      ..get('/me/followers', _withAuth(_followers))
      ..get('/me/following', _withAuth(_following));
  }

  Handler _withAuth(Future<Response> Function(Request, int) handler) {
    return (Request req) async {
      final uid = _userIdFromHeader(req);
      if (uid == null) {
        return Response(401,
            body: jsonEncode({'error': 'unauthorized'}),
            headers: {'content-type': 'application/json'});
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

  Future<Map<String, dynamic>?> _getUserPayload(int uid,
      {bool refresh = false}) async {
    if (!refresh) {
      final cached = _profileCache[uid];
      if (cached != null) {
        return _deepCopyPayload(cached);
      }
    }
    final userRows =
        db.select('SELECT id, email, role FROM users WHERE id = ?', [uid]);
    if (userRows.isEmpty) {
      return null;
    }
    final userRow = userRows.first;
    final user = {
      'id': userRow['id'],
      'email': userRow['email'],
      'role': userRow['role'],
    };
    final profileRow = db
        .select('SELECT * FROM profiles WHERE user_id = ?', [uid]).firstOrNull;
    Map<String, dynamic>? profile;
    if (profileRow != null) {
      profile = {
        'user_id': profileRow['user_id'],
        'photo_url': profileRow['photo_url'],
        'nombre': profileRow['nombre'],
        'ciudad': profileRow['ciudad'],
        'telefono': profileRow['telefono'],
      };
    }
    final payload = <String, dynamic>{'user': user};
    if (profile != null) {
      payload['profile'] = profile;
    }
    _profileCache[uid] = _deepCopyPayload(payload);
    return _deepCopyPayload(payload);
  }

  void _cacheProfile(int uid, Map<String, dynamic> payload) {
    _profileCache[uid] = _deepCopyPayload(payload);
  }

  Map<String, dynamic> _deepCopyPayload(Map<String, dynamic> original) {
    final copy = <String, dynamic>{};
    original.forEach((key, value) {
      if (value is Map) {
        copy[key] = Map<String, dynamic>.from(
            value.map((k, v) => MapEntry(k.toString(), v)));
      } else {
        copy[key] = value;
      }
    });
    return copy;
  }

  Map<String, Object?> _normalizeProfileInput(Map<String, dynamic> data) {
    return {
      'photo_url': _cleanField(data['photoUrl']),
      'nombre': _cleanField(data['nombre']),
      'ciudad': _cleanField(data['ciudad']),
      'telefono': _cleanField(data['telefono']),
    };
  }

  Map<String, Object?> _normalizeProfileMap(Map<String, dynamic>? raw) {
    if (raw == null) return {};
    final normalized = <String, Object?>{};
    for (final key in const [
      'photo_url',
      'nombre',
      'ciudad',
      'telefono',
    ]) {
      normalized[key] = _cleanField(raw[key]);
    }
    return normalized;
  }

  bool _profileChanged(
    Map<String, Object?> current,
    Map<String, Object?> next,
  ) {
    final keys = {...current.keys, ...next.keys};
    for (final key in keys) {
      final a = current[key];
      final b = next[key];
      if ((a ?? '') != (b ?? '')) {
        return true;
      }
    }
    return false;
  }

  Map<String, dynamic> _profileResponseMap(
      Map<String, Object?> profile, int uid) {
    final response = <String, dynamic>{'user_id': uid};
    for (final entry in profile.entries) {
      response[entry.key] = entry.value;
    }
    return response;
  }

  String? _cleanField(Object? value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<Response> _me(Request req, int uid) async {
    final payload = await _getUserPayload(uid);
    if (payload == null) {
      return Response.notFound(jsonEncode({'error': 'not_found'}),
          headers: {'content-type': 'application/json'});
    }
    return Response.ok(jsonEncode(payload),
        headers: {'content-type': 'application/json'});
  }

  Future<Response> _updateMe(Request req, int uid) async {
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final current = await _getUserPayload(uid, refresh: true);
    if (current == null) {
      return Response.notFound(jsonEncode({'error': 'not_found'}),
          headers: {'content-type': 'application/json'});
    }
    final currentProfile =
        _normalizeProfileMap(current['profile'] as Map<String, dynamic>?);
    final nextProfile = _normalizeProfileInput(data);
    final hasExistingProfile =
        current.containsKey('profile') && current['profile'] != null;
    final hasChanges =
        !hasExistingProfile || _profileChanged(currentProfile, nextProfile);

    Map<String, dynamic> responsePayload;
    if (hasChanges) {
      db.execute(
          'INSERT OR REPLACE INTO profiles (user_id, photo_url, nombre, ciudad, telefono) VALUES (?, ?, ?, ?, ?)',
          [
            uid,
            nextProfile['photo_url'],
            nextProfile['nombre'],
            nextProfile['ciudad'],
            nextProfile['telefono'],
          ]);
      responsePayload = {
        'user': current['user'],
        'profile': _profileResponseMap(nextProfile, uid),
      };
    } else {
      responsePayload = current;
    }
    _cacheProfile(uid, responsePayload);
    return Response.ok(jsonEncode(responsePayload),
        headers: {'content-type': 'application/json'});
  }

  Future<Response> _changePassword(Request req, int uid) async {
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final current = data['currentPassword'] as String?;
    final newPassword = data['newPassword'] as String?;
    if (current == null ||
        current.isEmpty ||
        newPassword == null ||
        newPassword.length < 6) {
      return Response(400,
          body: jsonEncode({'error': 'invalid_input'}),
          headers: {'content-type': 'application/json'});
    }
    final rows = db.select(
        'SELECT password_hash, password_salt, email FROM users WHERE id = ?',
        [uid]);
    if (rows.isEmpty) {
      return Response.notFound(jsonEncode({'error': 'not_found'}),
          headers: {'content-type': 'application/json'});
    }
    final row = rows.first;
    final currentHash = row['password_hash'] as String;
    final currentSalt = row['password_salt'] as String;
    final email = row['email'] as String;
    final validCurrent = db.verifyPassword(current, currentSalt, currentHash);
    if (!validCurrent) {
      return Response(400,
          body: jsonEncode({'error': 'invalid_current_password'}),
          headers: {'content-type': 'application/json'});
    }
    if (current == newPassword) {
      return Response(400,
          body: jsonEncode({'error': 'password_unchanged'}),
          headers: {'content-type': 'application/json'});
    }
    final newSalt = db.generateSalt();
    final newHash = db.hashPassword(newPassword, newSalt);
    db.execute(
        'UPDATE users SET password_hash = ?, password_salt = ? WHERE id = ?',
        [newHash, newSalt, uid]);
    db.execute('DELETE FROM password_resets WHERE email = ?', [email]);
    return Response.ok(jsonEncode({'status': 'ok'}),
        headers: {'content-type': 'application/json'});
  }

  Future<Response> _follow(Request req, int uid) async {
    final id = int.parse(req.params['id']!);
    if (id == uid) {
      return Response(400,
          body: jsonEncode({'error': 'cannot_follow_self'}),
          headers: {'content-type': 'application/json'});
    }
    db.execute(
        'INSERT OR IGNORE INTO followers (follower_id, followee_id, created_at) VALUES (?, ?, datetime("now"))',
        [uid, id]);
    return Response.ok(jsonEncode({'status': 'ok'}),
        headers: {'content-type': 'application/json'});
  }

  Future<Response> _unfollow(Request req, int uid) async {
    final id = int.parse(req.params['id']!);
    db.execute(
        'DELETE FROM followers WHERE follower_id = ? AND followee_id = ?',
        [uid, id]);
    return Response.ok(jsonEncode({'status': 'ok'}),
        headers: {'content-type': 'application/json'});
  }

  Future<Response> _followers(Request req, int uid) async {
    final rows = db.select('''
      SELECT u.id, u.email FROM followers f
      JOIN users u ON u.id = f.follower_id
      WHERE f.followee_id = ?
    ''', [uid]);
    final list = rows.map((r) => {'id': r['id'], 'email': r['email']}).toList();
    return Response.ok(jsonEncode({'followers': list}),
        headers: {'content-type': 'application/json'});
  }

  Future<Response> _following(Request req, int uid) async {
    final rows = db.select('''
      SELECT u.id, u.email FROM followers f
      JOIN users u ON u.id = f.followee_id
      WHERE f.follower_id = ?
    ''', [uid]);
    final list = rows.map((r) => {'id': r['id'], 'email': r['email']}).toList();
    return Response.ok(jsonEncode({'following': list}),
        headers: {'content-type': 'application/json'});
  }
}

extension IterableFirstOrNullExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
