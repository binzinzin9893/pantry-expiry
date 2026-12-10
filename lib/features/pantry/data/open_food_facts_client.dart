import 'dart:convert';

import 'package:http/http.dart' as http;

/// A product found in the Open Food Facts database.
class OffProduct {
  const OffProduct({required this.name, this.brand});

  final String name;
  final String? brand;

  /// Name shown in the form, with the brand prepended when the product
  /// name does not already contain it.
  String get displayName {
    final b = brand?.trim() ?? '';
    if (b.isEmpty || name.toLowerCase().contains(b.toLowerCase())) {
      return name;
    }
    return '$b $name';
  }
}

/// Minimal Open Food Facts lookup (public API, no key required).
///
/// This is strictly an accelerator for unknown barcodes: every failure —
/// offline, timeout, not found, malformed payload — returns null so the
/// caller falls back to manual entry without surfacing a technical error.
/// Local barcode memory is always consulted before this client.
class OpenFoodFactsClient {
  OpenFoodFactsClient({http.Client? client, this.timeout = _defaultTimeout})
    : _client = client ?? http.Client();

  static const Duration _defaultTimeout = Duration(seconds: 6);

  final http.Client _client;
  final Duration timeout;

  /// Looks up [barcode]; returns null when the product is unknown or the
  /// lookup cannot complete for any reason.
  Future<OffProduct?> lookup(
    String barcode, {
    bool preferVietnamese = true,
  }) async {
    final code = barcode.trim();
    if (code.isEmpty) {
      return null;
    }
    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/${Uri.encodeComponent(code)}.json',
      {'fields': 'product_name,product_name_vi,brands'},
    );
    try {
      final response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': 'PantryExpiry/1.0 (offline-first pantry app)',
            },
          )
          .timeout(timeout);
      if (response.statusCode != 200) {
        return null;
      }
      // Decode explicitly: product names are Vietnamese/UTF-8 and must
      // not depend on the server declaring a charset.
      return parseResponse(
        utf8.decode(response.bodyBytes),
        preferVietnamese: preferVietnamese,
      );
    } catch (_) {
      // Offline, DNS failure, timeout, TLS error: manual entry it is.
      return null;
    }
  }

  /// Parses an Open Food Facts product response body.
  ///
  /// Returns null for "product not found" (`status: 0`), a missing or
  /// empty product name, and any malformed payload.
  static OffProduct? parseResponse(
    String body, {
    bool preferVietnamese = true,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    if (decoded['status'] != 1) {
      return null;
    }
    final product = decoded['product'];
    if (product is! Map<String, dynamic>) {
      return null;
    }
    final nameVi = _clean(product['product_name_vi']);
    final nameDefault = _clean(product['product_name']);
    final name = preferVietnamese
        ? (nameVi ?? nameDefault)
        : (nameDefault ?? nameVi);
    if (name == null) {
      return null;
    }
    // `brands` is a comma-separated list; the first brand is the label
    // users recognise on the pack.
    final brands = _clean(product['brands']);
    final brand = brands?.split(',').first.trim();
    return OffProduct(
      name: name,
      brand: (brand == null || brand.isEmpty) ? null : brand,
    );
  }

  static String? _clean(Object? raw) {
    if (raw is! String) {
      return null;
    }
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
