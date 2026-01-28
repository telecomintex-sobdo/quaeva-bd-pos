import 'product.dart';

/// Cart Item Model
/// Represents an item in the shopping cart
/// Used for temporary cart storage before finalizing sale
class CartItem {
  Product product;
  int quantity;
  double sellPrice;
  double purchasePrice;

  CartItem({
    required this.product,
    this.quantity = 1,
    double? sellPrice,
    double? purchasePrice,
  }) : 
    this.sellPrice = sellPrice ?? product.sellPrice,
    this.purchasePrice = purchasePrice ?? product.purchasePrice;

  /// Calculate total price for this cart item
  double get totalPrice => quantity * sellPrice;

  /// Get formatted total price with BDT currency
  String get formattedTotalPrice => '৳${totalPrice.toStringAsFixed(2)}';

  /// Get formatted unit price with BDT currency
  String get formattedUnitPrice => '৳${sellPrice.toStringAsFixed(2)}';

  /// Increase quantity by 1
  void incrementQuantity() {
    if (quantity < product.stock) {
      quantity++;
    }
  }

  /// Decrease quantity by 1
  void decrementQuantity() {
    if (quantity > 1) {
      quantity--;
    }
  }

  /// Check if quantity can be increased
  bool get canIncrement => quantity < product.stock;

  /// Check if quantity can be decreased
  bool get canDecrement => quantity > 1;

  /// Create a copy of CartItem with updated values
  CartItem copyWith({
    Product? product,
    int? quantity,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  String toString() {
    return 'CartItem{product: ${product.name}, quantity: $quantity, totalPrice: $totalPrice}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CartItem &&
        other.product.id == product.id &&
        other.quantity == quantity;
  }

  @override
  int get hashCode {
    return product.id.hashCode ^ quantity.hashCode;
  }
}
