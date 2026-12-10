import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/app.dart';
import 'package:pantry_expiry/core/paywall/local_entitlement_gate.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/application/pantry_controller.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

import '../../helpers/dismiss_onboarding.dart';

void main() {
  FoodItem item(String id, {FoodItemState state = FoodItemState.active}) {
    return FoodItem(
      id: id,
      name: 'Item $id',
      zone: StorageZone.fridge,
      expiryDate: DateTime(2027, 1, 1),
      state: state,
    );
  }

  group('PantryController free-tier limit', () {
    test('blocks the 51st active item on the free tier, storing nothing', () async {
      final repository = StoredFoodItemRepository(InMemoryLocalStore());
      final controller = PantryController(repository: repository);
      addTearDown(controller.dispose);
      await controller.load();

      for (var i = 0; i < PantryController.defaultFreeItemLimit; i++) {
        expect(
          await controller.addItem(item('item-$i')),
          AddItemOutcome.added,
        );
      }

      expect(
        await controller.addItem(item('one-too-many')),
        AddItemOutcome.limitReached,
      );
      expect(controller.activeCount, PantryController.defaultFreeItemLimit);
      expect(
        await repository.loadItems(),
        hasLength(PantryController.defaultFreeItemLimit),
      );
    });

    test('used-up and discarded items do not count towards the limit', () async {
      final repository = StoredFoodItemRepository(InMemoryLocalStore());
      final controller = PantryController(
        repository: repository,
        freeItemLimit: 2,
      );
      addTearDown(controller.dispose);
      await controller.load();

      await controller.addItem(item('a'));
      await controller.addItem(item('b', state: FoodItemState.usedUp));
      await controller.addItem(item('c', state: FoodItemState.discarded));

      // Only one item is actively stored, so there is room for one more.
      expect(await controller.addItem(item('d')), AddItemOutcome.added);
      expect(
        await controller.addItem(item('e')),
        AddItemOutcome.limitReached,
      );
    });

    test('an unlocked Pro gate lifts the limit', () async {
      final gate = LocalEntitlementGate(InMemoryLocalStore());
      await gate.load();
      await gate.setProUnlocked(true);

      final controller = PantryController(
        repository: StoredFoodItemRepository(InMemoryLocalStore()),
        paywallGate: gate,
        freeItemLimit: 1,
      );
      addTearDown(controller.dispose);
      await controller.load();

      expect(await controller.addItem(item('a')), AddItemOutcome.added);
      expect(await controller.addItem(item('b')), AddItemOutcome.added);
    });
  });

  testWidgets(
    'hitting the limit shows the paywall; the local unlock re-opens adding',
    (tester) async {
      // Tall viewport so the whole form (incl. the bottom save button) is
      // built without scrolling.
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final store = InMemoryLocalStore();
      final foodRepository = StoredFoodItemRepository(store);
      await foodRepository.saveItems([
        for (var i = 0; i < PantryController.defaultFreeItemLimit; i++)
          item('seed-$i'),
      ]);
      final gate = LocalEntitlementGate(store);
      await gate.load();

      final strings = await loadTestStrings(tester);
      await tester.pumpWidget(
        PantryExpiryApp(
          foodItemRepository: foodRepository,
          paywallGate: gate,
          localStore: store,
          appStrings: strings,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await dismissOnboarding(tester);

      Future<void> tryAddCheese() async {
        await tester.tap(find.byKey(const ValueKey('add-item-button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('food-name-field')),
          'Cheese',
        );
        // The tall test viewport builds the whole form, so the save button
        // can be tapped directly.
        await tester.tap(find.byKey(const ValueKey('food-save-button')));
        await tester.pumpAndSettle();
      }

      await tryAddCheese();

      // The paywall appears and nothing was stored.
      expect(find.text('Mở khóa Pantry Expiry Pro'), findsOneWidget);
      expect(find.byKey(const ValueKey('paywall-test-unlock')), findsOneWidget);
      expect(
        await foodRepository.loadItems(),
        hasLength(PantryController.defaultFreeItemLimit),
      );

      await tester.tap(find.byKey(const ValueKey('paywall-test-unlock')));
      await tester.pumpAndSettle();
      expect(gate.isProUnlocked, isTrue);

      await tryAddCheese();
      expect(find.text('Cheese'), findsOneWidget);
      expect(
        await foodRepository.loadItems(),
        hasLength(PantryController.defaultFreeItemLimit + 1),
      );
    },
  );
}
