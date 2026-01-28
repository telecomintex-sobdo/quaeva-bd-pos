import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../db/database_helper.dart';
import '../models/expense.dart';

/// Settings Provider
/// Manages app settings and preferences
/// Handles VAT settings and other configuration
class SettingsProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Expense> _expenses = [];
  bool _isLoading = false;
  String? _error;

  // VAT Settings
  bool _vatEnabled = true;
  double _vatPercentage = 15.0; // Default VAT for Bangladesh

  // Shop Settings
  String _shopName = 'My Shop';
  String _shopAddress = '';
  String _shopPhone = '';
  String _shopLogoPath = '';

  // Getters
  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get vatEnabled => _vatEnabled;
  double get vatPercentage => _vatPercentage;
  String get shopName => _shopName;
  String get shopAddress => _shopAddress;
  String get shopPhone => _shopPhone;
  String get shopLogoPath => _shopLogoPath;

  /// Load settings from SharedPreferences
  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _vatEnabled = prefs.getBool('vat_enabled') ?? true;
      _vatPercentage = prefs.getDouble('vat_percentage') ?? 15.0;
      _shopName = prefs.getString('shop_name') ?? 'My Shop';
      _shopAddress = prefs.getString('shop_address') ?? '';
      _shopPhone = prefs.getString('shop_phone') ?? '';
      _shopLogoPath = prefs.getString('shop_logo_path') ?? '';
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load settings: $e';
    }
  }

  /// Save VAT enabled setting
  Future<bool> saveVatEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('vat_enabled', enabled);
      _vatEnabled = enabled;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save VAT setting: $e';
      return false;
    }
  }

  /// Save VAT percentage setting
  Future<bool> saveVatPercentage(double percentage) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('vat_percentage', percentage);
      _vatPercentage = percentage;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save VAT percentage: $e';
      return false;
    }
  }

  /// Save shop name
  Future<bool> saveShopName(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('shop_name', name);
      _shopName = name;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save shop name: $e';
      return false;
    }
  }

  /// Save shop address
  Future<bool> saveShopAddress(String address) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('shop_address', address);
      _shopAddress = address;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save shop address: $e';
      return false;
    }
  }

  /// Save shop phone
  Future<bool> saveShopPhone(String phone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('shop_phone', phone);
      _shopPhone = phone;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save shop phone: $e';
      return false;
    }
  }

  /// Save shop logo path
  Future<bool> saveShopLogoPath(String path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('shop_logo_path', path);
      _shopLogoPath = path;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save shop logo: $e';
      return false;
    }
  }

  /// Update VAT settings (both enabled and percentage)
  Future<bool> updateVatSettings({bool? enabled, double? percentage}) async {
    bool success = true;
    
    if (enabled != null) {
      success = await saveVatEnabled(enabled) && success;
    }
    
    if (percentage != null) {
      success = await saveVatPercentage(percentage) && success;
    }
    
    return success;
  }

  /// Update shop information
  Future<bool> updateShopInfo({
    String? name,
    String? address,
    String? phone,
    String? logoPath,
  }) async {
    bool success = true;
    
    if (name != null) {
      success = await saveShopName(name) && success;
    }
    
    if (address != null) {
      success = await saveShopAddress(address) && success;
    }
    
    if (phone != null) {
      success = await saveShopPhone(phone) && success;
    }

    if (logoPath != null) {
      success = await saveShopLogoPath(logoPath) && success;
    }
    
    return success;
  }

  // ==================== EXPENSE MANAGEMENT ====================

  /// Load all expenses from database
  Future<void> loadExpenses() async {
    _setLoading(true);
    try {
      final expenseMaps = await _dbHelper.getAllExpenses();
      _expenses = expenseMaps.map((map) => Expense.fromMap(map)).toList();
      _error = null;
    } catch (e) {
      _error = 'Failed to load expenses: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Add a new expense
  Future<bool> addExpense(Expense expense) async {
    _setLoading(true);
    try {
      final id = await _dbHelper.insertExpense(expense.toMap());
      expense.id = id;
      _expenses.insert(0, expense); // Add to beginning
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to add expense: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Update an existing expense
  Future<bool> updateExpense(Expense expense) async {
    _setLoading(true);
    try {
      await _dbHelper.updateExpense(expense.toMap());
      final index = _expenses.indexWhere((e) => e.id == expense.id);
      if (index != -1) {
        _expenses[index] = expense;
      }
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update expense: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Delete an expense
  Future<bool> deleteExpense(int expenseId) async {
    _setLoading(true);
    try {
      await _dbHelper.deleteExpense(expenseId);
      _expenses.removeWhere((e) => e.id == expenseId);
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete expense: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Get expenses by date range
  Future<List<Expense>> getExpensesByDateRange(DateTime startDate, DateTime endDate) async {
    try {
      final expenseMaps = await _dbHelper.getExpensesByDateRange(
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      );
      return expenseMaps.map((map) => Expense.fromMap(map)).toList();
    } catch (e) {
      _error = 'Failed to get expenses by date range: $e';
      return [];
    }
  }

  /// Get today's expenses
  Future<List<Expense>> getTodayExpenses() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day, 0, 0, 0);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    
    return await getExpensesByDateRange(startOfDay, endOfDay);
  }

  /// Calculate total expenses amount
  double getTotalExpensesAmount({List<Expense>? expensesList}) {
    final expensesToUse = expensesList ?? _expenses;
    return expensesToUse.fold(0.0, (sum, expense) => sum + expense.amount);
  }

  /// Calculate today's expenses amount
  Future<double> getTodayExpensesAmount() async {
    final todayExpenses = await getTodayExpenses();
    return getTotalExpensesAmount(expensesList: todayExpenses);
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    // Use addPostFrameCallback to avoid calling notifyListeners during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  /// Refresh expenses list
  Future<void> refreshExpenses() async {
    await loadExpenses();
  }

  /// Refresh all data
  Future<void> refresh() async {
    await loadSettings();
    await loadExpenses();
  }
}
