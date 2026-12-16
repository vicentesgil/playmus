import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../data/db.dart';
import '../services/auth_service.dart';

class ChatRoutes {
  final Database db;
  final AuthService auth = AuthService();
  late final Router router;

  // salas en memoria: room -> set de sockets
  final Map<String, Set<WebSocketChannel>> _rooms = {};

  ChatRoutes(this.db) {
    router = Router()
      ..get('/match/<id|[0-9]+>', _wsMatch)
      ..get('/user/<peerId|[0-9]+>', _wsDM);
  }

  Handler _authGuardWs(Handler inner) {
    return (Request req) async {
      final uid = _userIdFromHeader(req);
      if (uid == null) {
        return Response.forbidden('unauthorized');
      }
      final req2 = req.change(context: {'uid': uid});
      return inner(req2);
    };
  }

  int? _userIdFromHeader(Request req) {
    final authz = req.headers['authorization'] ?? req.headers['Authorization'];
    String? token;
    if (authz != null && authz.startsWith('Bearer ')) {
      token = authz.substring(7);
    }
    // Fallback: permitir token por query param para clientes que no soportan headers
    token ??= req.url.queryParameters['token'];
    if (token == null) return null;
    final jwt = auth.verify(token);
    if (jwt == null) return null;
    final payload = jwt.payload as Map<String, dynamic>;
    final uid = payload['uid'];
    if (uid is int) return uid;
    if (uid is String) return int.tryParse(uid);
    return null;
  }

  Future<Response> _wsMatch(Request req) {
    final handler = _authGuardWs((Request authedReq) {
      final matchId = int.parse(authedReq.params['id']!);
      final webSocket = webSocketHandler((WebSocketChannel socket, String? protocol) {
        final uid = authedReq.context['uid'] as int;
        // validar que el usuario es miembro
        final rows = db.select('SELECT 1 FROM match_players WHERE match_id = ? AND user_id = ?', [matchId, uid]);
        if (rows.isEmpty) {
          socket.sink.add(jsonEncode({'type': 'error', 'message': 'not_in_match'}));
          socket.sink.close();
          return;
        }
        final room = 'match:$matchId';
        final set = _rooms.putIfAbsent(room, () => {});
        set.add(socket);

        socket.stream.listen((event) {
          try {
            final msg = jsonDecode(event as String) as Map<String, dynamic>;
            final content = (msg['content'] as String?)?.trim();
            if (content == null || content.isEmpty) return;
            db.insert('INSERT INTO messages (room, sender_id, content, sent_at) VALUES (?, ?, ?, datetime("now"))', [room, uid, content]);
            for (final s in List<WebSocketChannel>.from(set)) {
              s.sink.add(jsonEncode({'type': 'message', 'senderId': uid, 'content': content}));
            }
          } catch (_) {}
        }, onDone: () {
          set.remove(socket);
        }, onError: (e) {
          set.remove(socket);
        });
      });
      return webSocket(authedReq);
    });
    return Future.sync(() => handler(req));
  }

  Future<Response> _wsDM(Request req) {
    final handler = _authGuardWs((Request authedReq) {
      final peerId = int.parse(authedReq.params['peerId']!);
      final webSocket = webSocketHandler((WebSocketChannel socket, String? protocol) {
        final uid = authedReq.context['uid'] as int;
        // comprobar seguimiento mutuo
        final a = db.select('SELECT 1 FROM followers WHERE follower_id = ? AND followee_id = ?', [uid, peerId]).isNotEmpty;
        final b = db.select('SELECT 1 FROM followers WHERE follower_id = ? AND followee_id = ?', [peerId, uid]).isNotEmpty;
        if (!a || !b) {
          socket.sink.add(jsonEncode({'type': 'error', 'message': 'not_mutual_follow'}));
          socket.sink.close();
          return;
        }
        final keyLow = uid < peerId ? '$uid-$peerId' : '$peerId-$uid';
        final room = 'dm:$keyLow';
        final set = _rooms.putIfAbsent(room, () => {});
        set.add(socket);

        socket.stream.listen((event) {
          try {
            final msg = jsonDecode(event as String) as Map<String, dynamic>;
            final content = (msg['content'] as String?)?.trim();
            if (content == null || content.isEmpty) return;
            db.insert('INSERT INTO messages (room, sender_id, content, sent_at) VALUES (?, ?, ?, datetime("now"))', [room, uid, content]);
            for (final s in List<WebSocketChannel>.from(set)) {
              s.sink.add(jsonEncode({'type': 'message', 'senderId': uid, 'content': content}));
            }
          } catch (_) {}
        }, onDone: () {
          set.remove(socket);
        }, onError: (e) {
          set.remove(socket);
        });
      });
      return webSocket(authedReq);
    });
    return Future.sync(() => handler(req));
  }
}
