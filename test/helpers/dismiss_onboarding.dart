import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';

/// Loads the real string catalogue for injection into PantryExpiryApp.
///
/// Asset futures started inside a widget test's fake-async zone may never
/// complete in the second and later tests of a file, so tests load the
/// catalogue in a real-async zone and pass it to the app ready-made.
Future<AppStrings> loadTestStrings(WidgetTester tester) async {
  final strings = await tester.runAsync(() => AppStrings.load());
  return strings ?? AppStrings.unloaded;
}

/// Pumps until the first-run onboarding appears, skips it, and pumps until
/// the home screen settles. Fresh test stores have no `onboarding_done`
/// flag, so every app pump starts on onboarding by design.
Future<void> dismissOnboarding(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byKey(const ValueKey('add-item-button')).evaluate().isNotEmpty) {
      return;
    }
    final skip = find.byKey(const ValueKey('onboarding-skip'));
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
    }
  }
}
