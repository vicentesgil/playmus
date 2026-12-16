import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

import '../test_helpers.dart';

void main() {
  sqfliteFfiInit();
  group('Database', () {
    test('init creates required tables', () async {
      final db = await createTestDatabase();
      final tables = db.select(
        'SELECT name FROM sqlite_master WHERE type = ? AND name IN ("users", "matches", "profiles")',
        ['table'],
      );
      final tableNames = tables.map((row) => row['name']).toSet();
      expect(tableNames.contains('users'), isTrue);
      expect(tableNames.contains('matches'), isTrue);
      expect(tableNames.contains('profiles'), isTrue);
    });

    test('hashPassword validates input and verifyPassword checks matches',
        () async {
      final db = await createTestDatabase();
      final salt = db.generateSalt();
      final hash = db.hashPassword('SuperPass!1', salt);
      expect(hash, isNotEmpty);
      expect(() => db.hashPassword('', salt), throwsArgumentError);
      expect(() => db.hashPassword('abc123', ''), throwsArgumentError);
      expect(db.verifyPassword('SuperPass!1', salt, hash), isTrue);
      expect(db.verifyPassword('wrong', salt, hash), isFalse);
      expect(db.verifyPassword('', salt, hash), isFalse);
    });

    test('insert/select/execute helpers wrap sqlite3 statements', () async {
      final db = await createTestDatabase();
      final salt = db.generateSalt();
      final hash = db.hashPassword('Secret123!', salt);
      final userId = db.insert(
        'INSERT INTO users (email, password_hash, password_salt, role, created_at) VALUES (?, ?, ?, ?, datetime("now"))',
        ['alice@example.com', hash, salt, 'Jugador'],
      );
      expect(userId, greaterThan(0));

      final rows =
          db.select('SELECT email, role FROM users WHERE id = ?', [userId]);
      expect(rows.length, 1);
      expect(rows.first['email'], 'alice@example.com');
      expect(rows.first['role'], 'Jugador');

      final updated = db
          .execute('UPDATE users SET role = ? WHERE id = ?', ['Admin', userId]);
      expect(updated, 1);
      final updatedRow =
          db.select('SELECT role FROM users WHERE id = ?', [userId]).first;
      expect(updatedRow['role'], 'Admin');
    });
  });
}
