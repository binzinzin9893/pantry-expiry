import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pantry_expiry/features/pantry/data/open_food_facts_client.dart';

String _body(Map<String, Object?> json) => jsonEncode(json);

void main() {
  group('OpenFoodFactsClient.parseResponse', () {
    test('found product: Vietnamese name preferred, brand prepended', () {
      final product = OpenFoodFactsClient.parseResponse(
        _body({
          'status': 1,
          'product': {
            'product_name': 'Fresh Milk',
            'product_name_vi': 'Sữa tươi tiệt trùng',
            'brands': 'Vinamilk, Vinamilk Vietnam',
          },
        }),
      );
      expect(product?.name, 'Sữa tươi tiệt trùng');
      expect(product?.brand, 'Vinamilk');
      expect(product?.displayName, 'Vinamilk Sữa tươi tiệt trùng');
    });

    test('English mode prefers the default name, falls back to Vietnamese', () {
      final both = OpenFoodFactsClient.parseResponse(
        _body({
          'status': 1,
          'product': {
            'product_name': 'Fresh Milk',
            'product_name_vi': 'Sữa tươi',
          },
        }),
        preferVietnamese: false,
      );
      expect(both?.name, 'Fresh Milk');

      final viOnly = OpenFoodFactsClient.parseResponse(
        _body({
          'status': 1,
          'product': {'product_name_vi': 'Sữa tươi'},
        }),
        preferVietnamese: false,
      );
      expect(viOnly?.name, 'Sữa tươi');
    });

    test('brand already inside the name is not duplicated', () {
      final product = OpenFoodFactsClient.parseResponse(
        _body({
          'status': 1,
          'product': {
            'product_name': 'Vinamilk Fresh Milk',
            'brands': 'Vinamilk',
          },
        }),
      );
      expect(product?.displayName, 'Vinamilk Fresh Milk');
    });

    test('not found, missing fields and malformed payloads return null', () {
      expect(
        OpenFoodFactsClient.parseResponse(_body({'status': 0})),
        isNull,
      );
      expect(
        OpenFoodFactsClient.parseResponse(
          _body({'status': 1, 'product': <String, Object?>{}}),
        ),
        isNull,
      );
      expect(
        OpenFoodFactsClient.parseResponse(
          _body({
            'status': 1,
            'product': {'product_name': '   ', 'brands': 'X'},
          }),
        ),
        isNull,
      );
      expect(OpenFoodFactsClient.parseResponse('not json'), isNull);
      expect(OpenFoodFactsClient.parseResponse('[1,2]'), isNull);
    });
  });

  group('OpenFoodFactsClient.lookup', () {
    test('200 response resolves the product', () async {
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          expect(request.url.host, 'world.openfoodfacts.org');
          expect(request.url.path, contains('8934563138168'));
          return http.Response.bytes(
            utf8.encode(
              _body({
                'status': 1,
                'product': {'product_name_vi': 'Sữa tươi', 'brands': 'TH'},
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final product = await client.lookup('8934563138168');
      expect(product?.displayName, 'TH Sữa tươi');
    });

    test('HTTP errors and network failures return null, never throw', () async {
      final notFound = OpenFoodFactsClient(
        client: MockClient((_) async => http.Response('{}', 404)),
      );
      expect(await notFound.lookup('000'), isNull);

      final offline = OpenFoodFactsClient(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      expect(await offline.lookup('8934563138168'), isNull);
    });
  });
}
