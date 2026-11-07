import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/api_client.dart';
import 'package:jimmy_wax_app/core/data/api_store_repository.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/otp_failure.dart';
import 'package:jimmy_wax_app/core/data/store_repository.dart';
import 'package:jimmy_wax_app/core/errors/api_failure.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _session({
  String? email = 'a@b.test',
  String? phone,
  int expiresIn = 900,
}) => {
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
  'expiresIn': expiresIn,
  'tokenType': 'Bearer',
  'aal': 'aal1',
  'user': {'id': 'u1', 'email': email, 'phone': phone, 'emailVerified': false},
};

Map<String, dynamic> _product(
  String id, {
  int price = 29900,
  int? compare = 39900,
}) => {
  'id': id,
  'categoryId': 'polish',
  'name': 'Name $id',
  'subtitle': 'Sub',
  'description': 'Desc',
  'keyBenefits': ['A'],
  'suitableSurfaces': null,
  'boxContents': null,
  'variant': {
    'id': '$id-v',
    'sku': 'S',
    'title': 'T',
    'pricePaise': price,
    'comparePaise': compare,
    'currency': 'INR',
    'available': true,
    'availableQuantity': 7,
  },
  'media': [
    {'assetPath': 'assets/runtime/products/$id.jpg', 'alt': 'x'},
  ],
};

ApiStoreRepository _repo(MockClientHandler h, {TokenStore? store}) =>
    ApiStoreRepository(
      ApiClient(
        origin: Uri.parse('http://10.0.2.2:8080'),
        store: store ?? InMemoryTokenStore(),
        httpClient: MockClient(h),
      ),
    );

