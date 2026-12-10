import 'dart:convert';

import '../../../core/storage/local_store.dart';
import 'shopping_item.dart';

/// Persistence boundary for the shopping list.
abstract interface class ShoppingItemRepository {
  Future<List<ShoppingItem>> loadItems();

  Future<void> saveItems(List<ShoppingItem> items);
}

/// JSON repository backed by the shared [LocalStore] contract.
class StoredShoppingItemRepository implements ShoppingItemRepository {
  const StoredShoppingItemRepository(
    this._store, {
    this.storageKey = 'pantry.shopping.v1',
  });

  final LocalStore _store;
  final String storageKey;

  @override
  Future<List<ShoppingItem>> loadItems() async {
    final raw = await _store.read(storageKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored shopping items must be a JSON list.');
    }

    return decoded
        .map(
          (entry) =>
              ShoppingItem.fromJson(Map<String, dynamic>.from(entry as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveItems(List<ShoppingItem> items) async {
    final encoded = jsonEncode(
      items.map((item) => item.toJson()).toList(growable: false),
    );
    await _store.write(storageKey, encoded);
  }
}
