import 'dart:convert';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../db/database_helper.dart';
import '../utils/web_download.dart' as web_down;

/// Backup Service Class
/// Handles creating backups of the POS database
class BackupService {
  static const String _backupExtension = '.json';
  
  /// Create a backup of all database data with custom path selection
  /// Returns the path to the backup file if successful, null otherwise
  static Future<String?> createBackupWithCustomPath() async {
    try {
      print('Starting backup creation with custom path...');
      
      // Request storage permissions
      if (!await _requestStoragePermission()) {
        print('Storage permission denied');
        throw Exception('Storage permission denied');
      }
      print('Storage permission granted');

      // Get all data from database
      final db = DatabaseHelper();
      print('Fetching data from database...');
      
      // Fetch all data from all tables
      final products = await db.getAllProducts();
      print('Fetched ${products.length} products');
      
      final sales = await db.getAllSales();
      print('Fetched ${sales.length} sales');
      
      final expenses = await db.getAllExpenses();
      print('Fetched ${expenses.length} expenses');
      
      // Fetch sale items for each sale
      final Map<String, List<Map<String, dynamic>>> saleItemsMap = {};
      for (final sale in sales) {
        final saleItems = await db.getSaleItemsBySaleId(sale['id']);
        saleItemsMap[sale['id'].toString()] = saleItems;
      }
      print('Fetched sale items for ${saleItemsMap.length} sales');

      // Create backup data structure
      final backupData = {
        'version': '1.0',
        'created_at': DateTime.now().toIso8601String(),
        'app_name': 'Quaeva BD',
        'data': {
          'products': products,
          'sales': sales,
          'sale_items': saleItemsMap,
          'expenses': expenses,
        },
      };
      
      if (kIsWeb) {
        final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
        final bytes = utf8.encode(jsonString);
        final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
        web_down.downloadWeb(bytes, 'pos_backup_$timestamp.json');
        return 'downloaded';
      }

      // Try different approaches for file picker
      String? selectedPath = await _getSavePath();
      
      if (selectedPath == null || selectedPath.isEmpty) {
        print('User cancelled backup location selection or file picker failed');
        return null;
      }

      print('Selected path: $selectedPath');

      final backupFile = File(selectedPath);
      print('Creating backup file: ${backupFile.path}');

      // Write backup data to file
      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
      await backupFile.writeAsString(jsonString);
      print('Backup file written successfully');

      // Verify file exists and has content
      if (await backupFile.exists()) {
        final fileSize = await backupFile.length();
        print('Backup file size: $fileSize bytes');
        if (fileSize > 0) {
          return backupFile.path;
        } else {
          throw Exception('Backup file is empty');
        }
      } else {
        throw Exception('Failed to create backup file');
      }
    } catch (e) {
      print('Error creating backup: $e');
      print('Stack trace: ${StackTrace.current}');
      return null;
    }
  }

  /// Get save path using different approaches
  static Future<String?> _getSavePath() async {
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final defaultFileName = 'pos_backup_$timestamp$_backupExtension';

    // Method 1: Try directory picker (more reliable than saveFile on Android)
    try {
      print('Trying directory picker...');
      String? selectedDirectory = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select Folder to Save Backup',
      );
      
      if (selectedDirectory != null && selectedDirectory.isNotEmpty) {
        print('Directory picker succeeded: $selectedDirectory');
        final fullPath = '$selectedDirectory/$defaultFileName';
        return fullPath;
      }
    } catch (e) {
      print('Directory picker failed: $e');
    }

    // Method 2: Try saveFile dialog
    try {
      print('Trying saveFile dialog...');
      String? selectedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Backup File',
        fileName: defaultFileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      
      if (selectedPath != null && selectedPath.isNotEmpty) {
        print('saveFile dialog succeeded: $selectedPath');
        if (!selectedPath.endsWith(_backupExtension)) {
          selectedPath += _backupExtension;
        }
        return selectedPath;
      }
    } catch (e) {
      print('saveFile dialog failed: $e');
    }

