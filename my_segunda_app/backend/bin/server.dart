import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:shelf_router/shelf_router.dart';

import 'package:playmus_backend/data/db.dart';
import 'package:playmus_backend/routes/auth.dart';
import 'package:playmus_backend/routes/chat.dart';
import 'package:playmus_backend/routes/matches.dart';
import 'package:playmus_backend/routes/users.dart';

Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final port = int.tryParse(env['PORT'] ?? '') ?? 8080;
  final dbPath =
      p.join(p.dirname(Platform.script.toFilePath()), '..', 'playmus.db');
  final db = Database(dbPath);
  await db.init();

  final router = Router();

  final authRoutes = AuthRoutes(db);
  final userRoutes = UserRoutes(db);
  final matchRoutes = MatchRoutes(db);
  final chatRoutes = ChatRoutes(db);

  router.mount('/api/auth/', authRoutes.router.call);
  router.mount('/api/users/', userRoutes.router.call);
  router.mount('/api/matches/', matchRoutes.router.call);
  router.mount('/ws/', chatRoutes.router.call);

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(corsHeaders(headers: {
        ACCESS_CONTROL_ALLOW_ORIGIN: '*',
        ACCESS_CONTROL_ALLOW_HEADERS: 'Origin, Content-Type, Authorization',
        ACCESS_CONTROL_ALLOW_METHODS: 'GET, POST, PUT, DELETE, OPTIONS'
      }))
      .addHandler(_jsonGuard(router.call));

  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  stdout
      .writeln('PlayMus backend escuchando en http://localhost:${server.port}');
}

Handler _jsonGuard(Handler inner) {
  return (Request req) async {
    try {
      return await inner(req);
    } catch (e, st) {
      stderr.writeln('Error: $e\n$st');
      return Response.internalServerError(
        body: jsonEncode({'error': 'internal_error', 'message': e.toString()}),
        headers: {'content-type': 'application/json'},
      );
    }
  };
}
