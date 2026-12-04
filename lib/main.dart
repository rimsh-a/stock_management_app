
import 'package:flutter/material.dart';
import 'package:isolate_manager/isolate_manager.dart';

import 'database/database_helper.dart';
import 'services/auth_workers.dart';
import 'utils/app_theme.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Register generated Web Workers
  IsolateManager.addWorkerMapping(
    generatePasswordHash,
    'generatePasswordHash',
  );

  IsolateManager.addWorkerMapping(
    verifyPasswordHash,
    'verifyPasswordHash',
  );

  try {
    debugPrint('Initializing database...');

    await DatabaseHelper.instance.database;

    debugPrint('Database initialized successfully!');
  } catch (e, stackTrace) {
    debugPrint('DATABASE ERROR: $e');
    debugPrint('$stackTrace');

    rethrow;
  }

  runApp(const StockManagementApp());
}

class StockManagementApp extends StatelessWidget {
  const StockManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Management System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(),
    );
  }
}
