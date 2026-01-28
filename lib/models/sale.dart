/// Sale Model
/// Represents a sale transaction in the POS system
/// Contains sale information like date, amounts, and payment method
class Sale {
  int? id;
  DateTime date;
  double subtotal;
  double vatAmount;
  double total;
  double profit;
  String paymentMethod;

  Sale({
    this.id,
    required this.date,
    required this.subtotal,
    required this.vatAmount,
    required this.total,
    this.profit = 0.0,
    required this.paymentMethod,
  });

  /// Create Sale from Map (from database)
  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id']?.toInt(),
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      subtotal: (map['subtotal'] ?? 0.0).toDouble(),
      vatAmount: (map['vat_amount'] ?? 0.0).toDouble(),
      total: (map['total'] ?? 0.0).toDouble(),
      profit: (map['profit'] ?? 0.0).toDouble(),
      paymentMethod: map['payment_method'] ?? '',
    );
  }

  /// Convert Sale to Map (for database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'subtotal': subtotal,
      'vat_amount': vatAmount,
      'total': total,
      'profit': profit,
      'payment_method': paymentMethod,
    };
  }

  /// Create a copy of Sale with updated values
  Sale copyWith({
    int? id,
    DateTime? date,
    double? subtotal,
    double? vatAmount,
    double? total,
    double? profit,
    String? paymentMethod,
  }) {
    return Sale(
      id: id ?? this.id,
      date: date ?? this.date,
      subtotal: subtotal ?? this.subtotal,
      vatAmount: vatAmount ?? this.vatAmount,
      total: total ?? this.total,
      profit: profit ?? this.profit,
      paymentMethod: paymentMethod ?? this.paymentMethod,
    );
  }

  /// Get formatted date
  String get formattedDate {
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  /// Get formatted time
  String get formattedTime {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  /// Get formatted date and time
  String get formattedDateTime {
    return '$formattedDate $formattedTime';
  }

  /// Get formatted subtotal with BDT currency
  String get formattedSubtotal => '৳${subtotal.toStringAsFixed(2)}';

  /// Get formatted VAT amount with BDT currency
  String get formattedVatAmount => '৳${vatAmount.toStringAsFixed(2)}';

  /// Get formatted total with BDT currency
  String get formattedTotal => '৳${total.toStringAsFixed(2)}';

  @override
  String toString() {
    return 'Sale{id: $id, date: $date, subtotal: $subtotal, vatAmount: $vatAmount, total: $total, profit: $profit, paymentMethod: $paymentMethod}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Sale &&
        other.id == id &&
        other.date == date &&
        other.subtotal == subtotal &&
        other.vatAmount == vatAmount &&
        other.total == total &&
        other.paymentMethod == paymentMethod;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        date.hashCode ^
        subtotal.hashCode ^
        vatAmount.hashCode ^
        total.hashCode ^
        paymentMethod.hashCode;
  }
}
