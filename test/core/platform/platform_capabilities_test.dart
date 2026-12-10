import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_expiry/core/platform/platform_capabilities.dart';

void main() {
  group('barcodeScanningSupportedFor', () {
    test('mobile platforms with a mobile_scanner implementation', () {
      for (final os in ['android', 'ios', 'macos']) {
        expect(
          barcodeScanningSupportedFor(isWeb: false, operatingSystem: os),
          isTrue,
          reason: os,
        );
      }
    });

    test('Windows and Linux have no implementation: manual entry only', () {
      for (final os in ['windows', 'linux']) {
        expect(
          barcodeScanningSupportedFor(isWeb: false, operatingSystem: os),
          isFalse,
          reason: os,
        );
      }
    });

    test('web is supported regardless of the reported OS', () {
      expect(
        barcodeScanningSupportedFor(isWeb: true, operatingSystem: 'web'),
        isTrue,
      );
    });
  });
}
