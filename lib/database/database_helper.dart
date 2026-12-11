import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database_tables.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _accountDatabase;
  static Database? _database;
  static int? _activeUserId;

  static const List<String> _userDataTables = [
    DatabaseTables.categoriesTable,
    DatabaseTables.productsTable,
    DatabaseTables.staffTable,
    DatabaseTables.stockMovementsTable,
    DatabaseTables.permissionsTable,
    DatabaseTables.storeTable,
  ];

  Future<Database> get accountDatabase async {
    _accountDatabase ??= await _openDatabase(DatabaseTables.databaseName);
    return _accountDatabase!;
  }

  Future<Database> get database async {
    final userId = _activeUserId;
    if (userId == null) {
      throw StateError('No account is active.');
    }

    _database ??= await _openDatabase('stock_management_user_$userId.db');
    return _database!;
  }

  Future<void> activateUser(int userId) async {
    if (userId <= 0) {
      throw ArgumentError.value(userId, 'userId', 'Must be positive.');
    }

    if (_activeUserId == userId && _database != null) return;

    await _database?.close();
    _database = null;
    _activeUserId = userId;

    try {
      final accountDb = await accountDatabase;
      final userDb = await database;
      final accounts = await accountDb.query(
        DatabaseTables.usersTable,
        columns: ['legacyDataMigrated'],
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );

      if (accounts.isEmpty) {
        throw StateError('Account not found while opening its data.');
      }
      final oldProducts = await accountDb.rawQuery(
        'SELECT COUNT(*) AS total FROM products',
      );

      final newProducts = await userDb.rawQuery(
        'SELECT COUNT(*) AS total FROM products',
      );

      debugPrint('========== DATABASE CHECK ==========');
      debugPrint('Active User ID: $userId');
      debugPrint('Migration Flag: ${accounts.first['legacyDataMigrated']}');
      debugPrint('Old Database Products: ${oldProducts.first['total']}');
      debugPrint('New Database Products: ${newProducts.first['total']}');
      debugPrint('====================================');

      final migrationComplete =
          (accounts.first['legacyDataMigrated'] as num?)?.toInt() ?? 0;
      if (migrationComplete == 0) {
        await _migrateLegacyData(accountDb, userDb);
        await accountDb.update(
          DatabaseTables.usersTable,
          {'legacyDataMigrated': 1},
          where: 'id = ?',
          whereArgs: [userId],
        );
      }
    } catch (_) {
      await _database?.close();
      _database = null;
      _activeUserId = null;
      rethrow;
    }
  }

  Future<void> deactivateUser() async {
    await _database?.close();
    _database = null;
    _activeUserId = null;
  }

  Future<void> _migrateLegacyData(Database source, Database destination) async {
    await destination.transaction((transaction) async {
      for (final table in _userDataTables) {
        final rows = await source.query(table);
        for (final row in rows) {
          await transaction.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<Database> _openDatabase(String databaseName) async {
    String databasePath;

    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      databasePath = databaseName;
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;

      final directory = await getApplicationSupportDirectory();

      databasePath = join(directory.path, databaseName);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      final databasesPath = await getDatabasesPath();

      databasePath = join(databasesPath, databaseName);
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

  // Create all tables for a new installation.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute(DatabaseTables.createCategoriesTable);
    await db.execute(DatabaseTables.createProductsTable);
    await db.execute(DatabaseTables.createStaffTable);
    await db.execute(DatabaseTables.createStockMovementsTable);
    await db.execute(DatabaseTables.createPermissionsTable);
    await db.execute(DatabaseTables.createStoreTable);
    await db.execute(DatabaseTables.createUsersTable);

    debugPrint('Database tables created successfully!');
  }

  // Upgrade existing database without deleting old data.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(DatabaseTables.createUsersTable);

      debugPrint('Authentication table created successfully!');
    }

    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE ${DatabaseTables.productsTable}
        ADD COLUMN shopQuantity INTEGER NOT NULL DEFAULT 0
      ''');

      debugPrint('Shop stock column added successfully!');
    }

    if (oldVersion >= 2 && oldVersion < 4) {
      await db.execute('''
        ALTER TABLE ${DatabaseTables.usersTable}
        ADD COLUMN legacyDataMigrated INTEGER NOT NULL DEFAULT 0
      ''');
    }

    if (oldVersion < 5) {
      await db.execute('''
        ALTER TABLE ${DatabaseTables.productsTable}
        ADD COLUMN categoryId INTEGER REFERENCES ${DatabaseTables.categoriesTable} (id)
      ''');
      await db.execute('''
        ALTER TABLE ${DatabaseTables.productsTable}
        ADD COLUMN unit TEXT NOT NULL DEFAULT 'pcs'
      ''');
      await db.execute('''
        INSERT OR IGNORE INTO ${DatabaseTables.categoriesTable} (name)
        SELECT DISTINCT TRIM(category)
        FROM ${DatabaseTables.productsTable}
        WHERE category IS NOT NULL AND TRIM(category) != ''
      ''');
      await db.execute('''
        INSERT OR IGNORE INTO ${DatabaseTables.categoriesTable} (name)
        SELECT 'Uncategorized'
        FROM ${DatabaseTables.productsTable}
        WHERE category IS NULL OR TRIM(category) = ''
        LIMIT 1
      ''');
      await db.execute('''
        UPDATE ${DatabaseTables.productsTable}
        SET categoryId = (
          SELECT id
          FROM ${DatabaseTables.categoriesTable}
          WHERE name = CASE
            WHEN TRIM(${DatabaseTables.productsTable}.category) = ''
              THEN 'Uncategorized'
            ELSE TRIM(${DatabaseTables.productsTable}.category)
          END
        )
        WHERE categoryId IS NULL
      ''');
    }
  }

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    if (_accountDatabase != null) {
      await _accountDatabase!.close();
      _accountDatabase = null;
    }
    _activeUserId = null;
  }

  Future<void> resetActiveUserData() async {
    if (_activeUserId == null) {
      throw StateError('No account is active.');
    }

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseTables.stockMovementsTable);
      await txn.delete(DatabaseTables.permissionsTable);
      await txn.delete(DatabaseTables.productsTable);
      await txn.delete(DatabaseTables.categoriesTable);
      await txn.delete(DatabaseTables.staffTable);
      await txn.delete(DatabaseTables.storeTable);
    });
  }
}
