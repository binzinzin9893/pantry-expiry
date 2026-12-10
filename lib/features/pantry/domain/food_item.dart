/// Storage location for a food item.
enum StorageZone {
  fridge('Fridge'),
  freezer('Freezer'),
  dryPantry('Dry pantry');

  const StorageZone(this.label);

  final String label;
}

/// Coarse expiry warning level used by the list and future notifications.
enum ExpiryStatus {
  expired('Expired'),
  critical('Use within 3 days'),
  warning('Use within 7 days'),
  safe('Safe');

  const ExpiryStatus(this.label);

  final String label;
}

/// Lifecycle state of an item (SPEC section 7.1).
///
/// Only [active] items appear in the "use first" list and get reminders.
/// Marking an item used up or discarded keeps its data; deleting removes it.
enum FoodItemState { active, usedUp, discarded }

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool _intListEquals(List<int> a, List<int> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

/// Immutable pantry item, following the SPEC section 7.1 data model.
///
/// Dates are normalised to calendar dates because expiry is a day-level
/// concept in this product; time-of-day must not change a warning level.
class FoodItem {
  FoodItem({
    required this.id,
    required String name,
    required this.zone,
    required DateTime expiryDate,
    this.quantity = 1,
    this.unit = 'item',
    DateTime? purchaseDate,
    DateTime? openedDate,
    this.photoLocalPath,
    String? barcode,
    String? note,
    this.state = FoodItemState.active,
    List<int> reminderOffsetsDays = const [7, 3, 1],
    this.remindersEnabled = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : name = name.trim(),
       expiryDate = _dateOnly(expiryDate),
       purchaseDate = purchaseDate == null ? null : _dateOnly(purchaseDate),
       openedDate = openedDate == null ? null : _dateOnly(openedDate),
       barcode = (barcode == null || barcode.trim().isEmpty)
           ? null
           : barcode.trim(),
       note = (note == null || note.trim().isEmpty) ? null : note.trim(),
       reminderOffsetsDays = List<int>.unmodifiable(reminderOffsetsDays),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now() {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (this.name.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'must be positive');
    }
    if (unit.trim().isEmpty) {
      throw ArgumentError.value(unit, 'unit', 'must not be empty');
    }
    for (final offset in this.reminderOffsetsDays) {
      if (offset < 0) {
        throw ArgumentError.value(
          offset,
          'reminderOffsetsDays',
          'offsets must not be negative',
        );
      }
    }
  }

  final String id;
  final String name;
  final StorageZone zone;
  final DateTime expiryDate;
  final double quantity;
  final String unit;
  final DateTime? purchaseDate;
  final DateTime? openedDate;
  final String? photoLocalPath;

  /// Product barcode (EAN/UPC/QR payload) captured by scanning, if any.
  /// Items stored before barcode scanning shipped have no barcode; the
  /// field is optional so old documents keep loading unchanged.
  final String? barcode;
  final String? note;
  final FoodItemState state;

  /// Days before [expiryDate] at which reminders fire. Defaults to the SPEC
  /// MVP offsets of 7, 3 and 1 day.
  final List<int> reminderOffsetsDays;
  final bool remindersEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Whole calendar days from [onDate] (defaults to today) until expiry.
  ///
  /// A negative value means the item is already expired.
  int daysRemaining({DateTime? onDate}) {
    final today = _dateOnly(onDate ?? DateTime.now());
    return expiryDate.difference(today).inDays;
  }

  ExpiryStatus status({DateTime? onDate}) {
    final days = daysRemaining(onDate: onDate);
    if (days < 0) {
      return ExpiryStatus.expired;
    }
    if (days <= 3) {
      return ExpiryStatus.critical;
    }
    if (days <= 7) {
      return ExpiryStatus.warning;
    }
    return ExpiryStatus.safe;
  }

  FoodItem copyWith({
    String? id,
    String? name,
    StorageZone? zone,
    DateTime? expiryDate,
    double? quantity,
    String? unit,
    DateTime? purchaseDate,
    DateTime? openedDate,
    String? photoLocalPath,
    String? barcode,
    String? note,
    FoodItemState? state,
    List<int>? reminderOffsetsDays,
    bool? remindersEnabled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      zone: zone ?? this.zone,
      expiryDate: expiryDate ?? this.expiryDate,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      openedDate: openedDate ?? this.openedDate,
      photoLocalPath: photoLocalPath ?? this.photoLocalPath,
      barcode: barcode ?? this.barcode,
      note: note ?? this.note,
      state: state ?? this.state,
      reminderOffsetsDays: reminderOffsetsDays ?? this.reminderOffsetsDays,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'name': name,
      'zone': zone.name,
      'expiryDate': expiryDate.toIso8601String(),
      'quantity': quantity,
      'unit': unit,
      'purchaseDate': purchaseDate?.toIso8601String(),
      'openedDate': openedDate?.toIso8601String(),
      'photoLocalPath': photoLocalPath,
      'barcode': barcode,
      'note': note,
      'state': state.name,
      'reminderOffsetsDays': reminderOffsetsDays,
      'remindersEnabled': remindersEnabled,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    // Fields added after the scaffold (unit, state, reminders, timestamps)
    // fall back to MVP defaults so older stored documents keep loading.
    final createdAtRaw = json['createdAt'] as String?;
    final updatedAtRaw = json['updatedAt'] as String?;
    final legacyFallback = DateTime.fromMillisecondsSinceEpoch(0);
    return FoodItem(
      id: json['id'] as String,
      name: json['name'] as String,
      zone: StorageZone.values.byName(json['zone'] as String),
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      quantity: (json['quantity'] as num).toDouble(),
      unit: (json['unit'] as String?) ?? 'item',
      purchaseDate: _parseOptionalDate(json['purchaseDate']),
      openedDate: _parseOptionalDate(json['openedDate']),
      photoLocalPath: json['photoLocalPath'] as String?,
      // Added with barcode scanning; absent in older documents.
      barcode: json['barcode'] as String?,
      note: json['note'] as String?,
      state: FoodItemState.values.asNameMap()[json['state']] ??
          FoodItemState.active,
      reminderOffsetsDays:
          (json['reminderOffsetsDays'] as List<dynamic>?)
              ?.map((value) => (value as num).toInt())
              .toList() ??
          const [7, 3, 1],
      remindersEnabled: (json['remindersEnabled'] as bool?) ?? true,
      createdAt: createdAtRaw == null
          ? legacyFallback
          : DateTime.parse(createdAtRaw),
      updatedAt: updatedAtRaw == null
          ? legacyFallback
          : DateTime.parse(updatedAtRaw),
    );
  }

  static DateTime? _parseOptionalDate(Object? raw) {
    if (raw is! String || raw.isEmpty) {
      return null;
    }
    return DateTime.parse(raw);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FoodItem &&
            runtimeType == other.runtimeType &&
            id == other.id &&
            name == other.name &&
            zone == other.zone &&
            expiryDate == other.expiryDate &&
            quantity == other.quantity &&
            unit == other.unit &&
            purchaseDate == other.purchaseDate &&
            openedDate == other.openedDate &&
            photoLocalPath == other.photoLocalPath &&
            barcode == other.barcode &&
            note == other.note &&
            state == other.state &&
            _intListEquals(reminderOffsetsDays, other.reminderOffsetsDays) &&
            remindersEnabled == other.remindersEnabled &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    zone,
    expiryDate,
    quantity,
    unit,
    purchaseDate,
    openedDate,
    photoLocalPath,
    barcode,
    note,
    state,
    Object.hashAll(reminderOffsetsDays),
    remindersEnabled,
    createdAt,
    updatedAt,
  );
}
