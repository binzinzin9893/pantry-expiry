import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/app.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

import '../../helpers/dismiss_onboarding.dart';

void main() {
  FoodItem milk() => FoodItem(
    id: 'milk-1',
    name: 'Milk',
    zone: StorageZone.fridge,
    expiryDate: DateTime.now().add(const Duration(days: 2)),
    quantity: 1,
  );

  Future<StoredFoodItemRepository> seededRepository(
    List<FoodItem> items,
  ) async {
    final repository = StoredFoodItemRepository(InMemoryLocalStore());
    await repository.saveItems(items);
    return repository;
  }

  Future<void> pumpApp(
    WidgetTester tester,
    StoredFoodItemRepository repository,
  ) async {
    // A tall surface so the (now longer) item form fits without its
    // lazy ListView disposing the fields a test needs to reach.
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final strings = await loadTestStrings(tester);
    await tester.pumpWidget(
      PantryExpiryApp(foodItemRepository: repository, appStrings: strings),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await dismissOnboarding(tester);
  }

  testWidgets('swipe to delete shows Undo and restores the item', (
    tester,
  ) async {
    final repository = await seededRepository([milk()]);
    await pumpApp(tester, repository);

    expect(find.text('Milk'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('dismiss-milk-1')),
      const Offset(-600, 0),
    );
    // Dismiss animation plus the async delete chain need several frames
    // before the SnackBar is on screen; step the clock in small increments
    // so each async hop gets its own frame.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Milk'), findsNothing);
    expect(find.text('Hoàn tác'), findsOneWidget);
    expect(await repository.loadItems(), isEmpty);

    await tester.tap(find.text('Hoàn tác'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Milk'), findsOneWidget);
    expect(await repository.loadItems(), hasLength(1));
  });

  testWidgets('adding through the form puts the item on the list', (
    tester,
  ) async {
    final repository = await seededRepository(const []);
    await pumpApp(tester, repository);

    await tester.tap(find.byKey(const ValueKey('add-item-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('food-name-field')),
      'Cheese',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Cheese'), findsOneWidget);
    final stored = await repository.loadItems();
    expect(stored.single.name, 'Cheese');
  });

  testWidgets('the form refuses an empty name', (tester) async {
    final repository = await seededRepository(const []);
    await pumpApp(tester, repository);

    await tester.tap(find.byKey(const ValueKey('add-item-button')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập tên món.'), findsOneWidget);
    expect(await repository.loadItems(), isEmpty);
  });
}
