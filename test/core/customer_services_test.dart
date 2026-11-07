import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/api_client.dart';
import 'package:jimmy_wax_app/core/data/api_store_repository.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

void main() {
  test(
    'historical order keeps archived lines, original prices, status and return item IDs',
    () async {
      final client = ApiClient(
        origin: Uri.parse('https://api.store.test'),
        httpClient: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'id': 'order-1',
              'orderNumber': 'JW-1',
              'status': 'shipped',
              'paymentStatus': 'paid',
              'paymentMethod': 'online',
              'totalPaise': 23900,
              'createdAt': '2026-10-01T00:00:00Z',
              'address': {'city': 'Mumbai'},
              'lines': [
                {
                  'orderItemId': 41,
                  'productId': 'archived-product',
                  'variantId': 'old-pack',
                  'productName': 'Original product name',
                  'variantTitle': 'Original size',
                  'unitPricePaise': 11950,
                  'quantity': 2,
                  'lineTotalPaise': 23900,
                  'assetPath': '/v1/media/old.webp',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      await client.adoptSession({
        'accessToken': 'access',
        'refreshToken': 'refresh',
        'expiresIn': 900,
        'user': {},
      });
      final order = await ApiStoreRepository(client).orderDetail('order-1');
      expect(order.items.length, 2);
      expect(order.items.first.name, 'Original product name');
      expect(order.items.first.price, const Money(11950));
      expect(
        order.items.first.asset,
        'https://api.store.test/v1/media/old.webp',
      );
      expect(order.status, 'shipped');
      expect(order.lines.single.orderItemId, 41);
    },
  );
  test(
    'order history preserves server cursors without assuming one latest order',
    () async {
      final client = ApiClient(
        origin: Uri.parse('https://api.store.test'),
        httpClient: MockClient((request) async {
          expect(request.url.queryParameters['cursor'], 'opaque');
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'o',
                  'orderNumber': 'JW-2',
                  'status': 'delivered',
                  'paymentMethod': 'cod',
                  'totalPaise': 10000,
                },
              ],
              'nextCursor': 'next',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      await client.adoptSession({
        'accessToken': 'access',
        'refreshToken': 'refresh',
        'expiresIn': 900,
        'user': {},
      });
      final page = await ApiStoreRepository(
        client,
      ).orderHistory(cursor: 'opaque');
      expect(page.items.single.status, 'delivered');
      expect(page.items.single.items, isEmpty);
      expect(page.nextCursor, 'next');
    },
  );
}
