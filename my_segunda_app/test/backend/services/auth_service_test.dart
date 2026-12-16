import 'package:playmus_backend/services/auth_service.dart';
import 'package:test/test.dart';

void main() {
  group('AuthService', () {
    test('signToken embeds uid/email and verify returns JWT', () {
      final auth = AuthService('test_secret');
      final token = auth.signToken(42, 'user@test.dev');
      final jwt = auth.verify(token);
      expect(jwt, isNotNull);
      final payload = jwt!.payload as Map<String, dynamic>;
      expect(payload['uid'], 42);
      expect(payload['email'], 'user@test.dev');
    });

    test('verify returns null for invalid tokens', () {
      final auth = AuthService('primary_secret');
      final other = AuthService('other_secret');
      final token = other.signToken(1, 'foo@test.dev');
      expect(auth.verify('invalid'), isNull);
      expect(auth.verify(token), isNull);
    });
  });
}
