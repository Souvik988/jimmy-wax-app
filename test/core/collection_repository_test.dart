import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/api_client.dart';
import 'package:jimmy_wax_app/core/data/api_store_repository.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

void main() {
  test(
    'collection actions load real public membership and integer prices',
    () async {
      late http.Request request;
      final repo = ApiStoreRepository(
        ApiClient(
          origin: Uri.parse('https://api.example.com'),
          httpClient: MockClient((r) async {
            request = r;
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'care-kit',
                    'categoryId': 'kits',
                    'name': 'Care kit',
                    'subtitle': 'Leather care essentials',
                    'variant': {
                      'id': 'care-kit-v',
                      'pricePaise': 79900,
                      'comparePaise': 99900,
                      'available': true,
                      'availableQuantity': 5,
                    },
                    'media': [
                      {
                        'assetPath':
                            'assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg',
                      },
                    ],
                  },
                ],
                'nextCursor': null,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      final products = await repo.fetchCollection('complete-care');
      expect(request.url.path, '/v1/collections/complete-care/products');
      expect(request.headers.containsKey('authorization'), isFalse);
      expect(products.single.id, 'care-kit');
      expect(products.single.price, const Money(79900));
      expect(products.single.stockQuantity, 5);
    },
  );

  test(
    'invalid collection paths are rejected before any HTTP request',
    () async {
      var requests = 0;
      final repo = ApiStoreRepository(
        ApiClient(
          origin: Uri.parse('https://api.example.com'),
          httpClient: MockClient((_) async {
            requests++;
            return http.Response('', 500);
          }),
        ),
      );
      for (final slug in ['../cart', '/v1/me', 'care?token=bad', '', 'Care']) {
        await expectLater(repo.fetchCollection(slug), throwsFormatException);
      }
      expect(requests, 0);
    },
  );
}
