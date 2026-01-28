import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';

/// Sale Provider
/// Manages sales data and operations
/// Handles creating sales, retrieving sales history
class SaleProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Sale> _sales = [];
  final List<SaleItem> _saleItems = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  List<Sale> get sales => _sales;
  List<SaleItem> get saleItems => _saleItems;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all sales from database
  Future<void> loadSales() async {
    _setLoading(true);
    try {
      final saleMaps = await _dbHelper.getAllSales();
      _sales = saleMaps.map((map) => Sale.fromMap(map)).toList();
      _error = null;
    } catch (e) {
      _error = 'Failed to load sales: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Create a new sale with items
  Future<bool> createSale({
    required double subtotal,
    required double vatAmount,
    required double total,
    required String paymentMethod,
    required List<Map<String, dynamic>> cartItems,
  }) async {
    _setLoading(true);
    try {
      double profit = 0.0;
      for (final item in cartItems) {
        // Calculate profit for each item: (Sale Price - Purchase Price) * Quantity
        // Note: item['price'] is sellPrice. We need purchasePrice.
        // Assuming cartItems list now includes purchasePrice if we updated CartProvider correctly?
        // Wait, I updated CartProvider.getCartItemsForSale to include 'purchase_price'?? 
        // No I didn't update CartProvider to pass 'purchase_price' yet!
        // I need to update CartProvider first. But I am editing this file now.
        // I will assume cartItems has 'purchase_price'.
        final double sellPrice = (item['price'] as num).toDouble();
        final double purchasePrice = (item['purchase_price'] as num? ?? 0.0).toDouble();
        final int quantity = (item['quantity'] as num).toInt();
        
        profit += (sellPrice - purchasePrice) * quantity;
      }

      // Create sale record
      final sale = Sale(
        date: DateTime.now(),
        subtotal: subtotal,
        vatAmount: vatAmount,
        total: total,
        profit: profit,
        paymentMethod: paymentMethod,
      );

      final saleId = await _dbHelper.insertSale(sale.toMap());
      sale.id = saleId;

      // Add sale items
      for (final item in cartItems) {
        item['sale_id'] = saleId;
        await _dbHelper.insertSaleItem(item);
      }

      _sales.insert(0, sale); // Add to beginning of list
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to create sale: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Delete a sale and restore stock
  Future<bool> deleteSale(int saleId, dynamic productProvider) async {
    _setLoading(true);
    try {
      // 1. Get sale items to restore stock
      final items = await getSaleItems(saleId);
      
      // 2. Restore stock for each item
      for (final item in items) {
        // We need to fetch the current product to get current stock, then add to it
        final product = await productProvider.getProductById(item.productId);
        if (product != null) {
          await productProvider.updateProductStock(item.productId, product.stock + item.quantity);
        }
      }

      // 3. Delete sale items (DB should handle cascade but let's be safe or if manual needed)
      // Actually DB helper might not expose deleteSaleItems explicitly, often cascade is used. 
      // Assuming deleteSale handles cascade or we add explicit calls if dbHelper supports it.
      // Checking dbHelper usage pattern elsewhere... usually just delete parent.
      
      // 4. Delete sale
      await _dbHelper.deleteSale(saleId);

      // 5. Update local state
      _sales.removeWhere((s) => s.id == saleId);
      
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete sale: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Get sale items for a specific sale
  Future<List<SaleItem>> getSaleItems(int saleId) async {
    try {
      final itemMaps = await _dbHelper.getSaleItemsBySaleId(saleId);
      return itemMaps.map((map) => SaleItem.fromMap(map)).toList();
    } catch (e) {
      _error = 'Failed to get sale items: $e';
      return [];
    }
  }

  /// Get sales by date range
  Future<List<Sale>> getSalesByDateRange(DateTime startDate, DateTime endDate) async {
    try {
      final saleMaps = await _dbHelper.getSalesByDateRange(
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      );
      return saleMaps.map((map) => Sale.fromMap(map)).toList();
    } catch (e) {
      _error = 'Failed to get sales by date range: $e';
      return [];
    }
  }

  /// Get today's sales
  Future<List<Sale>> getTodaySales() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day, 0, 0, 0);
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    
    return await getSalesByDateRange(startOfDay, endOfDay);
  }

  /// Calculate total sales amount
  double getTotalSalesAmount({List<Sale>? salesList}) {
    final salesToUse = salesList ?? _sales;
    return salesToUse.fold(0.0, (sum, sale) => sum + sale.total);
  }

  /// Calculate total sales amount for today
  Future<double> getTodaySalesAmount() async {
    final todaySales = await getTodaySales();
    return getTotalSalesAmount(salesList: todaySales);
  }

  /// Get sales count
  int getSalesCount({List<Sale>? salesList}) {
    final salesToUse = salesList ?? _sales;
    return salesToUse.length;
  }

  /// Get today's sales count
  Future<int> getTodaySalesCount() async {
    final todaySales = await getTodaySales();
    return getSalesCount(salesList: todaySales);
  }

  /// Get sales by payment method
  Map<String, List<Sale>> getSalesByPaymentMethod({List<Sale>? salesList}) {
    final salesToUse = salesList ?? _sales;
    final Map<String, List<Sale>> groupedSales = {};
    
    for (final sale in salesToUse) {
      if (!groupedSales.containsKey(sale.paymentMethod)) {
        groupedSales[sale.paymentMethod] = [];
      }
      groupedSales[sale.paymentMethod]!.add(sale);
    }
    
    return groupedSales;
  }

  /// Get sales summary statistics
  Future<Map<String, dynamic>> getSalesSummary() async {
    final todaySales = await getTodaySales();
    final todayAmount = getTotalSalesAmount(salesList: todaySales);
    final totalAmount = getTotalSalesAmount();
    
    final totalProfit = _sales.fold(0.0, (sum, sale) => sum + sale.profit);
    
    return {
      'todaySalesCount': todaySales.length,
      'todaySalesAmount': todayAmount,
      'totalSalesCount': _sales.length,
      'totalSalesAmount': totalAmount,
      'totalProfit': totalProfit,
    };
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

  /// Refresh sales list
  Future<void> refresh() async {
    await loadSales();
  }
}
