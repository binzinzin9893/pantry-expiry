import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_template.dart';
import 'package:pantry_expiry/features/pantry/presentation/food_item_form_screen.dart';

import '../../helpers/dismiss_onboarding.dart';

/// Unit suggestions (catalogue v3): every template row carries the
/// units that food is actually measured in, the form offers them as
/// quick-pick chips matched from the typed/picked name, and free-typed
/// units always keep working.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const milk = FoodTemplate(
    name: 'Sữa tươi thanh trùng (đã mở)',
    nameEn: 'Fresh milk (opened)',
    zone: StorageZone.fridge,
    suggestedDays: 5,
    unit: 'ml',
    units: ['ml', 'Lít', 'hộp', 'chai'],
    unitsEn: ['ml', 'L', 'box', 'bottle'],
  );
  const chickenWhole = FoodTemplate(
    name: 'Thịt gà nguyên con',
    nameEn: 'Whole chicken (raw)',
    zone: StorageZone.fridge,
    suggestedDays: 1,
    unit: 'con',
    units: ['con', 'kg'],
    unitsEn: ['whole', 'kg'],
  );
  const chickenPieces = FoodTemplate(
    name: 'Thịt gà miếng (ức/đùi/cánh)',
    nameEn: 'Chicken pieces (raw)',
    zone: StorageZone.fridge,
    suggestedDays: 1,
    unit: 'miếng',
    units: ['miếng', 'kg', 'khay'],
    unitsEn: ['piece', 'kg', 'tray'],
  );
  const fixtures = [milk, chickenWhole, chickenPieces];

  group('UnitSuggestions.forName', () {
    test('milk yields ml and Lít (EN: ml and L)', () {
      expect(
        UnitSuggestions.forName(milk.name, fixtures, english: false),
        containsAll(['ml', 'Lít']),
      );
      expect(
        UnitSuggestions.forName(milk.name, fixtures, english: true),
        containsAll(['ml', 'L']),
      );
    });

    test('chicken yields con for whole and miếng for pieces', () {
      expect(
        UnitSuggestions.forName(chickenWhole.name, fixtures, english: false),
        contains('con'),
      );
      expect(
        UnitSuggestions.forName(chickenPieces.name, fixtures, english: false),
        contains('miếng'),
      );
    });

    test('a typed name containing a template name still matches', () {
      expect(
        UnitSuggestions.forName('sữa tươi', fixtures, english: false),
        contains('Lít'),
      );
    });

    test('unknown names fall back to the common set', () {
      expect(
        UnitSuggestions.forName('Món lạ không có mẫu', fixtures, english: false),
        UnitSuggestions.commonVi,
      );
      expect(
        UnitSuggestions.forName('Món lạ không có mẫu', fixtures, english: true),
        UnitSuggestions.commonEn,
      );
      expect(
        UnitSuggestions.commonVi,
        containsAll(['cái', 'hộp', 'gói', 'kg', 'g', 'Lít', 'ml']),
      );
    });
  });

  group('bundled catalogue v3', () {
    test('every row carries parallel VI/EN unit suggestions', () async {
      final templates = await FoodTemplateCatalog.load();
      expect(templates, hasLength(235));
      for (final template in templates) {
        expect(
          template.units,
          isNotEmpty,
          reason: '${template.name} must suggest units',
        );
        expect(
          template.unitsEn,
          hasLength(template.units.length),
          reason: '${template.name} unitsEn must parallel units',
        );
        // The pre-filled primary unit is the first suggestion.
        expect(template.unit, template.units.first, reason: template.name);
      }
    });

    test('the owner examples hold in the real catalogue', () async {
      final templates = await FoodTemplateCatalog.load();
      final milkUnits = UnitSuggestions.forName(
        'Sữa tươi thanh trùng (đã mở)',
        templates,
        english: false,
      );
      expect(milkUnits, containsAll(['ml', 'Lít']));
      expect(
        UnitSuggestions.forName('Thịt gà nguyên con', templates, english: false),
        contains('con'),
      );
      expect(
        UnitSuggestions.forName(
          'Thịt gà miếng (ức/đùi/cánh)',
          templates,
          english: false,
        ),
        contains('miếng'),
      );
      expect(
        UnitSuggestions.forName('Trứng gà còn vỏ', templates, english: false),
        containsAll(['quả', 'vỉ']),
      );
    });
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    FoodItem? initial,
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
                            builder: (_) => FoodItemFormScreen(
                              initial: initial,
                              templates: fixtures,
                            ),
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

  String unitFieldText(WidgetTester tester) {
    final field = tester.widget<TextFormField>(
      find.byKey(const ValueKey('food-unit-field')),
    );
    return field.controller!.text;
  }

  testWidgets('applying the milk template offers and applies its units', (
    tester,
  ) async {
    FoodItem? saved;
    await pumpForm(tester, onResult: (item) => saved = item);

    await tester.tap(find.byKey(const ValueKey('template-picker-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Sữa tươi thanh trùng'));
    await tester.pumpAndSettle();

    // First suggested unit is pre-filled; the rest are one tap away.
    expect(unitFieldText(tester), 'ml');
    expect(find.byKey(const ValueKey('unit-chip-Lít')), findsOneWidget);
    expect(find.byKey(const ValueKey('unit-chip-hộp')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('unit-chip-Lít')));
    await tester.pump();
    expect(unitFieldText(tester), 'Lít');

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
    expect(saved!.unit, 'Lít');
  });

  testWidgets('typing a chicken name swaps the chips to chicken units', (
    tester,
  ) async {
    await pumpForm(tester, onResult: (_) {});

    // No context yet: the common set is offered.
    expect(find.byKey(const ValueKey('unit-chip-cái')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('food-name-field')),
      'Thịt gà nguyên con',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('unit-chip-con')), findsOneWidget);
    expect(find.byKey(const ValueKey('unit-chip-cái')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('unit-chip-con')));
    await tester.pump();
    expect(unitFieldText(tester), 'con');
  });

  testWidgets('a free-typed custom unit still saves', (tester) async {
    FoodItem? saved;
    await pumpForm(tester, onResult: (item) => saved = item);

    await tester.enterText(
      find.byKey(const ValueKey('food-name-field')),
      'Món nhà làm',
    );
    await tester.enterText(
      find.byKey(const ValueKey('food-unit-field')),
      'thùng riêng',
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
    expect(saved!.unit, 'thùng riêng');
  });

  testWidgets('editing keeps the item current unit visible as a chip', (
    tester,
  ) async {
    final existing = FoodItem(
      id: 'item-1',
      name: 'Món nhà làm',
      zone: StorageZone.fridge,
      expiryDate: DateTime.now().add(const Duration(days: 3)),
      quantity: 2,
      unit: 'khay đặc biệt',
    );
    await pumpForm(tester, initial: existing, onResult: (_) {});

    expect(unitFieldText(tester), 'khay đặc biệt');
    expect(
      find.byKey(const ValueKey('unit-chip-khay đặc biệt')),
      findsOneWidget,
    );
  });
}
