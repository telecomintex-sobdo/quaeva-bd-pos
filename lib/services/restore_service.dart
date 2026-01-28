import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../db/database_helper.dart';

/// Restore Service Class
/// Handles restoring database data from backup files
class RestoreService {
  
  /// Pick backup file from device storage
  /// Returns the path to the selected file, null if cancelled
  static Future<String?> pickBackupFile() async {
    try {
      // Request storage permissions
      if (!await _requestStoragePermission()) {
        throw Exception('Storage permission denied');
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: 'Select POS Backup File',
      );

      return result?.files.single.path;
    } catch (e) {
      print('Error picking backup file: $e');
      return null;
    }
  }

  /// Restore database from backup file
  /// Returns true if successful, false otherwise
  static Future<bool> restoreFromBackup(String filePath) async {
    try {
      // Validate backup file
      final validation = await validateBackupFile(filePath);
      if (!validation['isValid']) {
        throw Exception(validation['error'] ?? 'Invalid backup file');
      }

      // Read backup data
      final file = File(filePath);
      final content = await file.readAsString();
      final backupData = jsonDecode(content);

      // Get database instance
      final db = DatabaseHelper();
      final database = await db.database;

      // Begin transaction
      await database.transaction((txn) async {
        // Clear existing data (in reverse order of dependencies)
        await txn.delete(DatabaseHelper.tableSaleItems);
        await txn.delete(DatabaseHelper.tableSales);
        await txn.delete(DatabaseHelper.tableExpenses);
        await txn.delete(DatabaseHelper.tableProducts);

        // Restore products
        final products = backupData['data']['products'] as List<dynamic>;
        for (final product in products) {
          await txn.insert(DatabaseHelper.tableProducts, Map<String, dynamic>.from(product));
        }

        // Restore sales
        final sales = backupData['data']['sales'] as List<dynamic>;
        for (final sale in sales) {
          await txn.insert(DatabaseHelper.tableSales, Map<String, dynamic>.from(sale));
        }

        // Restore sale items
        final saleItemsMap = backupData['data']['sale_items'] as Map<String, dynamic>;
        for (final entry in saleItemsMap.entries) {
          final saleId = int.parse(entry.key);
          final saleItems = entry.value as List<dynamic>;
          
          for (final saleItem in saleItems) {
            final itemData = Map<String, dynamic>.from(saleItem);
            // Ensure the sale_id matches the restored sale
            itemData['sale_id'] = saleId;
            await txn.insert(DatabaseHelper.tableSaleItems, itemData);
          }
        }

        // Restore expenses
        final expenses = backupData['data']['expenses'] as List<dynamic>;
        for (final expense in expenses) {
          await txn.insert(DatabaseHelper.tableExpenses, Map<String, dynamic>.from(expense));
        }
      });

      return true;
    } catch (e) {
      print('Error restoring backup: $e');
      return false;
    }
  }