    // Method 3: Fallback to Downloads directory
    try {
      print('Falling back to Downloads directory...');
      final downloadsDir = await getDownloadsDirectory();
      if (downloadsDir != null) {
        final backupPath = '${downloadsDir.path}/$defaultFileName';
        print('Using Downloads fallback: $backupPath');
        return backupPath;
      }
    } catch (e) {
      print('Downloads fallback failed: $e');
    }

    // Method 4: Fallback to app documents directory
    try {
      print('Falling back to Documents directory...');
      final documentsDir = await getApplicationDocumentsDirectory();
      final backupPath = '${documentsDir.path}/$defaultFileName';
      print('Using Documents fallback: $backupPath');
      return backupPath;
    } catch (e) {
      print('Documents fallback failed: $e');
    }

    print('All file picker methods failed');
    return null;
  }

  /// Create a backup of all database data
  /// Returns the path to the backup file if successful, null otherwise
  static Future<String?> createBackup() async {
    try {
      print('Starting backup creation...');
      
      // Request storage permissions
      if (!await _requestStoragePermission()) {
        print('Storage permission denied');
        throw Exception('Storage permission denied');
      }
      print('Storage permission granted');

      // Get backup directory
      final backupDir = await _getBackupDirectory();
      print('Backup directory: ${backupDir.path}');
      
      // Ensure directory exists
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
        print('Created backup directory');
      }

      // Get all data from database
      final db = DatabaseHelper();
      print('Fetching data from database...');
      
      // Fetch all data from all tables
      final products = await db.getAllProducts();
      print('Fetched ${products.length} products');
      
      final sales = await db.getAllSales();
      print('Fetched ${sales.length} sales');
      
      final expenses = await db.getAllExpenses();
      print('Fetched ${expenses.length} expenses');
      
      // Fetch sale items for each sale
      final Map<String, List<Map<String, dynamic>>> saleItemsMap = {};
      for (final sale in sales) {
        final saleItems = await db.getSaleItemsBySaleId(sale['id']);
        saleItemsMap[sale['id'].toString()] = saleItems;
      }
      print('Fetched sale items for ${saleItemsMap.length} sales');

      // Create backup data structure
      final backupData = {
        'version': '1.0',
        'created_at': DateTime.now().toIso8601String(),
        'app_name': 'Quaeva BD',
        'data': {
          'products': products,
          'sales': sales,
          'sale_items': saleItemsMap,
          'expenses': expenses,
        },
      };

      if (kIsWeb) {
        final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
        final bytes = utf8.encode(jsonString);
        final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
        web_down.downloadWeb(bytes, 'pos_backup_$timestamp.json');
        return 'downloaded';
      }

      // Create backup file
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final fileName = 'pos_backup_$timestamp$_backupExtension';
      final backupFile = File('${backupDir.path}/$fileName');
      print('Creating backup file: ${backupFile.path}');

      // Write backup data to file
      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);
      await backupFile.writeAsString(jsonString);
      print('Backup file written successfully');

      // Verify file exists and has content
      if (await backupFile.exists()) {
        final fileSize = await backupFile.length();
        print('Backup file size: $fileSize bytes');
        if (fileSize > 0) {
          return backupFile.path;
        } else {
          throw Exception('Backup file is empty');
        }
      } else {
        throw Exception('Failed to create backup file');
      }
    } catch (e) {
      print('Error creating backup: $e');
      print('Stack trace: ${StackTrace.current}');
      return null;
    }
  }

  /// Share backup file
  static Future<bool> shareBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found');
      }

      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'POS Database Backup',
        text: 'Quaeva BD database backup created on ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now())}',
      );

      return true;
    } catch (e) {
      print('Error sharing backup: $e');
      return false;
    }
  }

  /// Get list of all backup files
  static Future<List<File>> getBackupFiles() async {
    if (kIsWeb) return []; // dart:io listing not supported on web
    try {
      final backupDir = await _getBackupDirectory();
      final files = await backupDir.list().toList();
      
      return files
          .whereType<File>()
          .where((file) => file.path.endsWith(_backupExtension))
          .toList()
        ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    } catch (e) {
      print('Error getting backup files: $e');
      return [];
    }
  }

  /// Delete backup file
  static Future<bool> deleteBackup(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting backup: $e');
      return false;
    }
  }

  /// Get backup directory
  static Future<Directory> _getBackupDirectory() async {
    Directory? backupDir;
    
    if (kIsWeb) {
      // For web, use a virtual path
      return Directory('POS_Backups');
    }
    
    if (Platform.isAndroid) {
      // For Android, use the Downloads directory
      final directory = await getDownloadsDirectory();
      if (directory != null) {
        backupDir = Directory('${directory.path}/POS_Backups');
      }
    } else if (Platform.isWindows) {
      // For Windows, use Documents directory
      final directory = await getApplicationDocumentsDirectory();
      backupDir = Directory('${directory.path}/POS_Backups');
    } else if (Platform.isIOS) {
      // For iOS, use application documents directory
      final directory = await getApplicationDocumentsDirectory();
      backupDir = Directory('${directory.path}/POS_Backups');
    } else {
      // Fallback for other platforms
      final directory = await getApplicationDocumentsDirectory();
      backupDir = Directory('${directory.path}/POS_Backups');
    }
    
    // Ensure backup directory exists
    if (backupDir != null) {
      try {
        if (!await backupDir.exists()) {
          await backupDir.create(recursive: true);
          print('Created backup directory: ${backupDir.path}');
        }
        return backupDir;
      } catch (e) {
        print('Error creating backup directory: $e');
        // Fallback to temp directory
        final tempDir = Directory.systemTemp;
        final fallbackDir = Directory('${tempDir.path}/POS_Backups');
        if (!await fallbackDir.exists()) {
          await fallbackDir.create(recursive: true);
        }
        print('Using fallback directory: ${fallbackDir.path}');
        return fallbackDir;
      }
    }
    
    // Final fallback
    final tempDir = Directory.systemTemp;
    final fallbackDir = Directory('${tempDir.path}/POS_Backups');
    if (!await fallbackDir.exists()) {
      await fallbackDir.create(recursive: true);
    }
    return fallbackDir;
  }

  /// Request storage permission
  static Future<bool> _requestStoragePermission() async {
    try {
      if (kIsWeb) return true;
      
      if (Platform.isAndroid) {
        // For Android 13+ (API 33+), request media permissions
        final photosPermission = await Permission.photos.request();
        final storagePermission = await Permission.storage.request();
        
        print('Photos permission: $photosPermission');
        print('Storage permission: $storagePermission');
        
        if (photosPermission.isGranted || storagePermission.isGranted) {
          return true;
        }
        
        // Try requesting manage external storage for newer Android versions
        if (await Permission.manageExternalStorage.request().isGranted) {
          return true;
        }
        
        print('Storage permission denied');
        return false;
      } else if (Platform.isIOS) {
        // iOS doesn't require explicit storage permission for app documents
        return true;
      } else if (Platform.isWindows) {
        // Windows doesn't require special permissions for app documents
        return true;
      }
      return true;
    } catch (e) {
      print('Error requesting storage permission: $e');
      return false;
    }
  }

  /// Get backup file info
  static Future<Map<String, dynamic>?> getBackupInfo(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return null;
      }

      final stat = await file.stat();
      final content = await file.readAsString();
      final data = jsonDecode(content);

      return {
        'file_path': filePath,
        'file_name': file.path.split('/').last,
        'file_size': stat.size,
        'created_at': data['created_at'] ?? stat.modified.toIso8601String(),
        'version': data['version'] ?? 'Unknown',
        'app_name': data['app_name'] ?? 'Unknown',
        'products_count': data['data']?['products']?.length ?? 0,
        'sales_count': data['data']?['sales']?.length ?? 0,
        'expenses_count': data['data']?['expenses']?.length ?? 0,
      };
    } catch (e) {
      print('Error reading backup info: $e');
      return null;
    }
  }
}
