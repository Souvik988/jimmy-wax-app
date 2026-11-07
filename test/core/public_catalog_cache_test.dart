import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/api_client.dart';
import 'package:jimmy_wax_app/core/data/api_store_repository.dart';
import 'package:jimmy_wax_app/core/data/public_catalog_cache.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

class _Cache implements PublicCatalogCache {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

final _product = <String, dynamic>{
  'id': 'real-care-kit',
  'categoryId': 'kits',
  'name': 'Real catalog care kit',
  'subtitle': 'Public product',
  'variant': {
    'id': 'real-care-kit-v',
    'pricePaise': 79900,
    'comparePaise': 99900,
    'available': true,
    'availableQuantity': 8,
  },
  'media': [
    {
      'assetPath':
          'assets/runtime/products/jimmy_wax_complete_care_kit_v01.jpg',
    },
  ],
};
ApiStoreRepository _repo(
  _Cache cache,
  MockClientHandler client, {
  String host = 'api.example.com',
}) => ApiStoreRepository(
  ApiClient(origin: Uri.https(host), httpClient: MockClient(client)),
  publicCatalogCache: cache,
);

void main() {
  test(
    'cold offline catalog contains only genuine last-good public API products',
    () async {
      final cache = _Cache();
      final warm = _repo(
        cache,
        (_) async => http.Response(
          jsonEncode({
            'items': [_product],
            'nextCursor': null,
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      expect((await warm.fetchCatalog()).single.id, 'real-care-kit');
      expect(warm.catalogFromCache, isFalse);
      final cold = _repo(
        cache,
        (_) async => throw http.ClientException('offline'),
      );
      final restored = await cold.restoreCatalog();
      expect(restored!.single.id, 'real-care-kit');
      expect(cold.catalogFromCache, isTrue);
      expect((await cold.fetchCatalog()).single.price, const Money(79900));
      expect(cache.values.keys, [cold.catalogCacheKey]);
      final saved = jsonDecode(cache.values.values.single) as Map;
      expect(saved.keys, ['version', 'origin', 'items']);
      expect(saved.containsKey('cart'), isFalse);
      expect(saved.containsKey('session'), isFalse);
    },
  );

  test(
    'catalog cache is origin-isolated and malformed data falls back safely',
    () async {
      final cache = _Cache();
      final prod = _repo(
        cache,
        (_) async => http.Response(
          jsonEncode({
            'items': [_product],
            'nextCursor': null,
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      await prod.fetchCatalog();
      final staging = _repo(
        cache,
        (_) async => http.Response('', 503),
        host: 'staging.example.com',
      );
      expect(await staging.restoreCatalog(), isNull);
      cache.values[staging.catalogCacheKey] = '{broken';
      expect(await staging.restoreCatalog(), isNull);
      final malformedNetwork = _repo(
        cache,
        (_) async => http.Response(
          jsonEncode({
            'items': [
              {'id': 'bad'},
            ],
            'nextCursor': null,
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      expect(
        (await malformedNetwork.fetchCatalog()).single.id,
        'real-care-kit',
      );
      expect(malformedNetwork.catalogFromCache, isTrue);
    },
  );
}
