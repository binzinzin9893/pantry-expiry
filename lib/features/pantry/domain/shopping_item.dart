/// One entry on the shopping list (SPEC section 7.2).
class ShoppingItem {
  ShoppingItem({
    required this.id,
    required String name,
    this.quantity = 1,
    this.unit = 'item',
    this.sourceFoodItemId,
    this.isPurchased = false,
    DateTime? createdAt,
  }) : name = name.trim(),
       createdAt = createdAt ?? DateTime.now() {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (this.name.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'must be positive');
    }
  }

  final String id;
  final String name;
  final double quantity;
  final String unit;

  /// The pantry item this entry was created from, when it came from marking
  /// a stored item as used up or from an expiry suggestion.
  final String? sourceFoodItemId;
  final bool isPurchased;
  final DateTime createdAt;

  ShoppingItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    bool? isPurchased,
  }) {
    return ShoppingItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      sourceFoodItemId: sourceFoodItemId,
      isPurchased: isPurchased ?? this.isPurchased,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'sourceFoodItemId': sourceFoodItemId,
      'isPurchased': isPurchased,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      unit: (json['unit'] as String?) ?? 'item',
      sourceFoodItemId: json['sourceFoodItemId'] as String?,
      isPurchased: (json['isPurchased'] as bool?) ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ShoppingItem &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name &&
            quantity == other.quantity &&
            unit == other.unit &&
            sourceFoodItemId == other.sourceFoodItemId &&
            isPurchased == other.isPurchased &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    quantity,
    unit,
    sourceFoodItemId,
    isPurchased,
    createdAt,
  );
}
