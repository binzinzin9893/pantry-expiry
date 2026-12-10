import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item_form_rules.dart';

void main() {
  group('FoodItemFormRules.validateName', () {
    test('rejects null, empty and whitespace-only names', () {
      expect(FoodItemFormRules.validateName(null), isNotNull);
      expect(FoodItemFormRules.validateName(''), isNotNull);
      expect(FoodItemFormRules.validateName('   '), isNotNull);
    });

    test('accepts a real name', () {
      expect(FoodItemFormRules.validateName('Milk'), isNull);
    });
  });

  group('FoodItemFormRules quantity', () {
    test('accepts integers, decimals and comma decimal separators', () {
      expect(FoodItemFormRules.parseQuantity('2'), 2);
      expect(FoodItemFormRules.parseQuantity('2.5'), 2.5);
      expect(FoodItemFormRules.parseQuantity('2,5'), 2.5);
      expect(FoodItemFormRules.validateQuantity('3'), isNull);
    });

    test('rejects empty, non-numeric, zero and negative quantities', () {
      for (final value in ['', ' ', 'abc', '0', '-1', null]) {
        expect(
          FoodItemFormRules.parseQuantity(value),
          isNull,
          reason: 'quantity "$value" should not parse',
        );
        expect(FoodItemFormRules.validateQuantity(value), isNotNull);
      }
    });
  });
}