  /// Validate backup file structure and content
  /// Returns validation result with isValid flag and error message if any
  static Future<Map<String, dynamic>> validateBackupFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return {
          'isValid': false,
          'error': 'Backup file does not exist',
        };
      }

      // Check file extension
      if (!filePath.endsWith('.json')) {
        return {
          'isValid': false,
          'error': 'Invalid file format. Expected .json file',
        };
      }

      // Read and parse JSON
      final content = await file.readAsString();
      final backupData = jsonDecode(content);

      // Validate required fields
      if (!backupData.containsKey('version') ||
          !backupData.containsKey('created_at') ||
          !backupData.containsKey('data')) {
        return {
          'isValid': false,
          'error': 'Invalid backup file structure',
        };
      }

      // Validate data structure
      final data = backupData['data'];
      if (!data.containsKey('products') ||
          !data.containsKey('sales') ||
          !data.containsKey('sale_items') ||
          !data.containsKey('expenses')) {
        return {
          'isValid': false,
          'error': 'Missing required data sections in backup file',
        };
      }

      // Validate data types
      if (data['products'] is! List ||
          data['sales'] is! List ||
          data['sale_items'] is! Map ||
          data['expenses'] is! List) {
        return {
          'isValid': false,
          'error': 'Invalid data format in backup file',
        };
      }

      // Validate product data structure
      final products = data['products'] as List<dynamic>;
      for (final product in products) {
        if (!_validateProductStructure(product)) {
          return {
            'isValid': false,
            'error': 'Invalid product data structure in backup file',
          };
        }
      }

      // Validate sale data structure
      final sales = data['sales'] as List<dynamic>;
      for (final sale in sales) {
        if (!_validateSaleStructure(sale)) {
          return {
            'isValid': false,
            'error': 'Invalid sale data structure in backup file',
          };
        }
      }

      // Validate expense data structure
      final expenses = data['expenses'] as List<dynamic>;
      for (final expense in expenses) {
        if (!_validateExpenseStructure(expense)) {
          return {
            'isValid': false,
            'error': 'Invalid expense data structure in backup file',
          };
        }
      }

      return {
        'isValid': true,
        'backupInfo': {
          'version': backupData['version'],
          'created_at': backupData['created_at'],
          'app_name': backupData['app_name'] ?? 'Unknown',
          'products_count': products.length,
          'sales_count': sales.length,
          'expenses_count': expenses.length,
        }
      };
    } catch (e) {
      return {
        'isValid': false,
        'error': 'Error reading backup file: $e',
      };
    }
  }

  /// Validate product data structure
  static bool _validateProductStructure(dynamic product) {
    if (product is! Map<String, dynamic>) return false;
    
    final requiredFields = [
      'name', 'purchase_price', 'sell_price', 'stock'
    ];
    
    for (final field in requiredFields) {
      if (!product.containsKey(field)) return false;
    }
    
    return true;
  }

  /// Validate sale data structure
  static bool _validateSaleStructure(dynamic sale) {
    if (sale is! Map<String, dynamic>) return false;
    
    final requiredFields = [
      'date', 'subtotal', 'vat_amount', 'total', 'payment_method'
    ];
    
    for (final field in requiredFields) {
      if (!sale.containsKey(field)) return false;
    }
    
    return true;
  }

  /// Validate expense data structure
  static bool _validateExpenseStructure(dynamic expense) {
    if (expense is! Map<String, dynamic>) return false;
    
    final requiredFields = [
      'title', 'amount', 'date'
    ];
    
    for (final field in requiredFields) {
      if (!expense.containsKey(field)) return false;
    }
    
    return true;
  }

  /// Request storage permission
  static Future<bool> _requestStoragePermission() async {
    if (kIsWeb) return true;
    
    if (Platform.isAndroid) {
      // For Android 13+ (API 33+), request media permissions
      if (await Permission.photos.request().isGranted ||
          await Permission.storage.request().isGranted) {
        return true;
      }
      return false;
    } else if (Platform.isIOS) {
      // iOS doesn't require explicit storage permission for app documents
      return true;
    }
    return true;
  }

  /// Get backup preview without restoring
  /// Returns summary of backup data
  static Future<Map<String, dynamic>?> getBackupPreview(String filePath) async {
    try {
      final validation = await validateBackupFile(filePath);
      if (!validation['isValid']) {
        return null;
      }

      final file = File(filePath);
      final content = await file.readAsString();
      final backupData = jsonDecode(content);

      return {
        'file_info': {
          'path': filePath,
          'name': file.path.split('/').last,
          'size': await file.length(),
          'created_at': backupData['created_at'],
          'version': backupData['version'],
          'app_name': backupData['app_name'] ?? 'Unknown',
        },
        'data_summary': {
          'products_count': backupData['data']['products']?.length ?? 0,
          'sales_count': backupData['data']['sales']?.length ?? 0,
          'expenses_count': backupData['data']['expenses']?.length ?? 0,
          'sale_items_count': _countSaleItems(backupData['data']['sale_items']),
        },
        'sample_data': {
          'products': _getSampleData(backupData['data']['products'], 3),
          'sales': _getSampleData(backupData['data']['sales'], 3),
          'expenses': _getSampleData(backupData['data']['expenses'], 3),
        }
      };
    } catch (e) {
      print('Error getting backup preview: $e');
      return null;
    }
  }

  /// Count total sale items
  static int _countSaleItems(dynamic saleItemsMap) {
    if (saleItemsMap is! Map) return 0;
    
    int total = 0;
    for (final entry in saleItemsMap.values) {
      if (entry is List) {
        total += entry.length;
      }
    }
    return total;
  }

  /// Get sample data from list
  static List<dynamic> _getSampleData(dynamic data, int maxItems) {
    if (data is! List) return [];
    
    final sample = <dynamic>[];
    for (int i = 0; i < data.length && i < maxItems; i++) {
      sample.add(data[i]);
    }
    return sample;
  }
}
