import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/app.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';
import 'package:pantry_expiry/features/pantry/domain/shopping_item_repository.dart';

import '../../helpers/dismiss_onboarding.dart';

void main() {
  Future<void> step(WidgetTester tester, [int times = 5]) async {
    for (var i = 0; i < times; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('used-up flow offers and performs the shopping list restock', (
    tester,
  ) async {
    final store = InMemoryLocalStore();
    final foodRepository = StoredFoodItemRepository(store);
    final shoppingRepository = StoredShoppingItemRepository(store);
    await foodRepository.saveItems([
      FoodItem(
        id: 'milk-1',
        name: 'Milk',
        zone: StorageZone.fridge,
        expiryDate: DateTime.now().add(const Duration(days: 2)),
      ),
    ]);

    final strings = await loadTestStrings(tester);
    await tester.pumpWidget(
      PantryExpiryApp(
        foodItemRepository: foodRepository,
        shoppingItemRepository: shoppingRepository,
        localStore: store,
        appStrings: strings,
      ),
    );
    await dismissOnboarding(tester);
    await step(tester);
    expect(find.text('Milk'), findsOneWidget);

    // Open the tile menu and mark the item used up.
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as used up'));
    await step(tester, 8);

    expect(find.text('Milk'), findsNothing);
    expect(find.text('Thêm vào danh sách mua sắm'), findsOneWidget);

    await tester.tap(find.text('Thêm vào danh sách mua sắm'));
    await step(tester);

    // Switch to the shopping tab: the restock entry must be there and
    // persisted.
    await tester.tap(find.text('Danh sách mua sắm'));
    await step(tester);
    expect(find.text('Milk'), findsOneWidget);
    expect(await shoppingRepository.loadItems(), hasLength(1));
  });

  testWidgets('manual add through the shopping dialog', (tester) async {
    final store = InMemoryLocalStore();
    final shoppingRepository = StoredShoppingItemRepository(store);

    final strings = await loadTestStrings(tester);
    await tester.pumpWidget(
      PantryExpiryApp(
        foodItemRepository: StoredFoodItemRepository(store),
        shoppingItemRepository: shoppingRepository,
        localStore: store,
        appStrings: strings,
      ),
    );
    await dismissOnboarding(tester);
    await step(tester);

    await tester.tap(find.text('Danh sách mua sắm'));
    await step(tester);
    expect(find.textContaining('Danh sách trống'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shopping-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('shopping-name-field')),
      'Rice',
    );
    await tester.tap(find.byKey(const ValueKey('shopping-add-confirm')));
    await step(tester);

    expect(find.text('Rice'), findsOneWidget);
    expect((await shoppingRepository.loadItems()).single.name, 'Rice');
  });
}
