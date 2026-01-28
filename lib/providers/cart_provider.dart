import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Cart Provider
/// Manages shopping cart state and operations
/// Handles adding/removing items, calculating totals
class CartProvider extends ChangeNotifier {
  final List<CartItem> _cartItems = [];
  double _vatPercentage = 15.0; // Default VAT for Bangladesh
  bool _vatEnabled = true;

  // Getters
  List<CartItem> get cartItems => _cartItems;
  double get vatPercentage => _vatPercentage;
  bool get vatEnabled => _vatEnabled;
  int get itemCount => _cartItems.fold(0, (sum, item) => sum + item.quantity);
  bool get isEmpty => _cartItems.isEmpty;
  bool get isNotEmpty => _cartItems.isNotEmpty;

  /// Calculate subtotal (sum of all item totals)
  double get subtotal {
    return _cartItems.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  /// Calculate VAT amount
  double get vatAmount {
    if (!_vatEnabled) return 0.0;
    return subtotal * (_vatPercentage / 100);
  }

  /// Calculate grand total (subtotal + VAT)
  double get grandTotal {
    return subtotal + vatAmount;
  }

  /// Get formatted subtotal with BDT currency
  String get formattedSubtotal => '৳${subtotal.toStringAsFixed(2)}';

  /// Get formatted VAT amount with BDT currency
  String get formattedVatAmount => '৳${vatAmount.toStringAsFixed(2)}';

  /// Get formatted grand total with BDT currency
  String get formattedGrandTotal => '৳${grandTotal.toStringAsFixed(2)}';

  /// Add product to cart
  void addToCart(Product product) {
    if (!product.isInStock) {
      return; // Don't add if product is out of stock
    }

    // Check if product already exists in cart
    final existingIndex = _cartItems.indexWhere(
      (item) => item.product.id == product.id,
    );

    if (existingIndex != -1) {
      // Product exists, increase quantity if possible
      final existingItem = _cartItems[existingIndex];
      if (existingItem.canIncrement) {
        existingItem.incrementQuantity();
      }
    } else {
      // Product doesn't exist, add new item
      _cartItems.add(CartItem(product: product));
    }

    notifyListeners();
  }

  /// Remove item from cart
  void removeFromCart(int productId) {
    _cartItems.removeWhere((item) => item.product.id == productId);
    notifyListeners();
  }

  /// Update item quantity
  void updateQuantity(int productId, int quantity) {
    final index = _cartItems.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      final item = _cartItems[index];
      if (quantity <= 0) {
        removeFromCart(productId);
      } else if (quantity <= item.product.stock) {
        item.quantity = quantity;
        notifyListeners();
      }
    }
  }

  /// Update cart item details (quantity, prices)
  void updateCartItem(int productId, {int? quantity, double? sellPrice, double? purchasePrice}) {
    final index = _cartItems.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      final item = _cartItems[index];
      
      if (quantity != null) {
        if (quantity <= 0) {
          removeFromCart(productId);
          return;
        } else if (quantity <= item.product.stock) {
          item.quantity = quantity;
        }
      }

      if (sellPrice != null) {
        item.sellPrice = sellPrice;
      }
      
      if (purchasePrice != null) {
        item.purchasePrice = purchasePrice;
      }

      notifyListeners();
    }
  }

  /// Increment item quantity
  void incrementQuantity(int productId) {
    final index = _cartItems.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      final item = _cartItems[index];
      if (item.canIncrement) {
        item.incrementQuantity();
        notifyListeners();
      }
    }
  }

  /// Decrement item quantity
  void decrementQuantity(int productId) {
    final index = _cartItems.indexWhere((item) => item.product.id == productId);
    if (index != -1) {
      final item = _cartItems[index];
      if (item.canDecrement) {
        item.decrementQuantity();
        notifyListeners();
      }
    }
  }

  /// Clear entire cart
  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  /// Set VAT percentage
  void setVatPercentage(double percentage) {
    _vatPercentage = percentage;
    notifyListeners();
  }

  /// Toggle VAT enabled/disabled
  void toggleVat() {
    _vatEnabled = !_vatEnabled;
    notifyListeners();
  }

  /// Sync VAT settings from SettingsProvider
  void syncVatSettings(bool enabled, double percentage) {
    if (_vatEnabled != enabled || _vatPercentage != percentage) {
      _vatEnabled = enabled;
      _vatPercentage = percentage;
      notifyListeners();
    }
  }

  /// Check if product is in cart
  bool isProductInCart(int productId) {
    return _cartItems.any((item) => item.product.id == productId);
  }

  /// Get item quantity for a product
  int getProductQuantity(int productId) {
    final item = _cartItems.firstWhere(
      (item) => item.product.id == productId,
      orElse: () => CartItem(product: Product(name: '', purchasePrice: 0, sellPrice: 0), quantity: 0),
    );
    return item.quantity;
  }

  /// Get cart items as sale items (for database storage)
  List<Map<String, dynamic>> getCartItemsForSale(int saleId) {
    return _cartItems.map((item) => {
      'sale_id': saleId,
      'product_id': item.product.id,
      'quantity': item.quantity,
      'price': item.sellPrice,
      'purchase_price': item.purchasePrice,
      'product_name': item.product.name,
    }).toList();
  }

  /// Update product stock in cart items (useful after stock changes)
  void updateProductStockInCart(Product updatedProduct) {
    final index = _cartItems.indexWhere((item) => item.product.id == updatedProduct.id);
    if (index != -1) {
      _cartItems[index].product = updatedProduct;
      
      // Remove item if stock became 0
      if (updatedProduct.stock == 0) {
        removeFromCart(updatedProduct.id!);
      }
      // Adjust quantity if it exceeds new stock
      else if (_cartItems[index].quantity > updatedProduct.stock) {
        _cartItems[index].quantity = updatedProduct.stock;
      }
      
      notifyListeners();
    }
  }
}
