class DatabaseTables {
  // Database name and version
  static const String databaseName = 'stock_management.db';
  static const int databaseVersion = 5;

  // Products Table
  static const String productsTable = 'products';

  static const String createProductsTable =
      '''
    CREATE TABLE $productsTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      category TEXT NOT NULL,
      categoryId INTEGER NOT NULL REFERENCES $categoriesTable (id),
      unit TEXT NOT NULL DEFAULT 'pcs',
      price REAL NOT NULL,
      quantity INTEGER NOT NULL DEFAULT 0,
      shopQuantity INTEGER NOT NULL DEFAULT 0,
      minimumStock INTEGER NOT NULL DEFAULT 0,
      description TEXT,
      isArchived INTEGER NOT NULL DEFAULT 0
    )
  ''';

  // Categories Table
  static const String categoriesTable = 'categories';

  static const String createCategoriesTable =
      '''
    CREATE TABLE $categoriesTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE
    )
  ''';

  // Staff Table
  static const String staffTable = 'staff';

  static const String createStaffTable =
      '''
    CREATE TABLE $staffTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone TEXT,
      email TEXT,
      role TEXT NOT NULL,
      address TEXT
    )
  ''';

  // Stock Movements Table
  static const String stockMovementsTable = 'stock_movements';

  static const String createStockMovementsTable =
      '''
    CREATE TABLE $stockMovementsTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      productId INTEGER NOT NULL,
      type TEXT NOT NULL,
      quantity INTEGER NOT NULL,
      reason TEXT,
      date TEXT NOT NULL,
      FOREIGN KEY (productId) REFERENCES products (id)
    )
  ''';

  // Employee Permissions Table
  static const String permissionsTable = 'employee_permissions';

  static const String createPermissionsTable =
      '''
    CREATE TABLE $permissionsTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      staffId INTEGER NOT NULL,
      permission TEXT NOT NULL,
      isAllowed INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (staffId) REFERENCES staff (id)
    )
  ''';

  // Store Information Table
  static const String storeTable = 'store_information';

  static const String createStoreTable =
      '''
    CREATE TABLE $storeTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      storeName TEXT,
      ownerName TEXT,
      phone TEXT,
      email TEXT,
      address TEXT,
      city TEXT
    )
  ''';

  // Users / Authentication Table
  static const String usersTable = 'users';

  static const String createUsersTable =
      '''
    CREATE TABLE $usersTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      email TEXT NOT NULL UNIQUE,
      passwordHash TEXT NOT NULL,
      recoveryCodeHash TEXT NOT NULL,
      createdAt TEXT NOT NULL,
      legacyDataMigrated INTEGER NOT NULL DEFAULT 0
    )
  ''';
}
