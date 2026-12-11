import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:isolate_manager/isolate_manager.dart';

import '../database/database_helper.dart';
import '../database/database_tables.dart';
import 'auth_workers.dart';

class AuthService {
  static bool _sessionActive = false;
  static String? _currentEmail;

  Future get _db async {
    return await DatabaseHelper.instance.accountDatabase;
  }

  // Generate password hash in background worker
  Future<String> _hashPassword(String password) async {
    return await IsolateManager.runFunction<String, String>(
      generatePasswordHash,
      password,
    );
  }

  // Verify password using background worker
  Future<bool> _verifyPassword(String password, String storedHash) async {
    debugPrint('VERIFY: Calling worker...');

    final payload = jsonEncode([password, storedHash]);

    final bool result = await IsolateManager.runFunction<bool, String>(
      verifyPasswordHash,
      payload,
      isDebug: true,
    );

    debugPrint('VERIFY WORKER RESULT: $result');

    return result;
  }

  // Create an account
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

    final existingUsers = await db.query(
      DatabaseTables.usersTable,
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (existingUsers.isNotEmpty) {
      throw Exception('An account with this email already exists.');
    }

    final recoveryCode = _generateRecoveryCode();

    final passwordHash = await _hashPassword(password);

    final recoveryCodeHash = await _hashPassword(recoveryCode);

    await db.insert(DatabaseTables.usersTable, {
      'email': normalizedEmail,
      'passwordHash': passwordHash,
      'recoveryCodeHash': recoveryCodeHash,
      'createdAt': DateTime.now().toIso8601String(),
      'legacyDataMigrated': 1,
    });

    return recoveryCode;
  }

  // Login
  Future<bool> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    debugPrint('LOGIN STEP 1: Login started');

    final db = await _db;
    debugPrint('LOGIN STEP 2: Database connected');

    final normalizedEmail = email.trim().toLowerCase();

    debugPrint('LOGIN STEP 3: Searching account');

    final result = await db.query(
      DatabaseTables.usersTable,
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    debugPrint('LOGIN STEP 4: Account query completed');

    if (result.isEmpty) {
      debugPrint('LOGIN RESULT: Account not found');
      return false;
    }

    final storedHash = result.first['passwordHash'] as String;

    debugPrint('LOGIN STEP 5: Password hash retrieved');
    debugPrint('LOGIN STEP 6: Starting password verification worker');

    final isPasswordCorrect = await _verifyPassword(password, storedHash);

    debugPrint('LOGIN STEP 7: Password verification completed');

    if (!isPasswordCorrect) {
      debugPrint('LOGIN RESULT: Incorrect password');
      return false;
    }

    debugPrint('LOGIN STEP 8: Password correct');

    await DatabaseHelper.instance.activateUser(
      (result.first['id'] as num).toInt(),
    );

    _sessionActive = true;
    _currentEmail = normalizedEmail;

    final prefs = await SharedPreferences.getInstance();

    if (rememberMe) {
      await prefs.setString('authRememberedEmail', normalizedEmail);
    } else {
      await prefs.remove('authRememberedEmail');
    }

    debugPrint('LOGIN STEP 9: Login completed successfully');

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
      await DatabaseHelper.instance.activateUser(
        (result.first['id'] as num).toInt(),
      );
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
    await DatabaseHelper.instance.deactivateUser();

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

    final isCurrentPasswordCorrect = await _verifyPassword(
      currentPassword,
      storedHash,
    );

    if (!isCurrentPasswordCorrect) {
      return false;
    }

    final newPasswordHash = await _hashPassword(newPassword);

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

    final isRecoveryCodeCorrect = await _verifyPassword(
      recoveryCode.trim().toUpperCase(),
      storedRecoveryHash,
    );

    if (!isRecoveryCodeCorrect) {
      return false;
    }

    final newPasswordHash = await _hashPassword(newPassword);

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
