import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';

void main() {
  final today = DateTime(2026, 12, 10);

  FoodItem itemExpiringOn(DateTime date) {
    return FoodItem(
      id: 'item-${date.toIso8601String()}',
      name: 'Milk',
      zone: StorageZone.fridge,
      expiryDate: date,
      quantity: 2,
      note: 'Use for breakfast first',
    );
  }

  group('FoodItem.daysRemaining', () {
    test('returns a negative value after the expiry date', () {
      final item = itemExpiringOn(DateTime(2026, 12, 9));

      expect(item.daysRemaining(onDate: today), -1);
    });

    test('ignores time of day and compares calendar dates', () {
      final item = itemExpiringOn(DateTime(2026, 12, 11, 0, 15));

      expect(item.daysRemaining(onDate: DateTime(2026, 12, 10, 23, 59)), 1);
    });
  });

  group('FoodItem.status', () {
    test('marks an item expired when its date is before today', () {
      final item = itemExpiringOn(DateTime(2026, 12, 9));

      expect(item.status(onDate: today), ExpiryStatus.expired);
    });

    test('marks today through day 3 as critical', () {
      for (final offset in [0, 1, 3]) {
        final item = itemExpiringOn(today.add(Duration(days: offset)));

        expect(
          item.status(onDate: today),
          ExpiryStatus.critical,
          reason: 'offset $offset should be critical',
        );
      }
    });

    test('marks day 4 through day 7 as warning', () {
      for (final offset in [4, 7]) {
        final item = itemExpiringOn(today.add(Duration(days: offset)));

        expect(
          item.status(onDate: today),
          ExpiryStatus.warning,
          reason: 'offset $offset should be warning',
        );
      }
    });

    test('marks day 8 and later as safe', () {
      final item = itemExpiringOn(today.add(const Duration(days: 8)));

      expect(item.status(onDate: today), ExpiryStatus.safe);
    });
  });

  test('round-trips through JSON without losing fields', () {
    final item = itemExpiringOn(DateTime(2026, 12, 20));

    expect(FoodItem.fromJson(item.toJson()), item);
  });
}
