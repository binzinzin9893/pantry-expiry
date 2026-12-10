import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/theme/app_theme.dart';

/// The app bundles Be Vietnam Pro and uses it as the default family so
/// Vietnamese diacritics render identically on every device (device
/// report 2026-12-10: the stock font on the test emulator rendered
/// Vietnamese text inconsistently). If the family ever falls out of the
/// theme, these tests fail before a build ships.
void main() {
  test('light theme renders text in Be Vietnam Pro', () {
    final theme = AppTheme.light();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'BeVietnamPro');
    expect(theme.textTheme.titleLarge?.fontFamily, 'BeVietnamPro');
  });

  test('dark theme renders text in Be Vietnam Pro', () {
    final theme = AppTheme.dark();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'BeVietnamPro');
  });
}
