import 'dart:async';

import 'package:bcrypt/bcrypt.dart';
import 'package:sqlite3/sqlite3.dart' as s3;

class Database {
  final String path;
  late final s3.Database _db;
  bool _isOpen = false;

  Database(this.path);

  Future<void> init() async {
    _db = s3.sqlite3.open(path);
    _isOpen = true;
    _db.execute('PRAGMA foreign_keys = ON;');
    _migrate();
  }

  void _migrate() {
    _db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'Jugador',
        created_at TEXT NOT NULL
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS profiles (
        user_id INTEGER PRIMARY KEY,
        photo_url TEXT,
        nombre TEXT,
        ciudad TEXT,
        telefono TEXT,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS followers (
        follower_id INTEGER NOT NULL,
        followee_id INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (follower_id, followee_id),
        FOREIGN KEY(follower_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(followee_id) REFERENCES users(id) ON DELETE CASCADE
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS matches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        place_type TEXT NOT NULL, -- bar | privada
        place_name TEXT,
        date_time TEXT NOT NULL,
        match_type TEXT NOT NULL, -- amistosa | puntuable
        created_by INTEGER NOT NULL,
        capacity INTEGER NOT NULL DEFAULT 4,
        winner TEXT, -- A | B
        created_at TEXT NOT NULL,
        FOREIGN KEY(created_by) REFERENCES users(id) ON DELETE CASCADE
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS match_players (
        match_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        team TEXT, -- A | B
        joined_at TEXT NOT NULL,
        PRIMARY KEY(match_id, user_id),
        FOREIGN KEY(match_id) REFERENCES matches(id) ON DELETE CASCADE,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS ratings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        match_id INTEGER NOT NULL,
        rater_id INTEGER NOT NULL,
        target_user_id INTEGER NOT NULL,
        rating INTEGER NOT NULL,
        comment TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY(match_id) REFERENCES matches(id) ON DELETE CASCADE,
        FOREIGN KEY(rater_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(target_user_id) REFERENCES users(id) ON DELETE CASCADE
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        room TEXT NOT NULL, -- match:<id> o dm:<a>-<b>
        sender_id INTEGER NOT NULL,
        content TEXT NOT NULL,
        sent_at TEXT NOT NULL,
        FOREIGN KEY(sender_id) REFERENCES users(id) ON DELETE CASCADE
      );
    ''');

    _db.execute('''
      CREATE TABLE IF NOT EXISTS password_resets (
        email TEXT PRIMARY KEY,
        token TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');
  }

  s3.ResultSet select(String sql, [List<Object?> params = const []]) {
    final stmt = _db.prepare(sql);
    try {
      return stmt.select(params);
    } finally {
      stmt.dispose();
    }
  }

  int execute(String sql, [List<Object?> params = const []]) {
    final stmt = _db.prepare(sql);
    try {
      stmt.execute(params);
      return _db.updatedRows;
    } finally {
      stmt.dispose();
    }
  }

  int insert(String sql, [List<Object?> params = const []]) {
    final stmt = _db.prepare(sql);
    try {
      stmt.execute(params);
      return _db.lastInsertRowId;
    } finally {
      stmt.dispose();
    }
  }

  String generateSalt() => BCrypt.gensalt();

  String hashPassword(String password, String salt) {
    if (password.isEmpty || salt.isEmpty) {
      throw ArgumentError('password and salt must not be empty');
    }
    return BCrypt.hashpw(password, salt);
  }

  bool verifyPassword(String password, String salt, String hash) {
    if (password.isEmpty || salt.isEmpty || hash.isEmpty) {
      return false;
    }
    return BCrypt.hashpw(password, salt) == hash;
  }

  void close() {
    if (!_isOpen) return;
    _db.dispose();
    _isOpen = false;
  }
}
