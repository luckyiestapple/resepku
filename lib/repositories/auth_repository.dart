import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../data/datasources/local/app_database.dart';
import '../models/user_model.dart';

class DuplicateUsernameException implements Exception {
  const DuplicateUsernameException();
}

class DuplicateEmailException implements Exception {
  const DuplicateEmailException();
}

class InvalidCredentialsException implements Exception {
  const InvalidCredentialsException();
}

/// Local SQLite authentication repository supporting unique `username` and
/// `email` registration, login via either `username` or `email`, and
/// SHA-256 + random per-user salt hashing (`package:crypto`).
class AuthRepository {
  AuthRepository({AppDatabase? database})
    : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  static String generateSalt([int length = 16]) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  Future<UserModel> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanUsername = username.trim();
    final normalizedUsername = cleanUsername.toLowerCase();
    final cleanEmail = email.trim().toLowerCase();
    final db = await _db.database;

    final existingUsername = await db.query(
      'users',
      columns: ['id'],
      where: 'LOWER(username) = ?',
      whereArgs: [normalizedUsername],
      limit: 1,
    );
    if (existingUsername.isNotEmpty) {
      throw const DuplicateUsernameException();
    }

    final existingEmail = await db.query(
      'users',
      columns: ['id'],
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (existingEmail.isNotEmpty) {
      throw const DuplicateEmailException();
    }

    final salt = generateSalt();
    final passwordHash = hashPassword(password, salt);
    final createdAt = DateTime.now().toIso8601String();

    final id = await db.insert('users', {
      'name': cleanName,
      'username': cleanUsername,
      'email': cleanEmail,
      'password_hash': passwordHash,
      'salt': salt,
      'created_at': createdAt,
    });

    return UserModel(
      id: id,
      name: cleanName,
      username: cleanUsername,
      email: cleanEmail,
      createdAt: createdAt,
    );
  }

  /// Signs in using either a registered `username` or `email`.
  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final normalized = identifier.trim().toLowerCase();
    final db = await _db.database;

    final rows = await db.query(
      'users',
      where: 'LOWER(username) = ? OR LOWER(email) = ?',
      whereArgs: [normalized, normalized],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const InvalidCredentialsException();
    }

    final row = rows.first;
    final salt = (row['salt'] ?? '').toString();
    final expectedHash = (row['password_hash'] ?? '').toString();
    final actualHash = hashPassword(password, salt);

    if (actualHash != expectedHash) {
      throw const InvalidCredentialsException();
    }

    return UserModel.fromMap(row);
  }

  Future<UserModel?> getUserById(int userId) async {
    final db = await _db.database;
    final rows = await db.query(
      'users',
      columns: ['id', 'name', 'username', 'email', 'created_at'],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }
}
