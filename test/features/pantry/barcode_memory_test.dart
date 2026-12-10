import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/features/pantry/domain/barcode_prefill.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';

FoodItem _item({
  required String id,
  String? barcode,
  String name = 'Sữa tươi',
  FoodItemState state = FoodItemState.active,
  DateTime? purchaseDate,
  DateTime? expiryDate,
  DateTime? updatedAt,
}) {
  return FoodItem(
    id: id,
    name: name,
    zone: StorageZone.fridge,
    expiryDate: expiryDate ?? DateTime(2026, 12, 20),
    unit: 'Lít',
    barcode: barcode,
    state: state,
    purchaseDate: purchaseDate ?? DateTime(2026, 12, 10),
    createdAt: DateTime(2026, 12, 10),
    updatedAt: updatedAt ?? DateTime(2026, 12, 10),
  );
}

void main() {
  group('findItemByBarcode (local barcode memory)', () {
    test('finds a remembered item by its barcode, fully offline', () {
      final items = [
        _item(id: 'a', barcode: '8934563138168'),
        _item(id: 'b', barcode: '8930000000000', name: 'Trứng gà'),
      ];
      final found = findItemByBarcode(items, '8934563138168');
      expect(found?.id, 'a');
    });

    test('history counts: used-up and discarded copies are remembered', () {
      final items = [
        _item(
          id: 'old',
          barcode: '111',
          state: FoodItemState.usedUp,
          updatedAt: DateTime(2026, 12, 1),
        ),
      ];
      expect(findItemByBarcode(items, '111')?.id, 'old');
    });

    test('the most recently updated copy wins', () {
      final items = [
        _item(id: 'older', barcode: '222', updatedAt: DateTime(2026, 11, 1)),
        _item(
          id: 'newer',
          barcode: '222',
          name: 'Sữa tươi ít đường',
          updatedAt: DateTime(2026, 12, 9),
        ),
      ];
      expect(findItemByBarcode(items, '222')?.id, 'newer');
    });

    test('unknown or empty codes return null', () {
      final items = [_item(id: 'a', barcode: '333'), _item(id: 'b')];
      expect(findItemByBarcode(items, '999'), isNull);
      expect(findItemByBarcode(items, '  '), isNull);
      expect(findItemByBarcode(const [], '333'), isNull);
    });
  });

  group('BarcodePrefill.fromItem', () {
    test('pre-fills name, unit, zone and the previous shelf life', () {
      final prefill = BarcodePrefill.fromItem(
        _item(
          id: 'a',
          barcode: '8934563138168',
          purchaseDate: DateTime(2026, 12, 10),
          expiryDate: DateTime(2026, 12, 20),
        ),
      );
      expect(prefill.source, BarcodePrefillSource.memory);
      expect(prefill.barcode, '8934563138168');
      expect(prefill.name, 'Sữa tươi');
      expect(prefill.unit, 'Lít');
      expect(prefill.zone, StorageZone.fridge);
      expect(prefill.suggestedShelfDays, 10);
    });

    test('a non-positive shelf life yields no suggestion', () {
      final prefill = BarcodePrefill.fromItem(
        _item(
          id: 'a',
          barcode: '444',
          purchaseDate: DateTime(2026, 12, 20),
          expiryDate: DateTime(2026, 12, 20),
        ),
      );
      expect(prefill.suggestedShelfDays, isNull);
    });
  });

  group('barcode storage migration', () {
    test('items stored before barcode scanning load with no barcode', () {
      final legacyJson = <String, dynamic>{
        'id': 'legacy-1',
        'name': 'Gạo',
        'zone': 'dryPantry',
        'expiryDate': '2027-01-15T00:00:00.000',
        'quantity': 5,
        'unit': 'kg',
        'state': 'active',
        'reminderOffsetsDays': [7, 3, 1],
        'remindersEnabled': true,
        'createdAt': '2026-12-01T00:00:00.000',
        'updatedAt': '2026-12-01T00:00:00.000',
      };
      final item = FoodItem.fromJson(legacyJson);
      expect(item.barcode, isNull);
      expect(item.name, 'Gạo');
      // And it round-trips through the new writer without data loss.
      final restored = FoodItem.fromJson(item.toJson());
      expect(restored, item);
    });

    test('barcode survives a JSON round trip; blanks normalise to null', () {
      final item = _item(id: 'a', barcode: ' 8934563138168 ');
      expect(item.barcode, '8934563138168');
      expect(FoodItem.fromJson(item.toJson()).barcode, '8934563138168');
      expect(_item(id: 'b', barcode: '   ').barcode, isNull);
    });
  });
}
