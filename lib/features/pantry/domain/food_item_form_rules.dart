/// Pure validation and parsing rules for the add/edit food item form.
///
/// Kept widget-free so the rules are unit-testable and reusable by any form
/// implementation (mobile form today, another surface later).
///
/// The message constants below are the canonical English wording kept for
/// domain-level callers and tests. The form itself never shows them
/// directly: it maps a failed rule to the localized catalogue keys
/// `field_name_required` / `field_quantity_invalid`, whose English text
/// matches these constants.
class FoodItemFormRules {
  const FoodItemFormRules._();

  static const String nameRequiredMessage = 'Please enter a name.';
  static const String quantityInvalidMessage =
      'Enter a quantity greater than zero.';

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return nameRequiredMessage;
    }
    return null;
  }

  static String? validateQuantity(String? value) {
    if (parseQuantity(value) == null) {
      return quantityInvalidMessage;
    }
    return null;
  }

  /// Parses a quantity typed by the user. Accepts a comma as the decimal
  /// separator (common on Vietnamese keyboards). Returns null when the text
  /// is empty, not a number, or not positive.
  static double? parseQuantity(String? value) {
    if (value == null) {
      return null;
    }
    final normalised = value.trim().replaceAll(',', '.');
    if (normalised.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(normalised);
    if (parsed == null || parsed <= 0) {
      return null;
    }
    return parsed;
  }
}
