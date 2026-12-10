import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Whether barcode scanning can work on the given platform.
///
/// `mobile_scanner` ships implementations for Android, iOS, macOS and
/// web only — there is no Windows (or Linux) implementation, and its
/// still-image analysis (`analyzeImage`) is part of the same plugin, so
/// picking a barcode photo cannot decode anything on Windows either.
/// Manual entry stays available everywhere; the scan entry points check
/// this and explain instead of opening a dead camera screen.
///
/// Pure function over plain values so the gate is unit-testable without
/// a device; [barcodeScanningSupported] is the production reading.
bool barcodeScanningSupportedFor({
  required bool isWeb,
  required String operatingSystem,
}) {
  if (isWeb) {
    return true;
  }
  return operatingSystem == 'android' ||
      operatingSystem == 'ios' ||
      operatingSystem == 'macos';
}

/// Production reading of [barcodeScanningSupportedFor] for this device.
bool get barcodeScanningSupported => barcodeScanningSupportedFor(
  isWeb: kIsWeb,
  // Platform.operatingSystem throws on web, hence the kIsWeb guard.
  operatingSystem: kIsWeb ? 'web' : Platform.operatingSystem,
);
