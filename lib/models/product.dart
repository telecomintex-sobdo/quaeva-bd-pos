/// Product Model
/// Represents a product in the POS system
/// Contains product information like name, barcode, prices, and stock
class Product {
  int? id;
  String name;
  String? barcode;
  double purchasePrice;
  double sellPrice;
  int stock;

  Product({
    this.id,
    required this.name,
    this.barcode,
    required this.purchasePrice,
    required this.sellPrice,
    this.stock = 0,
  });

  /// Create Product from Map (from database)
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id']?.toInt(),
      name: map['name'] ?? '',
      barcode: map['barcode'],
      purchasePrice: (map['purchase_price'] ?? 0.0).toDouble(),
      sellPrice: (map['sell_price'] ?? 0.0).toDouble(),
      stock: (map['stock'] ?? 0).toInt(),
    );
  }

  /// Convert Product to Map (for database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'purchase_price': purchasePrice,
      'sell_price': sellPrice,
      'stock': stock,
    };
  }

  /// Create a copy of Product with updated values
  Product copyWith({
    int? id,
    String? name,
    String? barcode,
    double? purchasePrice,
    double? sellPrice,
    int? stock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sellPrice: sellPrice ?? this.sellPrice,
      stock: stock ?? this.stock,
    );
  }

  /// Check if product is in stock
  bool get isInStock => stock > 0;

  /// Get formatted sell price with BDT currency
  String get formattedSellPrice => '৳${sellPrice.toStringAsFixed(2)}';

  /// Get formatted purchase price with BDT currency
  String get formattedPurchasePrice => '৳${purchasePrice.toStringAsFixed(2)}';

  @override
  String toString() {
    return 'Product{id: $id, name: $name, barcode: $barcode, purchasePrice: $purchasePrice, sellPrice: $sellPrice, stock: $stock}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Product &&
        other.id == id &&
        other.name == name &&
        other.barcode == barcode &&
        other.purchasePrice == purchasePrice &&
        other.sellPrice == sellPrice &&
        other.stock == stock;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        barcode.hashCode ^
        purchasePrice.hashCode ^
        sellPrice.hashCode ^
        stock.hashCode;
  }
}
