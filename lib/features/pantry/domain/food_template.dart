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
    this.units = const [],
    this.unitsEn = const [],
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

  /// Units this food is typically bought/measured in, Vietnamese
  /// (v3 catalogue): milk -> [ml, Lít, hộp, chai], chicken pieces ->
  /// [miếng, kg, khay], eggs -> [quả, vỉ, hộp]. Offered as quick-pick
  /// chips in the item form; the user can always type a free unit.
  final List<String> units;

  /// English translations of [units], position-parallel to it.
  final List<String> unitsEn;

  /// The suggested units in the requested language, falling back to the
  /// Vietnamese list when no English list exists.
  List<String> unitsForLanguage({required bool english}) {
    if (english && unitsEn.isNotEmpty) {
      return unitsEn;
    }
    return units;
  }

  /// Suggested expiry date when the item is stored on [fromDate].
  DateTime suggestedExpiry({DateTime? fromDate}) {
    final base = fromDate ?? DateTime.now();
    final day = DateTime(base.year, base.month, base.day);
    return day.add(Duration(days: suggestedDays));
  }

  factory FoodTemplate.fromJson(Map<String, dynamic> json) {
    final units = _stringList(json['units']);
    return FoodTemplate(
      name: json['name'] as String,
      zone: StorageZone.values.byName(json['zone'] as String),
      suggestedDays: (json['suggestedDays'] as num).toInt(),
      // The primary unit defaults to the first suggested unit, so
      // applying a template pre-fills a sensible unit (milk -> ml).
      unit:
          (json['unit'] as String?) ??
          (units.isNotEmpty ? units.first : 'item'),
      nameEn: json['nameEn'] as String?,
      isEstimate: (json['isEstimate'] as bool?) ?? false,
      units: units,
      unitsEn: _stringList(json['unitsEn']),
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
      if (units.isNotEmpty) 'units': units,
      if (unitsEn.isNotEmpty) 'unitsEn': unitsEn,
    };
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.map((entry) => entry.toString()).toList(growable: false);
    }
    return const [];
  }
}

/// Resolves which unit suggestions the item form shows for a food name.
///
/// A name matching a catalogue template (exactly, or by containment in
/// either language) yields that template's units; anything else yields
/// the common set. Suggestions never restrict input — the unit field
/// stays free text.
class UnitSuggestions {
  const UnitSuggestions._();

  /// Fallback set when the food is unknown: the units a Vietnamese
  /// kitchen reaches for most.
  static const List<String> commonVi = [
    'cái',
    'hộp',
    'gói',
    'chai',
    'kg',
    'g',
    'Lít',
    'ml',
  ];

  /// English counterpart of [commonVi], position-parallel to it.
  static const List<String> commonEn = [
    'piece',
    'box',
    'pack',
    'bottle',
    'kg',
    'g',
    'L',
    'ml',
  ];

  /// The template whose units apply to [name], or null when no
  /// catalogue entry matches.
  static FoodTemplate? match(String name, List<FoodTemplate> templates) {
    final needle = name.trim().toLowerCase();
    if (needle.isEmpty) {
      return null;
    }
    for (final template in templates) {
      if (template.name.toLowerCase() == needle ||
          template.nameEn?.toLowerCase() == needle) {
        return template;
      }
    }
    if (needle.length < 3) {
      return null;
    }
    for (final template in templates) {
      final vi = template.name.toLowerCase();
      final en = template.nameEn?.toLowerCase();
      if (vi.contains(needle) ||
          needle.contains(vi) ||
          (en != null && (en.contains(needle) || needle.contains(en)))) {
        return template;
      }
    }
    return null;
  }

  /// Suggested units for [name] in the requested language.
  static List<String> forName(
    String name,
    List<FoodTemplate> templates, {
    required bool english,
  }) {
    final template = match(name, templates);
    if (template != null && template.units.isNotEmpty) {
      return template.unitsForLanguage(english: english);
    }
    return english ? commonEn : commonVi;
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
