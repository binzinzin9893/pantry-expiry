import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/application/shopping_list_controller.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/shopping_item.dart';
import 'package:pantry_expiry/features/pantry/domain/shopping_item_repository.dart';

void main() {
  late StoredShoppingItemRepository repository;
  late ShoppingListController controller;

  FoodItem pantryItem(
    String id, {
    FoodItemState state = FoodItemState.active,
    int expiryDaysFromNow = 5,
  }) {
    return FoodItem(
      id: id,
      name: 'Item $id',
      zone: StorageZone.fridge,
      expiryDate: DateTime.now().add(Duration(days: expiryDaysFromNow)),
      quantity: 2,
      unit: 'box',
      state: state,
    );
  }

  setUp(() {
    repository = StoredShoppingItemRepository(InMemoryLocalStore());
    controller = ShoppingListController(repository: repository);
  });

  tearDown(() => controller.dispose());

  test('ShoppingItem round-trips through JSON', () {
    final item = ShoppingItem(
      id: 'shop-1',
      name: 'Rice',
      quantity: 5,
      unit: 'kg',
      sourceFoodItemId: 'rice-1',
      isPurchased: true,
      createdAt: DateTime(2026, 12, 10, 9, 15),
    );

    expect(ShoppingItem.fromJson(item.toJson()), item);
  });

  test('manual add, purchase toggle and remove all persist', () async {
    await controller.load();

    final added = await controller.addManual(name: 'Rice', quantity: 5);
    expect(controller.items.single.name, 'Rice');
    expect(await repository.loadItems(), hasLength(1));

    await controller.setPurchased(added.id, true);
    expect(controller.items.single.isPurchased, isTrue);
    expect((await repository.loadItems()).single.isPurchased, isTrue);

    await controller.removeItem(added.id);
    expect(controller.items, isEmpty);
    expect(await repository.loadItems(), isEmpty);
  });

  test('unpurchased entries sort before purchased ones', () async {
    await controller.load();
    final first = await controller.addManual(name: 'First');
    await controller.addManual(name: 'Second');
    await controller.setPurchased(first.id, true);

    expect(controller.items.map((item) => item.name), ['Second', 'First']);
  });

  test(
    'addFromFoodItem copies details and never duplicates a source',
    () async {
      await controller.load();
      final source = pantryItem('milk-1', state: FoodItemState.usedUp);

      await controller.addFromFoodItem(source);
      await controller.addFromFoodItem(source);

      final entries = await repository.loadItems();
      expect(entries, hasLength(1));
      expect(entries.single.name, source.name);
      expect(entries.single.quantity, 2);
      expect(entries.single.unit, 'box');
      expect(entries.single.sourceFoodItemId, 'milk-1');
    },
  );

  group('suggestions', () {
    test('suggests used-up and expired items, never discarded ones', () async {
      await controller.load();
      final usedUp = pantryItem('a', state: FoodItemState.usedUp);
      final expired = pantryItem('b', expiryDaysFromNow: -2);
      final fresh = pantryItem('c', expiryDaysFromNow: 10);
      final discarded = pantryItem('d', state: FoodItemState.discarded);

      final result = controller.suggestions([usedUp, expired, fresh, discarded]);

      expect(result.map((item) => item.id), ['a', 'b']);
    });

    test('stops suggesting an item once it is on the list', () async {
      await controller.load();
      final usedUp = pantryItem('a', state: FoodItemState.usedUp);

      await controller.addFromFoodItem(usedUp);

      expect(controller.suggestions([usedUp]), isEmpty);
    });
  });
}
