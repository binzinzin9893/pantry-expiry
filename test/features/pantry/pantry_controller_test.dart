import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/application/pantry_controller.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

void main() {
  late InMemoryLocalStore store;
  late StoredFoodItemRepository repository;
  late PantryController controller;

  FoodItem makeItem(
    String id, {
    required int expiryDay,
    FoodItemState state = FoodItemState.active,
    int createdMinute = 0,
  }) {
    return FoodItem(
      id: id,
      name: 'Item $id',
      zone: StorageZone.fridge,
      expiryDate: DateTime(2026, 12, expiryDay),
      state: state,
      createdAt: DateTime(2026, 12, 1, 8, createdMinute),
      updatedAt: DateTime(2026, 12, 1, 8, createdMinute),
    );
  }

  setUp(() {
    store = InMemoryLocalStore();
    repository = StoredFoodItemRepository(store);
    controller = PantryController(repository: repository);
  });

  tearDown(() => controller.dispose());

  test('loads items and exposes only active ones, sorted by expiry', () async {
    await repository.saveItems([
      makeItem('late', expiryDay: 20),
      makeItem('early', expiryDay: 12),
      makeItem('gone', expiryDay: 11, state: FoodItemState.usedUp),
    ]);

    await controller.load();

    expect(controller.isLoaded, isTrue);
    expect(controller.activeItems.map((item) => item.id), ['early', 'late']);
    expect(controller.activeCount, 2);
    expect(controller.allItems, hasLength(3));
  });

  test('add and update persist through the repository', () async {
    await controller.load();

    final outcome = await controller.addItem(makeItem('milk', expiryDay: 15));
    expect(outcome, AddItemOutcome.added);
    expect(await repository.loadItems(), hasLength(1));

    final updated = makeItem(
      'milk',
      expiryDay: 15,
    ).copyWith(name: 'Oat milk');
    await controller.updateItem(updated);

    final stored = await repository.loadItems();
    expect(stored.single.name, 'Oat milk');
    expect(controller.activeItems.single.name, 'Oat milk');
  });

  test(
    'delete then restore puts the item back at its old position, persisted',
    () async {
      await controller.load();
      await controller.addItem(makeItem('a', expiryDay: 12));
      await controller.addItem(makeItem('b', expiryDay: 13));
      await controller.addItem(makeItem('c', expiryDay: 14));

      final removed = await controller.deleteItem('b');
      expect(removed, isNotNull);
      expect(controller.allItems.map((item) => item.id), ['a', 'c']);
      expect(
        (await repository.loadItems()).map((item) => item.id),
        ['a', 'c'],
        reason: 'the deletion itself must be persisted, not just in memory',
      );

      await controller.restoreItem(removed!);
      expect(controller.allItems.map((item) => item.id), ['a', 'b', 'c']);
      expect(
        (await repository.loadItems()).map((item) => item.id),
        ['a', 'b', 'c'],
        reason: 'the undo restore must be persisted too',
      );
    },
  );

  test('marking used up / discarded removes the item from the active list '
      'but keeps its data', () async {
    await controller.load();
    await controller.addItem(makeItem('milk', expiryDay: 15));
    await controller.addItem(makeItem('yogurt', expiryDay: 16));

    await controller.markUsedUp('milk');
    await controller.markDiscarded('yogurt');

    expect(controller.activeItems, isEmpty);
    expect(controller.allItems, hasLength(2));
    final stored = await repository.loadItems();
    expect(
      stored.map((item) => item.state),
      containsAll([FoodItemState.usedUp, FoodItemState.discarded]),
    );
  });

  test('onItemsChanged fires after load and after each mutation', () async {
    final emissions = <int>[];
    final observed = PantryController(
      repository: repository,
      onItemsChanged: (items) async => emissions.add(items.length),
    );
    addTearDown(observed.dispose);

    await observed.load();
    await observed.addItem(makeItem('milk', expiryDay: 15));
    await observed.deleteItem('milk');

    expect(emissions, [0, 1, 0]);
  });
}
