import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/app.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';
import 'package:pantry_expiry/core/storage/local_store.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_repository.dart';
import 'package:pantry_expiry/features/pantry/domain/shopping_item_repository.dart';
import 'package:pantry_expiry/features/pantry/presentation/food_item_form_screen.dart';

import '../../helpers/dismiss_onboarding.dart';

/// Regression gate for the Vietnamese typing bug reported on device
/// (2026-12-10): the note field turned "lạnh" into "lnh" — characters
/// were lost while the IME was composing tone marks.
///
/// App-side audit result: no input field in the app installs an
/// inputFormatter, a character filter or a maxLength, and no onChanged
/// rewrites text while typing; the fields are the stock Material
/// TextField/TextFormField over the framework's EditableText, and
/// validation runs only on save. These tests prove the app side keeps
/// IME composing updates byte-for-byte: they drive the real fields
/// through a Telex-style composing sequence (the way a Vietnamese IME
/// sends setComposingText updates before committing) and assert the
/// text survives untouched, end to end into the saved item.
void main() {
  /// Sends one IME composing update covering the whole [text], the way
  /// Telex/VNI keyboards progressively rewrite the composing region
  /// while the user is still typing a word.
  void sendComposing(
    WidgetTester tester,
    String text, {
    bool commit = false,
  }) {
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
        composing: commit
            ? TextRange.empty
            : TextRange(start: 0, end: text.length),
      ),
    );
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    required void Function(FoodItem?) onResult,
  }) async {
    final strings = await loadTestStrings(tester);
    await tester.pumpWidget(
      AppStringsScope(
        strings: strings,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final result = await Navigator.of(context)
                        .push<FoodItem>(
                          MaterialPageRoute(
                            builder: (_) => const FoodItemFormScreen(),
                          ),
                        );
                    onResult(result);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('note field preserves a Telex composing sequence exactly', (
    tester,
  ) async {
    FoodItem? saved;
    await pumpForm(tester, onResult: (item) => saved = item);

    await tester.enterText(
      find.byKey(const ValueKey('food-name-field')),
      'Sữa tươi',
    );

    // Type "lạnh" the way a Vietnamese IME delivers it: the composing
    // region is rewritten on every keystroke (la -> lạ -> lạn) before
    // the final commit. Any formatter/filter/rebuild that resets the
    // editing value mid-composition drops characters here.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('food-note-field')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FoodItemFormScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('food-note-field')));
    await tester.pump();
    sendComposing(tester, 'l');
    sendComposing(tester, 'la');
    sendComposing(tester, 'lạ');
    sendComposing(tester, 'lạn');
    sendComposing(tester, 'lạnh', commit: true);
    await tester.pump();

    final noteField = tester.widget<TextFormField>(
      find.byKey(const ValueKey('food-note-field')),
    );
    expect(noteField.controller!.text, 'lạnh');

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('food-save-button')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FoodItemFormScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(saved!.name, 'Sữa tươi');
    expect(saved!.note, 'lạnh');
  });

  testWidgets('name field keeps full Vietnamese diacritics into the item', (
    tester,
  ) async {
    FoodItem? saved;
    await pumpForm(tester, onResult: (item) => saved = item);

    const name = 'Thịt gà ta nguyên con, ướp sẵn';
    await tester.enterText(find.byKey(const ValueKey('food-name-field')), name);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('food-note-field')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FoodItemFormScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('food-note-field')),
      'Uống khi để lạnh, ăn kèm rau thơm',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('food-save-button')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(FoodItemFormScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('food-save-button')));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.name, name);
    expect(saved!.note, 'Uống khi để lạnh, ăn kèm rau thơm');
  });

  testWidgets('shopping dialog preserves a Telex composing sequence', (
    tester,
  ) async {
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
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.text('Danh sách mua sắm'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byKey(const ValueKey('shopping-add-button')));
    await tester.pumpAndSettle();

    // "cà phê" via composing updates, as a Vietnamese IME sends them.
    sendComposing(tester, 'c');
    sendComposing(tester, 'cà');
    sendComposing(tester, 'cà ');
    sendComposing(tester, 'cà ph');
    sendComposing(tester, 'cà phê', commit: true);
    await tester.pump();

    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('shopping-name-field')),
    );
    expect(field.controller!.text, 'cà phê');

    await tester.tap(find.byKey(const ValueKey('shopping-add-confirm')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('cà phê'), findsOneWidget);
    expect((await shoppingRepository.loadItems()).single.name, 'cà phê');
  });
}
