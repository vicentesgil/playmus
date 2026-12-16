import 'dart:io';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

class AuthService {
  final String _secret;
  AuthService([String? secret]) : _secret = secret ?? Platform.environment['PLAYMUS_JWT_SECRET'] ?? 'dev_secret_playmus';

  String signToken(int userId, String email) {
    final jwt = JWT(
      {
        'uid': userId,
        'email': email,
      },
      issuer: 'playmus',
    );
    return jwt.sign(SecretKey(_secret), expiresIn: const Duration(days: 7));
  }

  JWT? verify(String token) {
    try {
      return JWT.verify(token, SecretKey(_secret));
    } catch (_) {
      return null;
    }
  }
}

