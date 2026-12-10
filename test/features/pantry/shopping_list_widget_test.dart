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
    await tester.tap(find.text('Đánh dấu đã dùng hết'));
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

  testWidgets(
    'dialog and pushed form follow the selected language completely',
    (tester) async {
      final store = InMemoryLocalStore();
      final strings = await loadTestStrings(tester);
      await tester.pumpWidget(
        PantryExpiryApp(
          foodItemRepository: StoredFoodItemRepository(store),
          shoppingItemRepository: StoredShoppingItemRepository(store),
          localStore: store,
          appStrings: strings,
        ),
      );
      await dismissOnboarding(tester);
      await step(tester);

      // VI: the pushed add-item form is fully Vietnamese.
      await tester.tap(find.byKey(const ValueKey('add-item-button')));
      await tester.pumpAndSettle();
      expect(find.text('Thêm món'), findsWidgets);
      expect(find.text('Đơn vị'), findsOneWidget);
      expect(find.text('add_title'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // VI: the shopping dialog is fully Vietnamese (the on-device bug
      // showed the raw keys shopping_add / field_name / btn_cancel /
      // btn_add here).
      await tester.tap(find.text('Danh sách mua sắm'));
      await step(tester);
      await tester.tap(find.byKey(const ValueKey('shopping-add-button')));
      await tester.pumpAndSettle();
      expect(find.text('Thêm vào danh sách mua sắm'), findsOneWidget);
      expect(find.text('Tên món'), findsOneWidget);
      expect(find.text('Hủy'), findsOneWidget);
      expect(find.text('Thêm'), findsOneWidget);
      expect(find.text('shopping_add'), findsNothing);
      expect(find.text('field_name'), findsNothing);
      expect(find.text('btn_cancel'), findsNothing);
      expect(find.text('btn_add'), findsNothing);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();

      // Switch the whole app to English.
      await tester.tap(find.text('Tủ của bạn'));
      await step(tester);
      await tester.tap(
        find.byKey(const ValueKey('language-toggle-button')),
      );
      await step(tester);

      // EN: the pushed form is fully English.
      await tester.tap(find.byKey(const ValueKey('add-item-button')));
      await tester.pumpAndSettle();
      expect(find.text('Add item'), findsWidgets);
      expect(find.text('Unit'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // EN: the shopping dialog is fully English.
      await tester.tap(find.text('Shopping list'));
      await step(tester);
      await tester.tap(find.byKey(const ValueKey('shopping-add-button')));
      await tester.pumpAndSettle();
      expect(find.text('Add to shopping list'), findsOneWidget);
      expect(find.text('Item name'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
      expect(find.text('Thêm vào danh sách mua sắm'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );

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
