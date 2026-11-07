import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jimmy_wax_app/core/data/api_client.dart';
import 'package:jimmy_wax_app/core/data/api_store_repository.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/experience_repository.dart';
import 'package:jimmy_wax_app/core/data/preview_store_repository.dart';
import 'package:jimmy_wax_app/core/data/public_catalog_cache.dart';
import 'package:jimmy_wax_app/core/data/store_repository.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';
import 'package:jimmy_wax_app/main.dart';

import 'support/splash_readiness.dart';

class _MemoryCache implements ExperienceCache {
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

class _PublicCache implements PublicCatalogCache {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async { values[key] = value; }
  @override
  Future<void> remove(String key) async { values.remove(key); }
}

class _PolicyRepository extends PreviewStoreRepository {
  _PolicyRepository({
    this.check = const AppVersionCheck(),
    this.paused = false,
    this.withCart = false,
  }) : super(signedIn: true);
  final AppVersionCheck check;
  final bool paused;
  final bool withCart;
  @override
  Future<AppVersionCheck> checkAppVersion({
    required String platform,
    required String version,
  }) async => check;
  @override
  Future<StoreSettings> fetchSettings() async => StoreSettings(
    shippingFeePaise: 4000,
    freeShippingThresholdPaise: 200000,
    codEnabled: true,
    codMaxOrderPaise: 200000,
    checkoutEnabled: true,
    checkoutPolicyConfirmed: true,
    deliveryEstimate: '3–5 business days',
    ordersPaused: paused,
    pauseMessage: 'Care orders resume tomorrow.',
  );
  @override
  Future<StoreSnapshot> loadUserData(List<Product> catalog) async =>
      StoreSnapshot(
        cart: withCart ? [sampleProducts.first] : const [],
        email: currentEmail,
      );
}

Map<String, dynamic> _publication({
  bool enabled = true,
  int number = 10,
  String first = 'Published first section',
  String second = 'Published second section',
}) => {
  'schemaVersion': 1,
  'channel': 'app',
  'enabled': enabled,
  'release': {'number': number},
  'chrome': {
    'header': {'showDeliverTo': false, 'searchPlaceholder': 'Studio search'},
  },
  'pages': {
    'home': {
      'blocks': [
        {
          'id': 'first-0001',
          'type': 'app.rich_text',
          'visible': true,
          'props': {'markdown': first},
        },
        {
          'id': 'second-001',
          'type': 'app.rich_text',
          'visible': true,
          'props': {'markdown': second},
        },
      ],
    },
  },
  'media': {},
  'content': {},
};
http.Response _ok(Map<String, dynamic> body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  200,
  headers: {'content-type': 'application/json', 'etag': '"fixture"'},
);
ExperienceRepository _experience(
  MockClientHandler handler, {
  ExperienceCache? cache,
}) => ExperienceRepository(
  origin: Uri.parse('https://api.example.com'),
  client: MockClient(handler),
  cache: cache ?? _MemoryCache(),
  refreshInterval: Duration.zero,
);

void _size(WidgetTester tester, Size size, double scale) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _boot(
  WidgetTester tester, {
  required StoreRepository store,
  ExperienceRepository? experience,
}) async {
  await tester.pumpWidget(
    JimmyWaxApp(repository: store, experienceRepository: experience),
  );
  await paintSplashArtwork(tester);
  await tester.pump(const Duration(seconds: 3));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {

  for (final scenario in [
    (const Size(360, 800), 1.0),
    (const Size(411, 914), 1.3),
  ]) {
    testWidgets(
      'published copy/order renders at ${scenario.$1.width} scale ${scenario.$2}',
      (tester) async {
        _size(tester, scenario.$1, scenario.$2);
        await _boot(
          tester,
          store: PreviewStoreRepository(),
          experience: _experience((_) async => _ok(_publication())),
        );
        expect(find.text('Published first section'), findsOneWidget);
        expect(find.text('Published second section'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Published first section')).dy,
          lessThan(tester.getTopLeft(find.text('Published second section')).dy),
        );
        expect(find.text('Best Sellers'), findsNothing);
        expect(tester.takeException(), isNull);
        await _dispose(tester);
      },
    );
  }

  testWidgets(
    'one scheduled refresh applies new copy and kill switch restores Home',
    (tester) async {
      _size(tester, const Size(360, 800), 1);
      var response = _publication();
      var requests = 0;
      final cache = _MemoryCache();
      await _boot(
        tester,
        store: PreviewStoreRepository(),
        experience: _experience((_) async {
          requests++;
          return _ok(response);
        }, cache: cache),
      );
      expect(find.text('Published first section'), findsOneWidget);
      response = _publication(
        number: 11,
        first: 'New published order',
        second: 'Updated care copy',
      );
      await tester.pump(const Duration(seconds: 61));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('New published order'), findsOneWidget);
      expect(find.text('Published first section'), findsNothing);
      response = _publication(enabled: false);
      await tester.pump(const Duration(seconds: 61));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Best Sellers'), findsOneWidget);
      expect(find.text('New published order'), findsNothing);
      expect(cache.values, isEmpty);
      expect(requests, 3);
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );

  testWidgets(
    'an offline cold app restores the last publication from durable storage',
    (tester) async {
      _size(tester, const Size(411, 914), 1.3);
      final cache = _MemoryCache();
      final warm = _experience((_) async => _ok(_publication()), cache: cache);
      await warm.fetch();
      warm.close();
      await _boot(
        tester,
        store: PreviewStoreRepository(),
        experience: _experience(
          (_) async => throw http.ClientException('offline'),
          cache: cache,
        ),
      );
      expect(find.text('Published first section'), findsOneWidget);
      expect(find.text('Published second section'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );

  testWidgets('first offline launch shows the hand-tuned Home', (tester) async {
    _size(tester, const Size(360, 800), 1);
    await _boot(
      tester,
      store: PreviewStoreRepository(),
      experience: _experience(
        (_) async => throw http.ClientException('offline'),
      ),
    );
    expect(find.text('Best Sellers'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets('offline production cold start draws cached real catalog and closes checkout', (tester) async {
    _size(tester, const Size(360, 800), 1.3);
    final publicCache = _PublicCache();
    final experienceCache = _MemoryCache();
    final warmExperience = _experience((_) async => _ok(_publication()), cache: experienceCache);
    await warmExperience.fetch();
    warmExperience.close();
    final warmCatalog = ApiStoreRepository(ApiClient(
      origin: Uri.parse('https://api.example.com'), httpClient: MockClient((_) async => _ok({
        'items': [{
          'id': 'cached-api-product', 'categoryId': 'polish',
          'name': 'Real cached product', 'subtitle': 'Public API snapshot',
          'variant': {'id': 'cached-api-variant', 'pricePaise': 29900,
            'comparePaise': 39900, 'available': true, 'availableQuantity': 3},
          'media': [{'assetPath': 'assets/runtime/products/twinkle_shine_polish_and_brown_shoe_v01.jpg'}],
        }], 'nextCursor': null,
      }))), publicCatalogCache: publicCache);
    await warmCatalog.fetchCatalog();
    final cold = ApiStoreRepository(ApiClient(
      origin: Uri.parse('https://api.example.com'), httpClient: MockClient(
        (_) async => throw http.ClientException('offline'))), publicCatalogCache: publicCache);
    await _boot(tester, store: cold, experience: _experience(
      (_) async => throw http.ClientException('offline'), cache: experienceCache));
    expect(find.text('Published first section'), findsOneWidget);
    expect(products.single.id, 'cached-api-product');
    expect(find.byType(StoreLoadErrorScreen), findsNothing);
    expect(StoreRuntime.maybeOf(tester.element(find.text('Published first section')))!
      .settings.value.canCheckout, isFalse);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets('force version policy blocks the storefront on a small phone', (
    tester,
  ) async {
    _size(tester, const Size(360, 800), 1.3);
    await _boot(
      tester,
      store: _PolicyRepository(
        check: const AppVersionCheck(
          status: AppUpdateStatus.forceUpdate,
          message: 'Update required for safe checkout.',
          storeUrl: 'https://example.com/app',
        ),
      ),
    );
    expect(find.byType(ForceUpdateScreen), findsOneWidget);
    expect(find.text('Update required for safe checkout.'), findsOneWidget);
    expect(find.text('Best Sellers'), findsNothing);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets('soft update banner can be dismissed without blocking browsing', (
    tester,
  ) async {
    _size(tester, const Size(360, 800), 1.3);
    await _boot(
      tester,
      store: _PolicyRepository(
        check: const AppVersionCheck(
          status: AppUpdateStatus.updateAvailable,
          message: 'A refined care experience is ready.',
          storeUrl: 'https://example.com/app',
        ),
      ),
    );
    expect(find.text('A refined care experience is ready.'), findsOneWidget);
    expect(find.text('Best Sellers'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('A refined care experience is ready.'), findsNothing);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets(
    'operator pause is visible and disables checkout in the native Cart',
    (tester) async {
      _size(tester, const Size(360, 800), 1.3);
      await _boot(
        tester,
        store: _PolicyRepository(paused: true, withCart: true),
      );
      expect(find.text('Care orders resume tomorrow.'), findsOneWidget);
      await tester.tap(find.text('Cart').last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Checkout unavailable'), findsOneWidget);
      final button = tester.widget<GoldButton>(
        find.widgetWithText(GoldButton, 'Checkout unavailable'),
      );
      expect(button.onTap, isNull);
      expect(find.byType(CheckoutScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );
}
