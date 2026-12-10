import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/storage/file_local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('file_local_store_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('FileLocalStore', () {
    test('writes, reads back and deletes a value', () async {
      final store = FileLocalStore.inDirectory(tempDir);

      expect(await store.read('pantry.items.v1'), isNull);

      await store.write('pantry.items.v1', '[{"id":"milk"}]');
      expect(await store.read('pantry.items.v1'), '[{"id":"milk"}]');

      await store.write('pantry.items.v1', '[{"id":"eggs"}]');
      expect(await store.read('pantry.items.v1'), '[{"id":"eggs"}]');

      await store.delete('pantry.items.v1');
      expect(await store.read('pantry.items.v1'), isNull);
    });

    test(
      'survives a simulated restart: a new instance sees the same data',
      () async {
        final firstRun = FileLocalStore.inDirectory(tempDir);
        await firstRun.write('core.entitlements.v1', '{"isPro":true}');
        await firstRun.write('pantry.shopping.v1', '[]');

        // A brand-new store instance over the same directory stands in for
        // the next app launch: nothing is shared in memory between them.
        final secondRun = FileLocalStore.inDirectory(tempDir);
        expect(await secondRun.read('core.entitlements.v1'), '{"isPro":true}');
        expect(await secondRun.read('pantry.shopping.v1'), '[]');

        await secondRun.delete('pantry.shopping.v1');
        final thirdRun = FileLocalStore.inDirectory(tempDir);
        expect(await thirdRun.read('pantry.shopping.v1'), isNull);
      },
    );

    test('keeps separate keys in separate files', () async {
      final store = FileLocalStore.inDirectory(tempDir);

      await store.write('a.key', 'A');
      await store.write('b.key', 'B');

      expect(await store.read('a.key'), 'A');
      expect(await store.read('b.key'), 'B');
    });
  });

  test(
    'food items persisted through FileLocalStore survive a restart',
    () async {
      final items = [
        FoodItem(
          id: 'milk-1',
          name: 'Milk',
          zone: StorageZone.fridge,
          expiryDate: DateTime(2026, 12, 20),
          quantity: 2,
        ),
      ];

      final firstRun = StoredFoodItemRepository(
        FileLocalStore.inDirectory(tempDir),
      );
      await firstRun.saveItems(items);

      final secondRun = StoredFoodItemRepository(
        FileLocalStore.inDirectory(tempDir),
      );
      expect(await secondRun.loadItems(), items);
    },
  );
}
