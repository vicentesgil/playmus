import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../data/db.dart';
import '../services/auth_service.dart';
import '../services/email_service.dart';

class AuthRoutes {
  final Database db;
  final AuthService auth;
  final EmailService emailService;
  final Random _random = Random.secure();
  late final Router router;

  AuthRoutes(this.db, {AuthService? authService, EmailService? emailService})
      : auth = authService ?? AuthService(),
        emailService = emailService ?? EmailService() {
    router = Router()
      ..post('/register', _register)
      ..post('/login', _login)
      ..post('/forgot', _forgot);
  }

  Future<Response> _register(Request req) async {
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (data['email'] as String?)?.trim().toLowerCase();
    final password = data['password'] as String?;
    final role = (data['role'] as String?)?.trim() ?? 'Jugador';
    if (email == null ||
        email.isEmpty ||
        password == null ||
        password.length < 6) {
      return Response(400,
          body: jsonEncode({'error': 'invalid_input'}),
          headers: {'content-type': 'application/json'});
    }

    final salt = db.generateSalt();
    final hash = db.hashPassword(password, salt);

    try {
      final userId = db.insert(
          'INSERT INTO users (email, password_hash, password_salt, role, created_at) VALUES (?, ?, ?, ?, datetime("now"))',
          [email, hash, salt, role]);
      db.execute(
          'INSERT INTO profiles (user_id, nombre, ciudad, telefono, photo_url) VALUES (?, ?, ?, ?, ?)',
          [
            userId,
            data['nombre'],
            data['ciudad'],
            data['telefono'],
            data['photoUrl'],
          ]);
      final token = auth.signToken(userId, email);
      return Response.ok(
          jsonEncode({
            'token': token,
            'user': {'id': userId, 'email': email, 'role': role}
          }),
          headers: {'content-type': 'application/json'});
    } catch (e) {
      return Response(400,
          body: jsonEncode({'error': 'email_exists'}),
          headers: {'content-type': 'application/json'});
    }
  }

  Future<Response> _login(Request req) async {
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (data['email'] as String?)?.trim().toLowerCase();
    final password = data['password'] as String?;
    if (email == null || password == null) {
      return Response(400,
          body: jsonEncode({'error': 'invalid_input'}),
          headers: {'content-type': 'application/json'});
    }
    final rows = db.select(
        'SELECT id, password_hash, password_salt, role FROM users WHERE email = ?',
        [email]);
    if (rows.isEmpty) {
      return Response(401,
          body: jsonEncode({'error': 'invalid_credentials'}),
          headers: {'content-type': 'application/json'});
    }
    final r = rows.first;
    final ok = db.verifyPassword(
      password,
      r['password_salt'] as String,
      r['password_hash'] as String,
    );
    if (!ok) {
      return Response(401,
          body: jsonEncode({'error': 'invalid_credentials'}),
          headers: {'content-type': 'application/json'});
    }
    final token = auth.signToken(r['id'] as int, email);
    return Response.ok(
      jsonEncode({
        'token': token,
        'user': {'id': r['id'], 'email': email, 'role': r['role']}
      }),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> _forgot(Request req) async {
    final data = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final email = (data['email'] as String?)?.trim().toLowerCase();
    if (email == null || email.isEmpty) {
      return Response(400,
          body: jsonEncode({'error': 'invalid_input'}),
          headers: {'content-type': 'application/json'});
    }
    final userRows = db.select('SELECT id FROM users WHERE email = ?', [email]);
    if (userRows.isEmpty) {
      return Response(404,
          body: jsonEncode({'error': 'email_not_found'}),
          headers: {'content-type': 'application/json'});
    }
    final newPassword = _generateTemporaryPassword();
    final salt = db.generateSalt();
    final hash = db.hashPassword(newPassword, salt);
    db.execute(
        'UPDATE users SET password_hash = ?, password_salt = ? WHERE email = ?',
        [hash, salt, email]);
    db.execute('DELETE FROM password_resets WHERE email = ?', [email]);
    try {
      await emailService.sendNewPassword(to: email, password: newPassword);
    } on Object catch (e) {
      stderr.writeln('Error enviando email de recuperacion para $email: $e');
      return Response.internalServerError(
        body: jsonEncode({'error': 'email_failed'}),
        headers: {'content-type': 'application/json'},
      );
    }
    return Response.ok(jsonEncode({'status': 'ok'}),
        headers: {'content-type': 'application/json'});
  }

  String _generateTemporaryPassword({int length = 12}) {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789@#\$%';
    return List.generate(length, (_) => chars[_random.nextInt(chars.length)])
        .join();
  }
}
