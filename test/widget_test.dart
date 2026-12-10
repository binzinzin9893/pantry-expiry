import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/app.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';

import 'helpers/dismiss_onboarding.dart';

void main() {
  testWidgets('shows onboarding first, then the VI empty state', (
    tester,
  ) async {
    final repository = StoredFoodItemRepository(InMemoryLocalStore());
    final strings = await loadTestStrings(tester);

    await tester.pumpWidget(
      PantryExpiryApp(foodItemRepository: repository, appStrings: strings),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));

    // First run: onboarding page 1 in Vietnamese (the default language).
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find
          .byKey(const ValueKey('onboarding-skip'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    expect(find.text('Ghi món trong vài giây'), findsOneWidget);

    await dismissOnboarding(tester);

    expect(find.text('Pantry Expiry'), findsWidgets);
    expect(find.textContaining('Chưa có món nào'), findsOneWidget);
    expect(find.byKey(const ValueKey('paywall-button')), findsOneWidget);
  });
}
