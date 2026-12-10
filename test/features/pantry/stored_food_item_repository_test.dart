import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

void main() {
  test('saves and loads food items through the shared LocalStore', () async {
    final repository = StoredFoodItemRepository(InMemoryLocalStore());
    final items = [
      FoodItem(
        id: 'eggs-1',
        name: 'Eggs',
        zone: StorageZone.fridge,
        expiryDate: DateTime(2026, 12, 18),
        quantity: 12,
      ),
      FoodItem(
        id: 'peas-1',
        name: 'Frozen peas',
        zone: StorageZone.freezer,
        expiryDate: DateTime(2027, 2, 1),
        quantity: 1,
        note: 'Bottom drawer',
      ),
    ];

    await repository.saveItems(items);

    expect(await repository.loadItems(), items);
  });

  test('returns an empty list before anything has been stored', () async {
    final repository = StoredFoodItemRepository(InMemoryLocalStore());

    expect(await repository.loadItems(), isEmpty);
  });
}
