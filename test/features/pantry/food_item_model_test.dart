import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';

void main() {
  test('round-trips the full SPEC model through JSON', () {
    final item = FoodItem(
      id: 'milk-1',
      name: 'Milk',
      zone: StorageZone.freezer,
      expiryDate: DateTime(2027, 1, 15),
      quantity: 2.5,
      unit: 'box',
      purchaseDate: DateTime(2026, 12, 1),
      openedDate: DateTime(2026, 12, 5),
      note: 'Back of the freezer',
      state: FoodItemState.usedUp,
      reminderOffsetsDays: const [10, 5],
      remindersEnabled: false,
      createdAt: DateTime(2026, 12, 1, 9, 30),
      updatedAt: DateTime(2026, 12, 6, 18, 45),
    );

    expect(FoodItem.fromJson(item.toJson()), item);
  });

  test('loads scaffold-era JSON with MVP defaults for the new fields', () {
    final legacy = <String, dynamic>{
      'id': 'eggs-1',
      'name': 'Eggs',
      'zone': 'fridge',
      'expiryDate': DateTime(2026, 12, 18).toIso8601String(),
      'quantity': 12,
      'note': null,
    };

    final item = FoodItem.fromJson(legacy);

    expect(item.unit, 'item');
    expect(item.state, FoodItemState.active);
    expect(item.reminderOffsetsDays, [7, 3, 1]);
    expect(item.remindersEnabled, isTrue);
    expect(item.purchaseDate, isNull);
    expect(item.openedDate, isNull);
  });

  test('rejects negative reminder offsets and empty units', () {
    expect(
      () => FoodItem(
        id: 'x',
        name: 'X',
        zone: StorageZone.fridge,
        expiryDate: DateTime(2027, 1, 1),
        reminderOffsetsDays: const [-1],
      ),
      throwsArgumentError,
    );
    expect(
      () => FoodItem(
        id: 'x',
        name: 'X',
        zone: StorageZone.fridge,
        expiryDate: DateTime(2027, 1, 1),
        unit: ' ',
      ),
      throwsArgumentError,
    );
  });
}
