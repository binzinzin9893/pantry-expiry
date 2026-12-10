import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/features/pantry/domain/food_item.dart';
import 'package:pantry_expiry/features/pantry/domain/food_template.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parses template JSON through the injected reader', () async {
    const fixture = '''
    {
      "version": 1,
      "templates": [
        {"name": "Milk", "zone": "fridge", "suggestedDays": 7, "unit": "box"},
        {"name": "Rice", "zone": "dryPantry", "suggestedDays": 180, "unit": "kg"}
      ]
    }
    ''';

    final templates = await FoodTemplateCatalog.load(
      readAsset: (_) async => fixture,
    );

    expect(templates, hasLength(2));
    expect(templates.first.name, 'Milk');
    expect(templates.first.zone, StorageZone.fridge);
    expect(
      templates.first.suggestedExpiry(fromDate: DateTime(2026, 12, 10)),
      DateTime(2026, 12, 17),
    );
  });

  test('parses v2 fields and round-trips through toJson', () {
    const entry = {
      'name': 'Thịt bò xay',
      'nameEn': 'Ground beef (raw)',
      'zone': 'fridge',
      'suggestedDays': 1,
      'isEstimate': false,
    };

    final template = FoodTemplate.fromJson(entry);

    expect(template.nameEn, 'Ground beef (raw)');
    expect(template.isEstimate, isFalse);
    expect(template.unit, 'item');

    final restored = FoodTemplate.fromJson(template.toJson());
    expect(restored.name, template.name);
    expect(restored.nameEn, template.nameEn);
    expect(restored.zone, template.zone);
    expect(restored.suggestedDays, template.suggestedDays);
    expect(restored.isEstimate, template.isEstimate);
  });

  test('the bundled catalogue ships at least 30 valid templates', () async {
    final templates = await FoodTemplateCatalog.load();

    expect(templates.length, greaterThanOrEqualTo(30));
    for (final template in templates) {
      expect(template.name.trim(), isNotEmpty);
      expect(
        template.suggestedDays,
        greaterThan(0),
        reason: '${template.name} must suggest a positive shelf life',
      );
      expect(template.unit.trim(), isNotEmpty);
    }
    // Every zone must be covered so quick-pick works for the whole pantry.
    final zones = templates.map((template) => template.zone).toSet();
    expect(zones, StorageZone.values.toSet());
  });

  test('the v2 catalogue covers the verified 139 preset items', () async {
    final templates = await FoodTemplateCatalog.load();

    // 139 distinct foods, expanded to one entry per suitable storage zone
    // (Muse 10 preset-items v1, verified before import).
    final distinctNames = templates.map((template) => template.name).toSet();
    expect(distinctNames, hasLength(139));
    expect(templates, hasLength(235));

    for (final template in templates) {
      expect(template.nameEn, isNotNull, reason: template.name);
      expect(template.nameEn!.trim(), isNotEmpty, reason: template.name);
      // Shelf-life suggestions must stay inside the plausible range for
      // the zone they describe (verified ranges from the source dataset).
      final maxDays = switch (template.zone) {
        StorageZone.fridge => 200,
        StorageZone.freezer => 365,
        StorageZone.dryPantry => 1825,
      };
      expect(
        template.suggestedDays,
        inInclusiveRange(1, maxDays),
        reason: '${template.name} / ${template.zone.name}',
      );
    }

    // Provenance split from the source dataset: 25 foods are guide-based,
    // the rest are flagged estimates.
    final guideBased = templates
        .where((template) => !template.isEstimate)
        .map((template) => template.name)
        .toSet();
    expect(guideBased, hasLength(25));
  });
}
