import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'food_item.dart';

/// A quick-pick template for common foods.
///
/// [suggestedDays] is an ESTIMATE of shelf life in [zone], offered to speed
/// up data entry. It is never presented as a safety guarantee: the date
/// printed on the packaging and the food's actual condition always win, and
/// the user can edit the suggested date before saving.
class FoodTemplate {
  const FoodTemplate({
    required this.name,
    required this.zone,
    required this.suggestedDays,
    required this.unit,
    this.nameEn,
    this.isEstimate = false,
  });

  final String name;
  final StorageZone zone;
  final int suggestedDays;
  final String unit;

  /// English name, when the catalogue entry carries one (v2 catalogue).
  final String? nameEn;

  /// True when [suggestedDays] is an estimate rather than a figure taken
  /// from a published food-storage guide (v2 catalogue provenance flag).
  final bool isEstimate;

  /// Suggested expiry date when the item is stored on [fromDate].
  DateTime suggestedExpiry({DateTime? fromDate}) {
    final base = fromDate ?? DateTime.now();
    final day = DateTime(base.year, base.month, base.day);
    return day.add(Duration(days: suggestedDays));
  }

  factory FoodTemplate.fromJson(Map<String, dynamic> json) {
    return FoodTemplate(
      name: json['name'] as String,
      zone: StorageZone.values.byName(json['zone'] as String),
      suggestedDays: (json['suggestedDays'] as num).toInt(),
      unit: (json['unit'] as String?) ?? 'item',
      nameEn: json['nameEn'] as String?,
      isEstimate: (json['isEstimate'] as bool?) ?? false,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'name': name,
      if (nameEn != null) 'nameEn': nameEn,
      'zone': zone.name,
      'suggestedDays': suggestedDays,
      'unit': unit,
      'isEstimate': isEstimate,
    };
  }
}

/// Loads the bundled template catalogue.
///
/// The catalogue lives in a single data file
/// (`assets/templates/food_templates.json`) so it can be replaced or extended
/// without touching code. Tests inject [readAsset] to parse fixture JSON
/// without going through the asset bundle.
class FoodTemplateCatalog {
  const FoodTemplateCatalog._();

  static const String assetPath = 'assets/templates/food_templates.json';

  static Future<List<FoodTemplate>> load({
    Future<String> Function(String path)? readAsset,
  }) async {
    final read = readAsset ?? rootBundle.loadString;
    final raw = await read(assetPath);
    return parse(raw);
  }

  static List<FoodTemplate> parse(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Template file must be a JSON object.');
    }
    final entries = decoded['templates'];
    if (entries is! List) {
      throw const FormatException('Template file must contain a list.');
    }
    return entries
        .map(
          (entry) =>
              FoodTemplate.fromJson(Map<String, dynamic>.from(entry as Map)),
        )
        .toList(growable: false);
  }
}
