import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../database/database_tables.dart';

class StockServices {
  Future<Database> get _db async {
    return await DatabaseHelper.instance.database;
  }

  // REMOVE OLD DEFAULT PRODUCTS

  // GET ALL PRODUCTS

  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await _db;

    final rows = await db.rawQuery('''
      SELECT products.*, categories.name AS categoryName
      FROM ${DatabaseTables.productsTable} AS products
      LEFT JOIN ${DatabaseTables.categoriesTable} AS categories
        ON categories.id = products.categoryId
      ORDER BY products.id DESC
    ''');

    return rows
        .map(
          (product) => {
            ...product,
            'category': product['categoryName'] ?? product['category'],
            'unit': product['unit'] ?? 'pcs',
          },
        )
        .toList();
  }

  // ADD PRODUCT

  Future<int> addProduct(Map<String, dynamic> product) async {
    final db = await _db;

    final initialQuantity = (product['quantity'] as num?)?.toInt() ?? 0;
    final category = product['category']?.toString().trim() ?? '';

    if (initialQuantity < 0) {
      throw Exception('Initial quantity cannot be negative.');
    }
    if (category.isEmpty) {
      throw ArgumentError.value(category, 'category', 'Must not be empty.');
    }
    final categoryId = await _getCategoryId(db, category);

    return await db.insert(DatabaseTables.productsTable, {
      'name': product['name'],
      'category': category,
      'categoryId': categoryId,
      'unit': _normalizeUnit(product['unit']),
      'price': product['price'],
      'quantity': initialQuantity,
      'shopQuantity': 0,
      'minimumStock': product['minimumStock'] ?? 0,
      'description': product['description'] ?? '',
      'isArchived': product['archived'] == true ? 1 : 0,
    });
  }

  // UPDATE PRODUCT

  Future<int> updateProduct(int id, Map<String, dynamic> product) async {
    final db = await _db;
    final category = product['category']?.toString().trim() ?? '';
    if (category.isEmpty) {
      throw ArgumentError.value(category, 'category', 'Must not be empty.');
    }
    final categoryId = await _getCategoryId(db, category);

    return await db.update(
      DatabaseTables.productsTable,
      {
        'name': product['name'],
        'category': category,
        'categoryId': categoryId,
        'unit': _normalizeUnit(product['unit']),
        'price': product['price'],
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

    return await db.insert(DatabaseTables.categoriesTable, {
      'name': name,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // DELETE CATEGORY

  Future<bool> deleteCategory(String name) async {
    final db = await _db;
    final categoryId = await _getCategoryId(db, name);

    final products = await db.query(
      DatabaseTables.productsTable,
      where: 'categoryId = ?',
      whereArgs: [categoryId],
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

  Future<int> _getCategoryId(DatabaseExecutor db, String name) async {
    final categories = await db.query(
      DatabaseTables.categoriesTable,
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (categories.isEmpty) {
      throw StateError('Category "$name" does not exist.');
    }
    return (categories.first['id'] as num).toInt();
  }

  String _normalizeUnit(dynamic value) {
    final unit = value?.toString().trim() ?? '';
    if (unit.isEmpty) {
      throw ArgumentError.value(value, 'unit', 'Must not be empty.');
    }
    return unit;
  }

  // SAVE STOCK IN: GODOWN TO SHOP

  Future<void> addStockIn({
    required int productId,
    required int quantity,
    required DateTime date,
    String? supplier,
    String? notes,
  }) async {
    if (quantity <= 0) {
      throw Exception('Stock In quantity must be greater than 0.');
    }

    final db = await _db;

    await db.transaction((txn) async {
      final products = await txn.query(
        DatabaseTables.productsTable,
        columns: ['id', 'quantity', 'shopQuantity'],
        where: 'id = ? AND isArchived = 0',
        whereArgs: [productId],
      );

      if (products.isEmpty) {
        throw Exception('Product not found or archived.');
      }

      final godownQuantity = (products.first['quantity'] as num).toInt();

      final shopQuantity =
          (products.first['shopQuantity'] as num?)?.toInt() ?? 0;

      if (quantity > godownQuantity) {
        throw Exception(
          'Stock In quantity exceeds available Godown stock '
          '($godownQuantity).',
        );
      }

      await txn.update(
        DatabaseTables.productsTable,
        {
          'quantity': godownQuantity - quantity,
          'shopQuantity': shopQuantity + quantity,
        },
        where: 'id = ?',
        whereArgs: [productId],
      );

      final reason = [
        if (supplier != null && supplier.trim().isNotEmpty)
          'Supplier: ${supplier.trim()}',
        if (notes != null && notes.trim().isNotEmpty) 'Notes: ${notes.trim()}',
      ].join(' | ');

      await txn.insert(DatabaseTables.stockMovementsTable, {
        'productId': productId,
        'type': 'IN',
        'quantity': quantity,
        'reason': reason,
        'date': date.toIso8601String(),
      });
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
        products.name AS productName,
        products.unit AS unit
      FROM stock_movements
      INNER JOIN products
        ON products.id = stock_movements.productId
      WHERE stock_movements.type = 'IN'
      ORDER BY stock_movements.id DESC
    ''');
  }

  // SAVE STOCK OUT: SHOP ONLY

  Future<void> addStockOut({
    required int productId,
    required int quantity,
    required DateTime date,
    String? issuedTo,
    String? notes,
  }) async {
    if (quantity <= 0) {
      throw Exception('Stock Out quantity must be greater than 0.');
    }

    final db = await _db;

    await db.transaction((txn) async {
      final products = await txn.query(
        DatabaseTables.productsTable,
        columns: ['id', 'shopQuantity'],
        where: 'id = ? AND isArchived = 0',
        whereArgs: [productId],
      );

      if (products.isEmpty) {
        throw Exception('Product not found or archived.');
      }

      final shopQuantity =
          (products.first['shopQuantity'] as num?)?.toInt() ?? 0;

      if (quantity > shopQuantity) {
        throw Exception(
          'Stock Out quantity exceeds available Shop stock '
          '($shopQuantity).',
        );
      }

      await txn.update(
        DatabaseTables.productsTable,
        {'shopQuantity': shopQuantity - quantity},
        where: 'id = ?',
        whereArgs: [productId],
      );

      final details = [
        if (issuedTo != null && issuedTo.trim().isNotEmpty)
          'Issued to: ${issuedTo.trim()}',
        if (notes != null && notes.trim().isNotEmpty) 'Notes: ${notes.trim()}',
      ].join(' | ');

      await txn.insert(DatabaseTables.stockMovementsTable, {
        'productId': productId,
        'type': 'OUT',
        'quantity': quantity,
        'reason': details,
        'date': date.toIso8601String(),
      });
    });
  }

  // GET STOCK OUT HISTORY

  Future<List<Map<String, dynamic>>> getStockOutEntries() async {
    final db = await _db;

    final entries = await db.rawQuery('''
      SELECT
        stock_movements.id,
        stock_movements.productId,
        stock_movements.quantity,
        stock_movements.reason,
        stock_movements.date,
        products.name AS productName,
        products.unit AS unit
      FROM stock_movements
      INNER JOIN products
        ON products.id = stock_movements.productId
      WHERE stock_movements.type = 'OUT'
      ORDER BY stock_movements.id DESC
    ''');

    return entries.map((entry) {
      final reason = entry['reason']?.toString() ?? '';
      String issuedTo = 'Not specified';

      for (final part in reason.split(' | ')) {
        if (part.startsWith('Issued to: ')) {
          issuedTo = part.replaceFirst('Issued to: ', '');
          break;
        }
      }

      return {...entry, 'issuedTo': issuedTo};
    }).toList();
  }

  // Reverse a saved stock movement and restore the stock balances.
  Future<void> reverseMovement({required int movementId}) async {
    final db = await _db;

    await db.transaction((txn) async {
      final movements = await txn.query(
        DatabaseTables.stockMovementsTable,
        columns: ['id', 'productId', 'type', 'quantity', 'reason', 'date'],
        where: 'id = ?',
        whereArgs: [movementId],
        limit: 1,
      );

      if (movements.isEmpty) {
        throw Exception('Transaction not found.');
      }

      final movement = movements.first;
      final productId = (movement['productId'] as num).toInt();
      final quantity = (movement['quantity'] as num).toInt();
      final type = movement['type']?.toString().toUpperCase();

      if (type != 'IN' && type != 'OUT') {
        throw Exception(
          'Only Stock In and Stock Out transactions can be reversed.',
        );
      }

      final products = await txn.query(
        DatabaseTables.productsTable,
        columns: ['id', 'quantity', 'shopQuantity'],
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (products.isEmpty) {
        throw Exception('Product linked to this transaction was not found.');
      }

      final godownQuantity = (products.first['quantity'] as num).toInt();
      final shopQuantity = (products.first['shopQuantity'] as num).toInt();

      if (type == 'IN') {
        if (shopQuantity < quantity) {
          throw Exception(
            'Cannot reverse this transaction: Shop stock is lower than $quantity.',
          );
        }
        await txn.update(
          DatabaseTables.productsTable,
          {
            'quantity': godownQuantity + quantity,
            'shopQuantity': shopQuantity - quantity,
          },
          where: 'id = ?',
          whereArgs: [productId],
        );
      } else {
        await txn.update(
          DatabaseTables.productsTable,
          {'shopQuantity': shopQuantity + quantity},
          where: 'id = ?',
          whereArgs: [productId],
        );
      }

      await txn.delete(
        DatabaseTables.stockMovementsTable,
        where: 'id = ?',
        whereArgs: [movementId],
      );
    });
  }

  // Reconcile the recorded Shop quantity with a physical count.
  Future<void> reconcilePhysicalStock({
    required int productId,
    required int physicalQuantity,
  }) async {
    if (physicalQuantity < 0) {
      throw Exception('Physical stock cannot be negative.');
    }

    final db = await _db;

    await db.transaction((txn) async {
      final products = await txn.query(
        DatabaseTables.productsTable,
        columns: ['id', 'shopQuantity'],
        where: 'id = ? AND isArchived = 0',
        whereArgs: [productId],
        limit: 1,
      );

      if (products.isEmpty) {
        throw Exception('Product not found or archived.');
      }

      final recordedQuantity = (products.first['shopQuantity'] as num).toInt();
      final difference = physicalQuantity - recordedQuantity;

      await txn.update(
        DatabaseTables.productsTable,
        {'shopQuantity': physicalQuantity},
        where: 'id = ?',
        whereArgs: [productId],
      );

      if (difference != 0) {
        await txn.insert(DatabaseTables.stockMovementsTable, {
          'productId': productId,
          'type': 'ADJUST',
          'quantity': difference.abs(),
          'reason':
              'Physical stock reconciliation: '
              'Recorded $recordedQuantity, Physical $physicalQuantity',
          'date': DateTime.now().toIso8601String(),
        });
      }
    });
  }
}
