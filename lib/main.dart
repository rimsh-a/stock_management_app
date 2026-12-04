import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'utils/app_theme.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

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