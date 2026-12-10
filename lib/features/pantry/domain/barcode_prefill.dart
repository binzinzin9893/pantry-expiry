import 'food_item.dart';

/// Where a [BarcodePrefill] came from, so the form can explain itself.
enum BarcodePrefillSource {
  /// The barcode was already attached to an item in the user's history.
  memory,

  /// The product was found in the Open Food Facts database (online).
  openFoodFacts,

  /// Nothing is known about the barcode yet; the user names it manually.
  unknown,
}

/// Data used to pre-fill the add-item form after a barcode scan.
///
/// Every field except [barcode] is optional: a scan must never block the
/// manual flow, so an unknown code still produces a prefill carrying just
/// the barcode for the user to name.
class BarcodePrefill {
  const BarcodePrefill({
    required this.barcode,
    required this.source,
    this.name,
    this.unit,
    this.zone,
    this.suggestedShelfDays,
  });

  /// Pre-fill from a remembered item: same name, unit and zone, and a
  /// shelf-life suggestion derived from how long the previous copy kept.
  factory BarcodePrefill.fromItem(FoodItem item) {
    final start = item.purchaseDate ?? item.createdAt;
    final shelfDays = item.expiryDate.difference(start).inDays;
    return BarcodePrefill(
      barcode: item.barcode!,
      source: BarcodePrefillSource.memory,
      name: item.name,
      unit: item.unit,
      zone: item.zone,
      suggestedShelfDays: shelfDays > 0 ? shelfDays : null,
    );
  }

  final String barcode;
  final BarcodePrefillSource source;
  final String? name;
  final String? unit;
  final StorageZone? zone;

  /// Suggested days from today until expiry, when a source provides one.
  final int? suggestedShelfDays;
}

/// Finds the most recently updated item carrying [barcode], across all
/// lifecycle states — a used-up or discarded copy is exactly the history
/// that makes re-scanning a familiar product useful.
///
/// Returns null when the barcode has never been attached to an item.
/// Runs fully offline over the already-loaded item list.
FoodItem? findItemByBarcode(List<FoodItem> items, String barcode) {
  final code = barcode.trim();
  if (code.isEmpty) {
    return null;
  }
  FoodItem? best;
  for (final item in items) {
    if (item.barcode != code) {
      continue;
    }
    if (best == null || item.updatedAt.isAfter(best.updatedAt)) {
      best = item;
    }
  }
  return best;
}
