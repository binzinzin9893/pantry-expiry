import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/app.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

import '../../helpers/dismiss_onboarding.dart';

void main() {
  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    int maxSteps = 20,
  }) async {
    for (var i = 0; i < maxSteps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) {
        return;
      }
    }
  }

  testWidgets('walking through all 3 pages reaches home and is remembered', (
    tester,
  ) async {
    final store = InMemoryLocalStore();
    final repository = StoredFoodItemRepository(store);
    final strings = await loadTestStrings(tester);

    await tester.pumpWidget(
      PantryExpiryApp(
        foodItemRepository: repository,
        localStore: store,
        appStrings: strings,
      ),
    );
    await pumpUntil(tester, find.byKey(const ValueKey('onboarding-next')));
    expect(find.text('Ghi món trong vài giây'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Nhắc trước khi hết hạn'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Dữ liệu ở trên máy của bạn'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-done')));
    await pumpUntil(tester, find.byKey(const ValueKey('add-item-button')));
    expect(find.textContaining('Chưa có món nào'), findsOneWidget);
    expect(await store.read('onboarding_done'), 'true');

    // A fresh app instance over the same store must skip onboarding.
    await tester.pumpWidget(
      PantryExpiryApp(
        foodItemRepository: repository,
        localStore: store,
        appStrings: strings,
      ),
    );
    await pumpUntil(tester, find.byKey(const ValueKey('add-item-button')));
    expect(find.byKey(const ValueKey('onboarding-skip')), findsNothing);
    expect(find.textContaining('Chưa có món nào'), findsOneWidget);
  });

  testWidgets('switching language re-renders the main screens in English', (
    tester,
  ) async {
    final store = InMemoryLocalStore();
    final repository = StoredFoodItemRepository(store);
    final strings = await loadTestStrings(tester);

    await tester.pumpWidget(
      PantryExpiryApp(
        foodItemRepository: repository,
        localStore: store,
        appStrings: strings,
      ),
    );
    await dismissOnboarding(tester);
    expect(find.textContaining('Chưa có món nào'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('language-toggle-button')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.textContaining('Nothing here yet'), findsOneWidget);
    expect(find.text('Your pantry'), findsOneWidget);
    expect(find.text('Shopping list'), findsOneWidget);
  });
}
