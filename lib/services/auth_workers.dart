
import 'dart:convert';

import 'package:bcrypt/bcrypt.dart';
import 'package:isolate_manager/isolate_manager.dart';

@pragma('vm:entry-point')
@isolateManagerWorker
String generatePasswordHash(String password) {
  return BCrypt.hashpw(
    password,
    BCrypt.gensalt(logRounds: 12),
  );
}

@pragma('vm:entry-point')
@isolateManagerWorker
bool verifyPasswordHash(String payload) {
  final values = jsonDecode(payload) as List<dynamic>;

  final password = values[0] as String;
  final storedHash = values[1] as String;

  return BCrypt.checkpw(password, storedHash);
}
