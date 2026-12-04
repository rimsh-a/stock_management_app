import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database_tables.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initializeDatabase();
    return _database!;
  }

  Future<Database> _initializeDatabase() async {
    String databasePath;

    if (kIsWeb) {
      // Chrome Web database initialization
      databaseFactory = databaseFactoryFfiWeb;
      databasePath = DatabaseTables.databaseName;
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      // Windows Desktop database initialization
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;

      final directory = await getApplicationSupportDirectory();

      databasePath = join(directory.path, DatabaseTables.databaseName);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      // Android database initialization
      final databasesPath = await getDatabasesPath();

      databasePath = join(databasesPath, DatabaseTables.databaseName);
    } else {
      throw UnsupportedError(
        'This database supports Chrome, Windows and Android only.',
      );
    }

    return await openDatabase(
      databasePath,
      version: DatabaseTables.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // Create all tables for a new installation
  Future<void> _onCreate(Database db, int version) async {
    await db.execute(DatabaseTables.createProductsTable);
    await db.execute(DatabaseTables.createCategoriesTable);
    await db.execute(DatabaseTables.createStaffTable);
    await db.execute(DatabaseTables.createStockMovementsTable);
    await db.execute(DatabaseTables.createPermissionsTable);
    await db.execute(DatabaseTables.createStoreTable);
    await db.execute(DatabaseTables.createUsersTable);

    debugPrint('Database tables created successfully!');
  }

  // Upgrade existing database without deleting old data
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(DatabaseTables.createUsersTable);

      debugPrint('Authentication table created successfully!');
    }
  }

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
