import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'db_factory.dart' if (dart.library.html) 'db_factory_web.dart';

/// Database Helper Class
/// This class manages all SQLite database operations for the POS app
/// including creating tables, inserting, updating, and deleting data
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  // Database name and version
  static const String _dbName = 'pos_database.db';
  static const int _dbVersion = 3;

  // Table names
  static const String tableProducts = 'products';
  static const String tableSales = 'sales';
  static const String tableSaleItems = 'sale_items';
  static const String tableExpenses = 'expenses';

  // Products table columns
  static const String colProductId = 'id';
  static const String colProductName = 'name';
  static const String colProductBarcode = 'barcode';
  static const String colProductPurchasePrice = 'purchase_price';
  static const String colProductSellPrice = 'sell_price';
  static const String colProductStock = 'stock';

  // Sales table columns
  static const String colSaleId = 'id';
  static const String colSaleDate = 'date';
  static const String colSaleSubtotal = 'subtotal';
  static const String colSaleVatAmount = 'vat_amount';
  static const String colSaleTotal = 'total';
  static const String colSaleProfit = 'profit';
  static const String colSalePaymentMethod = 'payment_method';

  // Sale Items table columns
  static const String colSaleItemId = 'id';
  static const String colSaleItemSaleId = 'sale_id';
  static const String colSaleItemProductId = 'product_id';
  static const String colSaleItemQuantity = 'quantity';
  static const String colSaleItemPrice = 'price';
  static const String colSaleItemProductName = 'product_name';

  // Expenses table columns
  static const String colExpenseId = 'id';
  static const String colExpenseTitle = 'title';
  static const String colExpenseAmount = 'amount';
  static const String colExpenseDate = 'date';

  // Singleton pattern
  DatabaseHelper._internal();

  factory DatabaseHelper() => _instance;

  /// Get database instance
  /// Creates the database if it doesn't exist
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize the database
  Future<Database> _initDatabase() async {
    String path;
    if (kIsWeb) {
      path = _dbName; // Just the name for web
    } else {
      path = join(await getDatabasesPath(), _dbName);
    }
    
    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create all tables when database is first created
  Future<void> _onCreate(Database db, int version) async {
    // Create products table
    await db.execute('''
      CREATE TABLE $tableProducts (
        $colProductId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colProductName TEXT NOT NULL,
        $colProductBarcode TEXT UNIQUE,
        $colProductPurchasePrice REAL NOT NULL,
        $colProductSellPrice REAL NOT NULL,
        $colProductStock INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Create sales table
    await db.execute('''
      CREATE TABLE $tableSales (
        $colSaleId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colSaleDate TEXT NOT NULL,
        $colSaleSubtotal REAL NOT NULL,
        $colSaleVatAmount REAL NOT NULL,
        $colSaleTotal REAL NOT NULL,
        $colSaleProfit REAL DEFAULT 0,
        $colSalePaymentMethod TEXT NOT NULL
      )
    ''');

    // Create sale items table
    await db.execute('''
      CREATE TABLE $tableSaleItems (
        $colSaleItemId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colSaleItemSaleId INTEGER NOT NULL,
        $colSaleItemProductId INTEGER NOT NULL,
        $colSaleItemQuantity INTEGER NOT NULL,
        $colSaleItemPrice REAL NOT NULL,
        $colSaleItemProductName TEXT,
        FOREIGN KEY ($colSaleItemSaleId) REFERENCES $tableSales ($colSaleId),
        FOREIGN KEY ($colSaleItemProductId) REFERENCES $tableProducts ($colProductId)
      )
    ''');

    // Create expenses table
    await db.execute('''
      CREATE TABLE $tableExpenses (
        $colExpenseId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colExpenseTitle TEXT NOT NULL,
        $colExpenseAmount REAL NOT NULL,
        $colExpenseDate TEXT NOT NULL
      )
    ''');

    print('All tables created successfully');
  }

  /// Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Add upgrade logic here when database version changes
    print('Database upgraded from version $oldVersion to $newVersion');
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $tableSales ADD COLUMN $colSaleProfit REAL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE $tableSaleItems ADD COLUMN $colSaleItemProductName TEXT');
    }
  }

  /// Close the database
  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }

  // ==================== PRODUCTS CRUD OPERATIONS ====================

  /// Insert a new product
  Future<int> insertProduct(Map<String, dynamic> product) async {
    final db = await database;
    return await db.insert(tableProducts, product);
  }

  /// Get all products
  Future<List<Map<String, dynamic>>> getAllProducts() async {
    final db = await database;
    return await db.query(tableProducts, orderBy: colProductName);
  }

  /// Get product by ID
  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;
    final results = await db.query(
      tableProducts,
      where: '$colProductId = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Get product by barcode
  Future<Map<String, dynamic>?> getProductByBarcode(String barcode) async {
    final db = await database;
    final results = await db.query(
      tableProducts,
      where: '$colProductBarcode = ?',
      whereArgs: [barcode],
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Get product by name (case insensitive)
  Future<Map<String, dynamic>?> getProductByName(String name) async {
    final db = await database;
    final results = await db.query(
      tableProducts,
      where: 'LOWER($colProductName) = ?',
      whereArgs: [name.toLowerCase().trim()],
    );
    return results.isNotEmpty ? results.first : null;
  }

  /// Update product
  Future<int> updateProduct(Map<String, dynamic> product) async {
    final db = await database;
    return await db.update(
      tableProducts,
      product,
      where: '$colProductId = ?',
      whereArgs: [product[colProductId]],
    );
  }

  /// Delete product
  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete(
      tableProducts,
      where: '$colProductId = ?',
      whereArgs: [id],
    );
  }

  /// Search products by name
  Future<List<Map<String, dynamic>>> searchProducts(String query) async {
    final db = await database;
    return await db.query(
      tableProducts,
      where: '$colProductName LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: colProductName,
    );
  }

  // ==================== SALES CRUD OPERATIONS ====================

  /// Insert a new sale
  Future<int> insertSale(Map<String, dynamic> sale) async {
    final db = await database;
    return await db.insert(tableSales, sale);
  }

  /// Get all sales
  Future<List<Map<String, dynamic>>> getAllSales() async {
    final db = await database;
    return await db.query(tableSales, orderBy: '$colSaleDate DESC');
  }

  /// Get sales by date range
  Future<List<Map<String, dynamic>>> getSalesByDateRange(String startDate, String endDate) async {
    final db = await database;
    return await db.query(
      tableSales,
      where: '$colSaleDate BETWEEN ? AND ?',
      whereArgs: [startDate, endDate],
      orderBy: '$colSaleDate DESC',
    );
  }

  /// Delete sale
  Future<int> deleteSale(int id) async {
    final db = await database;
    // Delete sale items first (manual cascade)
    await db.delete(
      tableSaleItems,
      where: '$colSaleItemSaleId = ?',
      whereArgs: [id],
    );
    // Then delete the sale
    return await db.delete(
      tableSales,
      where: '$colSaleId = ?',
      whereArgs: [id],
    );
  }

  // ==================== SALE ITEMS CRUD OPERATIONS ====================

  /// Insert sale items
  Future<int> insertSaleItem(Map<String, dynamic> saleItem) async {
    final db = await database;
    return await db.insert(tableSaleItems, saleItem);
  }

  /// Get sale items by sale ID with product details
  Future<List<Map<String, dynamic>>> getSaleItemsBySaleId(int saleId) async {
    final db = await database;
    // We use LEFT JOIN so that if a product is deleted, we still get the sale item.
    // We COALESCE the name from the products table as a fallback for older records.
    return await db.rawQuery('''
      SELECT si.*, COALESCE(si.$colSaleItemProductName, p.$colProductName) as product_name 
      FROM $tableSaleItems si
      LEFT JOIN $tableProducts p ON si.$colSaleItemProductId = p.$colProductId
      WHERE si.$colSaleItemSaleId = ?
    ''', [saleId]);
  }

  // ==================== EXPENSES CRUD OPERATIONS ====================

  /// Insert a new expense
  Future<int> insertExpense(Map<String, dynamic> expense) async {
    final db = await database;
    return await db.insert(tableExpenses, expense);
  }

  /// Get all expenses
  Future<List<Map<String, dynamic>>> getAllExpenses() async {
    final db = await database;
    return await db.query(tableExpenses, orderBy: '$colExpenseDate DESC');
  }

  /// Update expense
  Future<int> updateExpense(Map<String, dynamic> expense) async {
    final db = await database;
    return await db.update(
      tableExpenses,
      expense,
      where: '$colExpenseId = ?',
      whereArgs: [expense[colExpenseId]],
    );
  }

  /// Delete expense
  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete(
      tableExpenses,
      where: '$colExpenseId = ?',
      whereArgs: [id],
    );
  }

  /// Get expenses by date range
  Future<List<Map<String, dynamic>>> getExpensesByDateRange(String startDate, String endDate) async {
    final db = await database;
    return await db.query(
      tableExpenses,
      where: '$colExpenseDate BETWEEN ? AND ?',
      whereArgs: [startDate, endDate],
      orderBy: '$colExpenseDate DESC',
    );
  }
}