void main() {
  const product = Product(
    id: 'p1',
    variantId: 'p1-v',
    stockQuantity: 5,
    name: 'P1',
    subtitle: 's',
    price: Money(29900),
    mrp: Money(39900),
    asset: 'a.jpg',
    category: 'Polish',
  );

  test('catalogue follows pagination and keeps integer paise', () async {
    final seen = <String>[];
    final repo = _repo((req) async {
      seen.add(req.url.toString());
      if (req.url.queryParameters['cursor'] == null) {
        return _json({
          'items': [_product('one')],
          'nextCursor': 'c2',
        });
      }
      return _json({
        'items': [_product('two', price: 49900, compare: null)],
        'nextCursor': null,
      });
    });
    final items = await repo.fetchCatalog();
    expect(items.map((p) => p.id), ['one', 'two']);
    expect(items.first.price, const Money(29900));
    expect(items.last.mrp, const Money(49900)); // no MRP ⇒ same as price
    expect(items.first.variantId, 'one-v');
    expect(items.first.stockQuantity, 7);
    expect(seen, hasLength(2));
  });

  test(
    'settings expose the COD fee and GST basis; COD fee applies only to Cash on Delivery',
    () async {
      final repo = _repo(
        (_) async => _json({
          'shippingFeePaise': 4000,
          'freeShippingThresholdPaise': 200000,
          'codEnabled': true,
          'codMaxOrderPaise': null,
          'codFeePaise': 2500,
          'gstRateBps': 1800,
          'taxInclusive': true,
          'checkoutOpen': true,
          'deliveryEstimate': '3–5 business days',
          'currency': 'INR',
        }),
      );
      final s = await repo.fetchSettings();
      expect(s.codFeeFor('Cash on Delivery'), const Money(2500));
      expect(s.codFeeFor('UPI'), const Money.zero());
      expect(s.gstRateBps, 1800);
      expect(s.canCheckout, isTrue);
      expect(s.shippingFor(const Money(199999)), const Money(4000));
      expect(s.shippingFor(const Money(200000)), const Money.zero());
    },
  );

  test(
    'email sign-in stores the refresh token securely and sends the bearer token',
    () async {
      final store = InMemoryTokenStore();
      String? bearer;
      final repo = _repo((req) async {
        if (req.url.path == '/v1/auth/login') return _json(_session());
        bearer = req.headers['authorization'];
        return _json({
          'id': 'c',
          'version': 1,
          'currency': 'INR',
          'lines': [],
          'subtotalPaise': 0,
        });
      }, store: store);
      expect(repo.isAuthenticated, isFalse);
      await repo.signIn(' a@b.test ', 'Correct-Horse-9!');
      expect(repo.isAuthenticated, isTrue);
      expect(repo.currentEmail, 'a@b.test');
      expect(await store.readRefreshToken(), 'refresh-1');
      await repo.replaceCart(const []);
      expect(bearer, 'Bearer access-1');
    },
  );

  test(
    'an expired access token is refreshed ONCE even for parallel calls, and the new refresh token is kept',
    () async {
      var refreshes = 0;
      final store = InMemoryTokenStore();
      final repo = _repo((req) async {
        if (req.url.path == '/v1/auth/login') {
          return _json(_session(expiresIn: 1)); // already "expiring"
        }
        if (req.url.path == '/v1/auth/refresh') {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          expect(jsonDecode(req.body)['refreshToken'], 'refresh-1');
          return _json({
            'accessToken': 'access-2',
            'refreshToken': 'refresh-2',
            'expiresIn': 900,
            'tokenType': 'Bearer',
            'aal': 'aal1',
          });
        }
        expect(req.headers['authorization'], 'Bearer access-2');
        return _json({
          'id': 'c',
          'version': 1,
          'currency': 'INR',
          'lines': [],
          'subtotalPaise': 0,
        });
      }, store: store);
      await repo.signIn('a@b.test', 'Correct-Horse-9!');
      await Future.wait([
        repo.replaceCart(const []),
        repo.replaceCart(const []),
        repo.replaceCart(const []),
      ]);
      expect(refreshes, 1);
      expect(await store.readRefreshToken(), 'refresh-2');
    },
  );

  test('a refresh the server rejects signs the customer out', () async {
    final store = InMemoryTokenStore();
    final repo = _repo((req) async {
      if (req.url.path == '/v1/auth/login') {
        return _json(_session(expiresIn: 1));
      }
      return _json({
        'error': {
          'code': 'UNAUTHENTICATED',
          'message': 'Sign in again',
          'requestId': 'r1',
          'retryable': false,
        },
      }, 401);
    }, store: store);
    await repo.signIn('a@b.test', 'Correct-Horse-9!');
    final events = <bool>[];
    repo.authChanges.listen(events.add);
    await expectLater(repo.replaceCart(const []), throwsA(isA<ApiFailure>()));
    await Future<void>.delayed(Duration.zero);
    expect(repo.isAuthenticated, isFalse);
    expect(await store.readRefreshToken(), isNull);
    expect(events, contains(false));
  });

  test(
    'phone OTP: success signs in with a masked label; every server error maps to a readable kind',
    () async {
      final answers = <int, http.Response>{};
      var call = 0;
      final repo = _repo((req) async {
        call++;
        return answers[call]!;
      });
      OtpFailure? fail;
      Future<void> attempt(Future<void> Function() f) async {
        fail = null;
        try {
          await f();
        } on OtpFailure catch (e) {
          fail = e;
        }
      }

      Map<String, dynamic> err(String code) => {
        'error': {
          'code': code,
          'message': 'm',
          'requestId': 'r',
          'retryable': false,
        },
      };

      answers[1] = _json({'accepted': true, 'expiresInSeconds': 300}, 202);
      await repo.requestPhoneOtp('+919800000001');
      answers[2] = _json(_session(email: null, phone: '+91 ••••••0001'));
      await repo.verifyPhoneOtp('+919800000001', '123456');
      expect(repo.isAuthenticated, isTrue);
      expect(repo.currentEmail, '+91 ••••••0001');

      answers[3] = _json(err('OTP_INVALID'), 401);
      await attempt(() => repo.verifyPhoneOtp('+919800000001', '000000'));
      expect(fail?.kind, OtpFailureKind.invalidCode);
      answers[4] = _json(err('OTP_EXPIRED'), 401);
      await attempt(() => repo.verifyPhoneOtp('+919800000001', '000000'));
      expect(fail?.kind, OtpFailureKind.expired);
      answers[5] = _json(err('OTP_UNAVAILABLE'), 503);
      await attempt(() => repo.requestPhoneOtp('+919876543210'));
      expect(fail?.kind, OtpFailureKind.unavailable);
      answers[6] = _json(err('RATE_LIMITED'), 429);
      await attempt(() => repo.requestPhoneOtp('+919876543210'));
      expect(fail?.kind, OtpFailureKind.rateLimited);
    },
  );

  test(
    'placing an order: quote → order; a lost response is retried with the SAME idempotency key',
    () async {
      final keys = <String?>[];
      var orderCalls = 0;
      final repo = _repo((req) async {
        switch ('${req.method} ${req.url.path}') {
          case 'POST /v1/auth/login':
            return _json(_session());
          case 'GET /v1/cart':
            return _json({
              'id': 'c',
              'version': 1,
              'currency': 'INR',
              'lines': [],
              'subtotalPaise': 0,
            });
          case 'PUT /v1/cart/lines/p1-v':
            return _json({
              'id': 'c',
              'version': 2,
              'currency': 'INR',
              'lines': [],
              'subtotalPaise': 0,
            });
          case 'POST /v1/checkout/quotes':
            expect(jsonDecode(req.body), {
              'addressId': 'addr-1',
              'paymentMethod': 'cod',
            });
            return _json({'id': 'quote-1', 'totalPaise': 36400}, 201);
          case 'POST /v1/orders':
            orderCalls++;
            keys.add(
              req.headers['Idempotency-Key'] ?? req.headers['idempotency-key'],
            );
            if (orderCalls == 1) {
              throw http.ClientException('connection reset'); // response lost
            }
            return _json({
              'id': 'o1',
              'orderNumber': 'JW-20261003-ABCD1234',
              'totalPaise': 36400,
              'codFeePaise': 2500,
              'address': {'name': 'A', 'pin': '743287'},
              'lines': [
                {
                  'orderItemId': 1,
                  'productId': 'p1',
                  'variantId': 'p1-v',
                  'productName': 'P1',
                  'variantTitle': 'Original',
                  'unitPricePaise': 29900,
                  'assetPath': 'a.jpg',
                  'lineTotalPaise': 29900,
                  'quantity': 1,
                },
              ],
            }, 201);
        }
        return _json({
          'error': {
            'code': 'NOT_FOUND',
            'message': 'x',
            'requestId': 'r',
            'retryable': false,
          },
        }, 404);
      });
      await repo.signIn('a@b.test', 'Correct-Horse-9!');
      final order = await repo.placeOrder(
        addressId: 'addr-1',
        paymentMethod: 'Cash on Delivery',
        cart: const [product],
        catalog: const [product],
      );
      expect(order.id, 'JW-20261003-ABCD1234');
      expect(
        order.payable,
        const Money(36400),
      ); // exactly what the server charged (incl. ₹25 COD fee)
      expect(order.items, hasLength(1));
      expect(order.deliveryAddress['pin'], '743287');
      expect(orderCalls, 2);
      expect(keys.first, isNotNull);
      expect(keys.toSet(), hasLength(1));
    },
  );

  test(
    'stock conflicts surface the server message and the offending lines',
    () async {
      final repo = _repo((req) async {
        if (req.url.path == '/v1/auth/login') return _json(_session());
        if (req.url.path == '/v1/cart') {
          return _json({
            'id': 'c',
            'version': 1,
            'currency': 'INR',
            'lines': [],
            'subtotalPaise': 0,
          });
        }
        if (req.method == 'PUT') {
          return _json({
            'id': 'c',
            'version': 2,
            'currency': 'INR',
            'lines': [],
            'subtotalPaise': 0,
          });
        }
        return _json({
          'error': {
            'code': 'STOCK_SHORTAGE',
            'message': 'Some items do not have enough stock',
            'requestId': 'req-1',
            'retryable': false,
            'lines': [
              {'variantId': 'p1-v', 'requested': 3, 'available': 1},
            ],
          },
        }, 409);
      });
      await repo.signIn('a@b.test', 'Correct-Horse-9!');
      try {
        await repo.placeOrder(
          addressId: 'a',
          paymentMethod: 'Cash on Delivery',
          cart: const [product],
          catalog: const [product],
        );
        fail('should have thrown');
      } on ApiFailure catch (e) {
        expect(e.kind, ApiFailureKind.stockConflict);
        expect(e.lines.single['available'], 1);
        expect(describeError(e), 'Some items do not have enough stock');
        expect(e.correlationId, 'req-1');
      }
    },
  );

  test('replaceCart sends only the lines that changed', () async {
    final puts = <String>[];
    final repo = _repo((req) async {
      if (req.url.path == '/v1/auth/login') return _json(_session());
      if (req.method == 'GET') {
        return _json({
          'id': 'c',
          'version': 1,
          'currency': 'INR',
          'subtotalPaise': 0,
          'lines': [
            {'variantId': 'keep-v', 'quantity': 2},
            {'variantId': 'drop-v', 'quantity': 1},
          ],
        });
      }
      puts.add('${req.url.path} ${req.body}');
      return _json({
        'id': 'c',
        'version': 2,
        'currency': 'INR',
        'lines': [],
        'subtotalPaise': 0,
      });
    });
    await repo.signIn('a@b.test', 'Correct-Horse-9!');
    Product p(String v) => Product(
      id: v,
      variantId: v,
      stockQuantity: 5,
      name: v,
      subtitle: '',
      price: const Money(100),
      mrp: const Money(100),
      asset: 'a',
      category: 'x',
    );
    await repo.replaceCart([p('keep-v'), p('keep-v'), p('new-v')]);
    expect(puts.toSet(), {
      '/v1/cart/lines/drop-v {"quantity":0}',
      '/v1/cart/lines/new-v {"quantity":1}',
    });
  });

  test(
    'coupons: syncs the cart, applies the code, and surfaces the server reason',
    () async {
      final calls = <String>[];
      final repo = _repo((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.url.path == '/v1/auth/login') return _json(_session());
        if (req.url.path == '/v1/cart/coupon' && req.method == 'POST') {
          if (req.body.contains('BADCODE')) {
            return _json({
              'error': {
                'code': 'COUPON_INVALID',
                'message': 'This code is not valid',
                'requestId': 'r',
                'retryable': false,
                'reason': 'unknown',
              },
            }, 422);
          }
          return _json({
            'couponCode': 'WELCOME50',
            'description': 'Welcome offer',
            'kind': 'flat',
            'discountPaise': 5000,
            'freeShipping': false,
          });
        }
        if (req.url.path == '/v1/cart/coupon') return http.Response('', 204);
        return _json({
          'id': 'c',
          'version': 1,
          'currency': 'INR',
          'lines': [],
          'subtotalPaise': 0,
        });
      });
      await repo.signIn('a@b.test', 'Correct-Horse-9!');
      final applied = await repo.applyCoupon(' welcome50 ', const []);
      expect(applied.code, 'WELCOME50');
      expect(applied.discount, const Money(5000));
      expect(applied.freeShipping, isFalse);
      expect(
        calls,
        contains('GET /v1/cart'),
        reason: 'the server cart is synced first',
      );
      await expectLater(
        repo.applyCoupon('BADCODE', const []),
        throwsA(
          isA<ApiFailure>().having(
            (e) => e.message,
            'message',
            'This code is not valid',
          ),
        ),
      );
      await repo.removeCoupon();
      expect(calls.last, 'DELETE /v1/cart/coupon');
    },
  );

  test('settings carry the operator pause and its message', () async {
    final repo = _repo(
      (req) async => _json({
        'shippingFeePaise': 4000,
        'freeShippingThresholdPaise': 200000,
        'codEnabled': true,
        'codMaxOrderPaise': null,
        'checkoutOpen': false,
        'ordersPaused': true,
        'pauseMessage': 'Back on Monday',
        'deliveryEstimate': '3–5 business days',
        'codFeePaise': 2500,
        'gstRateBps': 1800,
        'taxInclusive': true,
      }),
    );
    final s = await repo.fetchSettings();
    expect(s.ordersPaused, isTrue);
    expect(s.pauseMessage, 'Back on Monday');
    expect(s.canCheckout, isFalse);
  });

  group('online payment', () {
    test(
      'placing an online order quotes "online" and marks it payment-pending',
      () async {
        String? quotedMethod;
        final repo = _repo((req) async {
          switch ('${req.method} ${req.url.path}') {
            case 'POST /v1/auth/login':
              return _json(_session());
            case 'GET /v1/cart':
              return _json({
                'id': 'c',
                'version': 1,
                'currency': 'INR',
                'lines': [],
                'subtotalPaise': 0,
              });
            case 'PUT /v1/cart/lines/p1-v':
              return _json({
                'id': 'c',
                'version': 2,
                'currency': 'INR',
                'lines': [],
                'subtotalPaise': 0,
              });
            case 'POST /v1/checkout/quotes':
              quotedMethod =
                  (jsonDecode(req.body) as Map)['paymentMethod'] as String;
              return _json({'id': 'quote-1', 'totalPaise': 33900}, 201);
            case 'POST /v1/orders':
              return _json({
                'id': '11111111-1111-4111-8111-111111111111',
                'orderNumber': 'JW-20261013-ONLINE01',
                'status': 'pending_payment',
                'paymentMethod': 'online',
                'totalPaise': 33900,
                'address': {'name': 'A', 'pin': '743287'},
                'lines': [
                  {
                    'orderItemId': 1,
                    'productId': 'p1',
                    'variantId': 'p1-v',
                    'productName': 'P1',
                    'variantTitle': 'Original',
                    'unitPricePaise': 29900,
                    'assetPath': 'a.jpg',
                    'lineTotalPaise': 29900,
                    'quantity': 1,
                  },
                ],
              }, 201);
          }
          return _json({
            'error': {
              'code': 'NOT_FOUND',
              'message': 'x',
              'requestId': 'r',
              'retryable': false,
            },
          }, 404);
        });
        await repo.signIn('a@b.test', 'Correct-Horse-9!');
        final order = await repo.placeOrder(
          addressId: 'addr-1',
          paymentMethod: kPayOnline,
          cart: const [product],
          catalog: const [product],
        );
        expect(quotedMethod, 'online');
        expect(order.paymentMethod, kPayOnline);
        expect(order.paymentPending, isTrue);
        expect(order.serverId, '11111111-1111-4111-8111-111111111111');
        expect(order.payable, const Money(33900));
      },
    );

    test(
      'createPaymentLink returns the signed link; paymentStatus reads only server state',
      () async {
        final states = <Map<String, Object?>>[
          {
            'orderStatus': 'pending_payment',
            'paymentStatus': 'pending',
            'attempts': [],
          },
          {
            'orderStatus': 'pending_payment',
            'paymentStatus': 'pending',
            'attempts': [
              {'status': 'failed'},
            ],
          },
          {
            'orderStatus': 'expired',
            'paymentStatus': 'pending',
            'attempts': [],
          },
          {
            'orderStatus': 'placed',
            'paymentStatus': 'paid',
            'attempts': [
              {'status': 'captured'},
            ],
          },
        ];
        var i = 0;
        final repo = _repo((req) async {
          switch ('${req.method} ${req.url.path}') {
            case 'POST /v1/auth/login':
              return _json(_session());
            case 'POST /v1/orders/o1/payment-link':
              return _json({
                'url': 'http://10.0.2.2:8080/v1/payments/razorpay/start?t=abc',
                'expiresAt': '2026-10-13T10:10:00.000Z',
                'attempt': {},
              }, 201);
            case 'GET /v1/orders/o1/payment':
              return _json({'orderId': 'o1', ...states[i++]});
          }
          return _json({
            'error': {
              'code': 'NOT_FOUND',
              'message': 'x',
              'requestId': 'r',
              'retryable': false,
            },
          }, 404);
        });
        await repo.signIn('a@b.test', 'Correct-Horse-9!');
        expect(
          (await repo.createPaymentLink('o1')).queryParameters['t'],
          'abc',
        );
        expect(await repo.paymentStatus('o1'), OnlinePaymentStatus.pending);
        expect(await repo.paymentStatus('o1'), OnlinePaymentStatus.failed);
        expect(await repo.paymentStatus('o1'), OnlinePaymentStatus.closed);
        expect(await repo.paymentStatus('o1'), OnlinePaymentStatus.paid);
      },
    );
  });
}
