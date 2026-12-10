import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/i18n/app_strings.dart';

/// Regression gate for the i18n acceptance rule set by the product owner
/// (2026-12-10): switching to English shows the ENTIRE interface in
/// English and switching to Vietnamese shows it entirely in Vietnamese —
/// no mixed languages, no raw keys, on every screen, dialog, bottom
/// sheet, notification, toast and empty state.
///
/// This gate exists because the shopping dialog once rendered raw keys
/// (`shopping_add`, `btn_cancel`, ...) on a real device while every unit
/// test was green: the keys existed in the catalogue, but the dialog
/// could not see the string scope. Three layers are checked here:
///
/// 1. Catalogue completeness — every key carries non-empty VI and EN
///    text, and both languages use the same `{placeholders}` (dynamic
///    strings composed with item names / day counts).
/// 2. Referenced keys — every key literal used from Dart code (direct
///    `t('...')` calls, the onboarding page table, and the notification
///    prefix families) exists in the catalogue.
/// 3. No hardcoded UI text — widget code must not pass natural-language
///    literals to Text/tooltip/label slots; everything user-visible goes
///    through the catalogue.
///
/// Scan limits (stated honestly): the scans are regex-based over
/// `lib/**/*.dart`. They catch string literals in the shapes above;
/// text assembled from fragments (concatenation, ternaries on language)
/// is not detectable this way and remains a code-review responsibility.
/// Enum `label` fields in the domain layer are never rendered (the UI
/// maps enums through the catalogue) and template/user content is data,
/// not interface text, so both are out of scope here.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Snake_case literals that are NOT catalogue keys, with their reason.
  /// Anything new appearing in code must either become a catalogue key
  /// or be added here with a justification.
  const technicalLiterals = {
    'pantry_list_opened', // analytics event name
    'food_item_added', // analytics event name
    'onboarding_done', // local-storage key
    'expiry_reminders', // Android notification channel ID (stable ID)
    'product_name', // Open Food Facts API field name
    'product_name_vi', // Open Food Facts API field name
  };

  /// Prefixes NotificationCopy expands to `<prefix>_title` /
  /// `<prefix>_body`; the expansions must exist in the catalogue.
  const notificationPrefixes = {
    'notif_7d',
    'notif_3d',
    'notif_1d',
    'notif_expired',
  };

  late Map<String, Map<String, String>> table;
  late Map<String, String> sources; // path -> content

  setUpAll(() async {
    final strings = await AppStrings.load();
    table = strings.table;
    sources = {
      for (final entity
          in Directory('lib').listSync(recursive: true).whereType<File>()
          .where((f) => f.path.endsWith('.dart')))
        entity.path: entity.readAsStringSync(),
    };
  });

  test('every catalogue key has non-empty VI and EN text', () {
    final problems = <String>[];
    for (final entry in table.entries) {
      for (final code in ['vi', 'en']) {
        final text = entry.value[code];
        if (text == null || text.trim().isEmpty) {
          problems.add('${entry.key}: missing/empty "$code"');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('dynamic strings use the same placeholders in VI and EN', () {
    final placeholderPattern = RegExp(r'\{[a-zA-Z]+\}');
    final problems = <String>[];
    for (final entry in table.entries) {
      final vi = placeholderPattern
          .allMatches(entry.value['vi'] ?? '')
          .map((m) => m.group(0))
          .toSet();
      final en = placeholderPattern
          .allMatches(entry.value['en'] ?? '')
          .map((m) => m.group(0))
          .toSet();
      if (vi.length != en.length || !vi.containsAll(en)) {
        problems.add('${entry.key}: VI placeholders $vi vs EN $en');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('every key referenced from Dart code exists in the catalogue', () {
    final problems = <String>[];

    // Direct lookups: t('key') / t("key").
    final lookupPattern = RegExp(r"""\.t\(\s*['"]([a-z0-9_]+)['"]""");
    // Any snake_case literal (onboarding page table, dialog keys, ...).
    final literalPattern = RegExp(r"'([a-z][a-z0-9]*(?:_[a-z0-9]+)+)'");

    for (final source in sources.entries) {
      for (final match in lookupPattern.allMatches(source.value)) {
        final key = match.group(1)!;
        if (!table.containsKey(key)) {
          problems.add('${source.key}: t() references missing key "$key"');
        }
      }
      for (final match in literalPattern.allMatches(source.value)) {
        final literal = match.group(1)!;
        if (table.containsKey(literal) ||
            technicalLiterals.contains(literal)) {
          continue;
        }
        if (notificationPrefixes.contains(literal)) {
          for (final suffix in ['title', 'body']) {
            final expanded = '${literal}_$suffix';
            if (!table.containsKey(expanded)) {
              problems.add(
                '${source.key}: notification prefix "$literal" expands '
                'to missing key "$expanded"',
              );
            }
          }
          continue;
        }
        problems.add(
          '${source.key}: snake_case literal "$literal" is neither a '
          'catalogue key nor a documented technical literal',
        );
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no hardcoded natural-language text in widget slots', () {
    // Slots that render user-visible text. The literal's static remainder
    // (interpolations stripped) must contain no letters: pure data
    // compositions like '${quantity} ${unit}' stay legal, sentences and
    // labels do not.
    final slotPatterns = [
      RegExp(r"""Text\(\s*'([^']*)'"""),
      RegExp(r'''Text\(\s*"([^"]*)"'''),
      RegExp(r"""tooltip:\s*'([^']*)'"""),
      RegExp(r"""labelText:\s*'([^']*)'"""),
      RegExp(r"""hintText:\s*'([^']*)'"""),
    ];
    final interpolation = RegExp(r'\$\{[^}]*\}|\$[a-zA-Z_][a-zA-Z0-9_]*');
    final letters = RegExp(r'[A-Za-zÀ-ỹ]');

    final problems = <String>[];
    for (final source in sources.entries) {
      for (final pattern in slotPatterns) {
        for (final match in pattern.allMatches(source.value)) {
          final remainder = match
              .group(1)!
              .replaceAll(interpolation, '')
              .trim();
          if (letters.hasMatch(remainder)) {
            problems.add(
              '${source.key}: hardcoded UI text "$remainder" — route it '
              'through the string catalogue',
            );
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
