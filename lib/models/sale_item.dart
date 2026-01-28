/// Sale Item Model
/// Represents an item within a sale transaction
/// Links a product to a sale with quantity and price
class SaleItem {
  int? id;
  int saleId;
  int productId;
  int quantity;
  double price;
  String? productName;

  SaleItem({
    this.id,
    required this.saleId,
    required this.productId,
    required this.quantity,
    required this.price,
    this.productName,
  });

  /// Create SaleItem from Map (from database)
  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id']?.toInt(),
      saleId: (map['sale_id'] ?? 0).toInt(),
      productId: (map['product_id'] ?? 0).toInt(),
      quantity: (map['quantity'] ?? 0).toInt(),
      price: (map['price'] ?? 0.0).toDouble(),
      productName: map['product_name'],
    );
  }

  /// Convert SaleItem to Map (for database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'quantity': quantity,
      'price': price,
      'product_name': productName,
    };
  }

  /// Create a copy of SaleItem with updated values
  SaleItem copyWith({
    int? id,
    int? saleId,
    int? productId,
    int? quantity,
    double? price,
  }) {
    return SaleItem(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
    );
  }

  /// Calculate total price for this item (quantity * price)
  double get totalPrice => quantity * price;

  /// Get formatted total price with BDT currency
  String get formattedTotalPrice => '৳${totalPrice.toStringAsFixed(2)}';

  /// Get formatted unit price with BDT currency
  String get formattedUnitPrice => '৳${price.toStringAsFixed(2)}';

  @override
  String toString() {
    return 'SaleItem{id: $id, saleId: $saleId, productId: $productId, quantity: $quantity, price: $price, productName: $productName}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SaleItem &&
        other.id == id &&
        other.saleId == saleId &&
        other.productId == productId &&
        other.quantity == quantity &&
        other.price == price &&
        other.productName == productName;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        saleId.hashCode ^
        productId.hashCode ^
        quantity.hashCode ^
        price.hashCode ^
        productName.hashCode;
  }
}
