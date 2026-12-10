import 'dart:convert';

import '../../../core/storage/local_store.dart';
import 'food_item.dart';

/// Persistence boundary for pantry items.
abstract interface class FoodItemRepository {
  Future<List<FoodItem>> loadItems();

  Future<void> saveItems(List<FoodItem> items);
}

/// JSON repository backed by the shared [LocalStore] contract.
class StoredFoodItemRepository implements FoodItemRepository {
  const StoredFoodItemRepository(
    this._store, {
    this.storageKey = 'pantry.items.v1',
  });

  final LocalStore _store;
  final String storageKey;

  @override
  Future<List<FoodItem>> loadItems() async {
    final raw = await _store.read(storageKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored pantry items must be a JSON list.');
    }

    return decoded
        .map(
          (entry) => FoodItem.fromJson(Map<String, dynamic>.from(entry as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveItems(List<FoodItem> items) async {
    final encoded = jsonEncode(
      items.map((item) => item.toJson()).toList(growable: false),
    );
    await _store.write(storageKey, encoded);
  }
}
