import 'dart:convert';
import 'dart:math';

import 'package:bcrypt/bcrypt.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../database/database_tables.dart';

class AuthService {
  static bool _sessionActive = false;
  static String? _currentEmail;

  Future get _db async {
    return await DatabaseHelper.instance.database;
  }

  // Check whether an account exists
  Future<bool> hasAccount() async {
    final db = await _db;

    final result = await db.query(
      DatabaseTables.usersTable,
      columns: ['id'],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  // Create first owner account
  Future<String> createAccount({
    required String email,
    required String password,
  }) async {
    final db = await _db;

    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw Exception('Please enter a valid email address.');
    }

    if (password.length < 8) {
      throw Exception('Password must be at least 8 characters.');
    }

    if (utf8.encode(password).length > 72) {
      throw Exception('Password must not exceed 72 bytes.');
    }

    final existingUsers = await db.query(DatabaseTables.usersTable, limit: 1);

    if (existingUsers.isNotEmpty) {
      throw Exception('An account already exists.');
    }

    final recoveryCode = _generateRecoveryCode();

    final passwordHash = BCrypt.hashpw(password, BCrypt.gensalt(logRounds: 12));

    final recoveryCodeHash = BCrypt.hashpw(
      recoveryCode,
      BCrypt.gensalt(logRounds: 12),
    );

    await db.insert(DatabaseTables.usersTable, {
      'email': normalizedEmail,
      'passwordHash': passwordHash,
      'recoveryCodeHash': recoveryCodeHash,
      'createdAt': DateTime.now().toIso8601String(),
    });

    return recoveryCode;
  }

  // Login
  Future<bool> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final db = await _db;

    final normalizedEmail = email.trim().toLowerCase();

    final result = await db.query(
      DatabaseTables.usersTable,
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (result.isEmpty) {
      return false;
    }

    final storedHash = result.first['passwordHash'] as String;

    final isPasswordCorrect = BCrypt.checkpw(password, storedHash);

    if (!isPasswordCorrect) {
      return false;
    }

    _sessionActive = true;
    _currentEmail = normalizedEmail;

    final prefs = await SharedPreferences.getInstance();

    if (rememberMe) {
      await prefs.setString('authRememberedEmail', normalizedEmail);
    } else {
      await prefs.remove('authRememberedEmail');
    }

    return true;
  }

  // Check login session
  Future<bool> isLoggedIn() async {
    if (_sessionActive && _currentEmail != null) {
      return true;
    }

    final prefs = await SharedPreferences.getInstance();

    final rememberedEmail = prefs.getString('authRememberedEmail');

    if (rememberedEmail == null) {
      return false;
    }

    final db = await _db;

    final result = await db.query(
      DatabaseTables.usersTable,
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [rememberedEmail],
      limit: 1,
    );

    if (result.isNotEmpty) {
      _sessionActive = true;
      _currentEmail = rememberedEmail;

      return true;
    }

    await prefs.remove('authRememberedEmail');

    return false;
  }

  // Get current user's email
  Future<String?> getCurrentEmail() async {
    if (_currentEmail != null) {
      return _currentEmail;
    }

    final prefs = await SharedPreferences.getInstance();

    return prefs.getString('authRememberedEmail');
  }

  // Logout
  Future<void> logout() async {
    _sessionActive = false;
    _currentEmail = null;

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('authRememberedEmail');
  }

  // Change password
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final db = await _db;

    if (newPassword.length < 8) {
      throw Exception('New password must be at least 8 characters.');
    }

    if (utf8.encode(newPassword).length > 72) {
      throw Exception('Password must not exceed 72 bytes.');
    }

    final email = await getCurrentEmail();

    if (email == null) {
      return false;
    }

    final result = await db.query(
      DatabaseTables.usersTable,
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );

    if (result.isEmpty) {
      return false;
    }

    final user = result.first;

    final storedHash = user['passwordHash'] as String;

    final isCurrentPasswordCorrect = BCrypt.checkpw(
      currentPassword,
      storedHash,
    );

    if (!isCurrentPasswordCorrect) {
      return false;
    }

    final newPasswordHash = BCrypt.hashpw(
      newPassword,
      BCrypt.gensalt(logRounds: 12),
    );

    await db.update(
      DatabaseTables.usersTable,
      {'passwordHash': newPasswordHash},
      where: 'id = ?',
      whereArgs: [user['id']],
    );

    return true;
  }

  // Reset password using email and recovery code
  Future<bool> resetPassword({
    required String email,
    required String recoveryCode,
    required String newPassword,
  }) async {
    final db = await _db;

    if (newPassword.length < 8) {
      throw Exception('New password must be at least 8 characters.');
    }

    if (utf8.encode(newPassword).length > 72) {
      throw Exception('Password must not exceed 72 bytes.');
    }

    final normalizedEmail = email.trim().toLowerCase();

    final result = await db.query(
      DatabaseTables.usersTable,
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (result.isEmpty) {
      return false;
    }

    final user = result.first;

    final storedRecoveryHash = user['recoveryCodeHash'] as String;

    final isRecoveryCodeCorrect = BCrypt.checkpw(
      recoveryCode.trim().toUpperCase(),
      storedRecoveryHash,
    );

    if (!isRecoveryCodeCorrect) {
      return false;
    }

    final newPasswordHash = BCrypt.hashpw(
      newPassword,
      BCrypt.gensalt(logRounds: 12),
    );

    await db.update(
      DatabaseTables.usersTable,
      {'passwordHash': newPasswordHash},
      where: 'id = ?',
      whereArgs: [user['id']],
    );

    await logout();

    return true;
  }

  // Generate recovery code
  String _generateRecoveryCode() {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

    final random = Random.secure();

    final code = List.generate(
      16,
      (_) => characters[random.nextInt(characters.length)],
    ).join();

    return '${code.substring(0, 4)}-'
        '${code.substring(4, 8)}-'
        '${code.substring(8, 12)}-'
        '${code.substring(12, 16)}';
  }
}
