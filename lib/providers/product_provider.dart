import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/product.dart';

/// Product Provider
/// Manages product state and CRUD operations
/// Uses Provider pattern for state management
class ProductProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Product> _products = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all products from database
  Future<void> loadProducts() async {
    if (_isLoading) return; // Prevent multiple simultaneous loads
    
    _setLoading(true);
    try {
      final productMaps = await _dbHelper.getAllProducts();
      _products = productMaps.map((map) => Product.fromMap(map)).toList();
      _error = null;
    } catch (e) {
      _error = 'Failed to load products: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Add a new product
  Future<bool> addProduct(Product product) async {
    _setLoading(true);
    try {
      // Check for duplicate barcode
      if (product.barcode != null && product.barcode!.isNotEmpty) {
        final existingProduct = await _dbHelper.getProductByBarcode(product.barcode!);
        if (existingProduct != null) {
          _error = 'A product with this barcode already exists';
          _setLoading(false);
          return false;
        }
      }
      
      // Check for duplicate name
      final existingByName = await _dbHelper.getProductByName(product.name);
      if (existingByName != null) {
        _error = 'A product with this name already exists';
        _setLoading(false);
        return false;
      }
      
      final id = await _dbHelper.insertProduct(product.toMap());
      product.id = id;
      _products.add(product);
      _error = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = 'Failed to add product: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Update an existing product
  Future<bool> updateProduct(Product product) async {
    _setLoading(true);
    try {
      // Check for duplicate barcode (excluding current product)
      if (product.barcode != null && product.barcode!.isNotEmpty) {
        final existingProduct = await _dbHelper.getProductByBarcode(product.barcode!);
        if (existingProduct != null && existingProduct['id'] != product.id) {
          _error = 'A product with this barcode already exists';
          _setLoading(false);
          return false;
        }
      }
      
      // Check for duplicate name (excluding current product)
      final existingByName = await _dbHelper.getProductByName(product.name);
      if (existingByName != null && existingByName['id'] != product.id) {
        _error = 'A product with this name already exists';
        _setLoading(false);
        return false;
      }
      
      await _dbHelper.updateProduct(product.toMap());
      final index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = product;
      }
      _error = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = 'Failed to update product: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Delete a product
  Future<bool> deleteProduct(int productId) async {
    _setLoading(true);
    try {
      await _dbHelper.deleteProduct(productId);
      _products.removeWhere((p) => p.id == productId);
      _error = null;
      _setLoading(false);
      return true;
    } catch (e) {
      _error = 'Failed to delete product: $e';
      _setLoading(false);
      return false;
    }
  }

  /// Search products by name
  Future<List<Product>> searchProducts(String query) async {
    if (query.isEmpty) return _products;
    
    try {
      final productMaps = await _dbHelper.searchProducts(query);
      return productMaps.map((map) => Product.fromMap(map)).toList();
    } catch (e) {
      _error = 'Failed to search products: $e';
      return [];
    }
  }

  /// Get product by barcode
  Future<Product?> getProductByBarcode(String barcode) async {
    try {
      final productMap = await _dbHelper.getProductByBarcode(barcode);
      return productMap != null ? Product.fromMap(productMap) : null;
    } catch (e) {
      _error = 'Failed to get product by barcode: $e';
      return null;
    }
  }

  /// Get product by name
  Future<Product?> getProductByName(String name) async {
    try {
      final productMap = await _dbHelper.getProductByName(name);
      return productMap != null ? Product.fromMap(productMap) : null;
    } catch (e) {
      _error = 'Failed to get product by name: $e';
      return null;
    }
  }

  /// Get product by ID
  Future<Product?> getProductById(int productId) async {
    try {
      final productMap = await _dbHelper.getProductById(productId);
      return productMap != null ? Product.fromMap(productMap) : null;
    } catch (e) {
      _error = 'Failed to get product by ID: $e';
      return null;
    }
  }

  /// Update product stock
  Future<bool> updateProductStock(int productId, int newStock) async {
    try {
      final product = await getProductById(productId);
      if (product != null) {
        product.stock = newStock;
        return await updateProduct(product);
      }
      return false;
    } catch (e) {
      _error = 'Failed to update product stock: $e';
      return false;
    }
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

  /// Refresh products list
  Future<void> refresh() async {
    await loadProducts();
  }
}
