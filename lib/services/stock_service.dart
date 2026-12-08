
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../database/database_tables.dart';

class StockServices {
  Future<Database> get _db async {
    return await DatabaseHelper.instance.database;
  }

  // GET ALL PRODUCTS

  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await _db;

    return await db.query(
      DatabaseTables.productsTable,
      orderBy: 'id DESC',
    );
  }

  // ADD PRODUCT

 Future<int> addProduct(Map<String, dynamic> product) async {
  final db = await _db;

  return await db.insert(
    DatabaseTables.productsTable,
    {
      'name': product['name'],
      'category': product['category'],
      'price': product['price'],

      // New product always starts with zero stock.
      'quantity': 0,

      'minimumStock': product['minimumStock'] ?? 0,
      'description': product['description'] ?? '',
      'isArchived': product['archived'] == true ? 1 : 0,
    },
  );
}
  // UPDATE PRODUCT

 Future<int> updateProduct(
  int id,
  Map<String, dynamic> product,
) async {
  final db = await _db;

  return await db.update(
    DatabaseTables.productsTable,
    {
      'name': product['name'],
      'category': product['category'],
      'price': product['price'],

      // Quantity is not changed while editing product.
      'minimumStock': product['minimumStock'] ?? 0,
      'description': product['description'] ?? '',
    },
    where: 'id = ?',
    whereArgs: [id],
  );
}
  // ARCHIVE PRODUCT

  Future<int> archiveProduct(int id) async {
    final db = await _db;

    return await db.update(
      DatabaseTables.productsTable,
      {'isArchived': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // RESTORE PRODUCT

  Future<int> restoreProduct(int id) async {
    final db = await _db;

    return await db.update(
      DatabaseTables.productsTable,
      {'isArchived': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE PRODUCT

  Future<int> deleteProduct(int id) async {
    final db = await _db;

    return await db.delete(
      DatabaseTables.productsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // GET CATEGORIES

  Future<List<String>> getCategories() async {
    final db = await _db;

    final result = await db.query(
      DatabaseTables.categoriesTable,
      orderBy: 'name ASC',
    );

    return result.map((item) => item['name'] as String).toList();
  }

  // ADD CATEGORY

  Future<int> addCategory(String name) async {
    final db = await _db;

    return await db.insert(
      DatabaseTables.categoriesTable,
      {'name': name},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // DELETE CATEGORY

  Future<bool> deleteCategory(String name) async {
    final db = await _db;

    final products = await db.query(
      DatabaseTables.productsTable,
      where: 'category = ?',
      whereArgs: [name],
      limit: 1,
    );

    if (products.isNotEmpty) {
      return false;
    }

    await db.delete(
      DatabaseTables.categoriesTable,
      where: 'name = ?',
      whereArgs: [name],
    );

    return true;
  }

  // SAVE STOCK IN

  Future<void> addStockIn({
    required int productId,
    required int quantity,
    required DateTime date,
    String? supplier,
    String? notes,
  }) async {
    final db = await _db;

    await db.transaction((txn) async {
      final products = await txn.query(
        DatabaseTables.productsTable,
        columns: ['id', 'quantity'],
        where: 'id = ? AND isArchived = 0',
        whereArgs: [productId],
      );

      if (products.isEmpty) {
        throw Exception('Product not found or archived.');
      }

      final currentQuantity = products.first['quantity'] as int;

      await txn.update(
        DatabaseTables.productsTable,
        {
          'quantity': currentQuantity + quantity,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      final reason = [
        if (supplier != null && supplier.isNotEmpty)
          'Supplier: $supplier',
        if (notes != null && notes.isNotEmpty)
          'Notes: $notes',
      ].join(' | ');

      await txn.insert(
        DatabaseTables.stockMovementsTable,
        {
          'productId': productId,
          'type': 'IN',
          'quantity': quantity,
          'reason': reason,
          'date': date.toIso8601String(),
        },
      );
    });
  }

  // GET STOCK IN HISTORY

  Future<List<Map<String, dynamic>>> getStockInEntries() async {
    final db = await _db;

    return await db.rawQuery('''
      SELECT
        stock_movements.id,
        stock_movements.productId,
        stock_movements.quantity,
        stock_movements.reason,
        stock_movements.date,
        products.name AS productName
      FROM stock_movements
      INNER JOIN products
        ON products.id = stock_movements.productId
      WHERE stock_movements.type = 'IN'
      ORDER BY stock_movements.id DESC
    ''');
  }

  // SAVE STOCK OUT

  Future<void> addStockOut({
    required int productId,
    required int quantity,
    required DateTime date,
    String? issuedTo,
    String? notes,
  }) async {
    final db = await _db;

    await db.transaction((txn) async {
      final products = await txn.query(
        DatabaseTables.productsTable,
        columns: ['id', 'quantity'],
        where: 'id = ? AND isArchived = 0',
        whereArgs: [productId],
      );

      if (products.isEmpty) {
        throw Exception('Product not found or archived.');
      }

      final currentQuantity = products.first['quantity'] as int;

      if (quantity > currentQuantity) {
        throw Exception('Stock Out quantity exceeds available stock.');
      }

      await txn.update(
        DatabaseTables.productsTable,
        {
          'quantity': currentQuantity - quantity,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      // Save only Issued To and Notes.
      // Reason selection has been removed.

      final details = [
        if (issuedTo != null && issuedTo.isNotEmpty)
          'Issued to: $issuedTo',
        if (notes != null && notes.isNotEmpty)
          'Notes: $notes',
      ].join(' | ');

      await txn.insert(
        DatabaseTables.stockMovementsTable,
        {
          'productId': productId,
          'type': 'OUT',
          'quantity': quantity,
          'reason': details,
          'date': date.toIso8601String(),
        },
      );
    });
  }

  // GET STOCK OUT HISTORY

  Future<List<Map<String, dynamic>>> getStockOutEntries() async {
    final db = await _db;

    return await db.rawQuery('''
      SELECT
        stock_movements.id,
        stock_movements.productId,
        stock_movements.quantity,
        stock_movements.reason,
        stock_movements.date,
        products.name AS productName
      FROM stock_movements
      INNER JOIN products
        ON products.id = stock_movements.productId
      WHERE stock_movements.type = 'OUT'
      ORDER BY stock_movements.id DESC
    ''');
  }
}
