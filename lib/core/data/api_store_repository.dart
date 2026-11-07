import 'dart:async';
import 'dart:convert';

import '../errors/api_failure.dart';
import '../money/money.dart';
import 'api_client.dart';
import 'catalog.dart';
import 'otp_failure.dart';
import 'public_catalog_cache.dart';
import 'reviews.dart';
import 'store_repository.dart';
import 'customer_services.dart';

/// [StoreRepository] backed by the JIMMY WAX REST API (`contracts/api/openapi.yaml`).
/// Every business rule (prices, stock, GST, COD fee, totals, idempotency) lives on the server; this class only
/// translates between the API and the shapes the existing UI already uses.
class ApiStoreRepository
    implements StoreRepository, OnlinePayments, CustomerServices {
  ApiStoreRepository(this._api, {PublicCatalogCache? publicCatalogCache})
    : _publicCatalogCache =
          publicCatalogCache ?? SharedPreferencesPublicCatalogCache();

  final ApiClient _api;
  final PublicCatalogCache _publicCatalogCache;
  bool _catalogFromCache = false;

  /// The UI can keep checkout closed while browsing last-known public stock.
  bool get catalogFromCache => _catalogFromCache;
  String get catalogCacheKey =>
      'jw.public-catalog.v1.${base64Url.encode(utf8.encode(_origin.origin))}';
  final Map<String, String> _orderKeys = {};

  Uri get _origin => _api.origin;

  @override
  bool get isAuthenticated => _api.isAuthenticated;

  /// Email, or the masked phone number for customers who signed in with a mobile number.
  @override
  String? get currentEmail =>
      isAuthenticated ? (_api.accountLabel ?? 'JIMMY WAX customer') : null;

  @override
  Stream<bool> get authChanges => _api.authChanges.distinct();

  // ------------------------------------------------------------------ reads
  @override
  Future<List<Product>> fetchCatalog() async {
    try {
      final items = await _pages('/v1/products', auth: false);
      final catalog = items.map(_productFromJson).toList();
      _catalogFromCache = false;
      try {
        await _publicCatalogCache.write(
          catalogCacheKey,
          jsonEncode({'version': 1, 'origin': _origin.origin, 'items': items}),
        );
      } catch (_) {
        // A disk failure cannot make a reachable catalog unavailable.
      }
      return catalog;
    } catch (_) {
      final cached = await restoreCatalog();
      if (cached != null) return cached;
      rethrow;
    }
  }

  /// An offline cold launch can restore real catalog data before networking.
  /// It has no effect on checkout quotes, which are always server-authoritative.
  Future<List<Product>?> restoreCatalog() async {
    try {
      final raw = await _publicCatalogCache.read(catalogCacheKey);
      if (raw == null) return null;
      if (utf8.encode(raw).length > 5 * 1024 * 1024) {
        await _publicCatalogCache.remove(catalogCacheKey);
        return null;
      }
      final value = jsonDecode(raw);
      if (value is! Map ||
          value['version'] != 1 ||
          value['origin'] != _origin.origin ||
          value['items'] is! List) {
        await _publicCatalogCache.remove(catalogCacheKey);
        return null;
      }
      final catalog = (value['items'] as List)
          .map(
            (item) => _productFromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      _catalogFromCache = true;
      return catalog;
    } catch (_) {
      return null;
    }
  }

  /// Collection membership is computed by the public commerce API, never by
  /// interpreting a Studio slug as a local category or duplicating prices.
  Future<List<Product>> fetchCollection(String slug) async {
    if (slug.length < 2 ||
        slug.length > 100 ||
        !RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$').hasMatch(slug)) {
      throw const FormatException('Invalid collection slug.');
    }
    final items = await _pages('/v1/collections/$slug/products', auth: false);
    return items.map(_productFromJson).toList();
  }

  Product _productFromJson(Map<String, dynamic> p) {
    final v = (p['variant'] as Map).cast<String, dynamic>();
    final media = ((p['media'] as List?) ?? const [])
        .map((m) => (m as Map)['url'] as String? ?? m['assetPath'] as String)
        .map(
          (value) =>
              value.startsWith('/') ? _origin.resolve(value).toString() : value,
        )
        .toList();
    if (media.isEmpty) {
      throw const FormatException('Catalog product is missing an image.');
    }
    final price = v['pricePaise'] as int;
    final category = switch (p['categoryId'] as String) {
      'polish' => 'Polish',
      'kits' => 'Kits',
      'accessories' => 'Accessories',
      'gift-pack' => 'Gift Pack',
      final other => other,
    };
    return Product(
      id: p['id'] as String,
      variantId: v['id'] as String,
      stockQuantity: (v['available'] as bool? ?? false)
          ? (v['availableQuantity'] as int? ?? 0)
          : 0,
      name: p['name'] as String,
      subtitle: p['subtitle'] as String,
      listingTitle: p['listingTitle'] as String?,
      listingSubtitle: p['listingSubtitle'] as String?,
      listingPackLabel: v['packLabel'] as String? ?? p['packLabel'] as String?,
      listingRating: (p['rating'] as num?)?.toDouble(),
      listingReviewCount: p['reviewCount'] as int?,
      price: Money(price),
      mrp: Money((v['comparePaise'] as int?) ?? price),
      asset: media.first,
      gallery: media,
      description: p['description'] as String?,
      keyBenefits: List<String>.from((p['keyBenefits'] as List?) ?? const []),
      suitableSurfaces: p['suitableSurfaces'] as String?,
      boxContents: p['boxContents'] as String?,
      category: category,
      variants: ((p['variants'] as List?) ?? [v]).map((raw) {
        final option = (raw as Map).cast<String, dynamic>();
        return ProductVariant(
          id: option['id'] as String,
          title:
              option['title'] as String? ??
              p['subtitle'] as String? ??
              'Default',
          price: Money(option['pricePaise'] as int),
          mrp: Money(
            (option['comparePaise'] as int?) ?? option['pricePaise'] as int,
          ),
          availableQuantity: option['available'] == true
              ? (option['availableQuantity'] as int? ?? 0)
              : 0,
        );
      }).toList(),
    );
  }

  @override
  Future<StoreSettings> fetchSettings() async {
    final s = (await _api.send('GET', '/v1/store-settings', auth: false) as Map)
        .cast<String, dynamic>();
    final open = s['checkoutOpen'] as bool? ?? false;
    return StoreSettings(
      shippingFeePaise: s['shippingFeePaise'] as int,
      freeShippingThresholdPaise: s['freeShippingThresholdPaise'] as int?,
      codEnabled: s['codEnabled'] as bool,
      codMaxOrderPaise: s['codMaxOrderPaise'] as int?,
      checkoutEnabled: open,
      checkoutPolicyConfirmed: open,
      deliveryEstimate: s['deliveryEstimate'] as String,
      codFeePaise: s['codFeePaise'] as int? ?? 0,
      gstRateBps: s['gstRateBps'] as int? ?? 0,
      taxInclusive: s['taxInclusive'] as bool? ?? true,
      ordersPaused: s['ordersPaused'] as bool? ?? false,
      pauseMessage: s['pauseMessage'] as String? ?? '',
      onlinePaymentsEnabled: s['onlinePaymentsEnabled'] as bool? ?? false,
    );
  }

  @override
  Future<bool?> checkServiceability(String pin) async {
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin)) return null;
    try {
      final body = await _api.send(
        'GET',
        '/v1/serviceability/$pin',
        auth: false,
      );
      if (body is Map && body['serviceable'] is bool) {
        return body['serviceable'] as bool;
      }
    } catch (_) {
      // Unknown: the storefront then makes no delivery claim.
    }
    return null;
  }

  @override
  Future<StoreSnapshot> loadUserData(List<Product> catalog) async {
    if (!isAuthenticated) {
      return StoreSnapshot(
        reviews: await _loadReviews(catalog, signedIn: false),
      );
    }
    final byVariant = {
      for (final p in catalog) p.variantId: p,
      for (final p in catalog)
        for (final v in p.variants) v.id: p.selectVariant(v),
    };
    final results = await Future.wait<dynamic>([
      _api.send('GET', '/v1/cart'),
      _pages('/v1/wishlist'),
      _api.send('GET', '/v1/addresses'),
      _api.send('GET', '/v1/me'),
      _api.send('GET', '/v1/orders', query: {'limit': '1'}),
      _loadReviews(catalog, signedIn: true),
    ]);
    final cartJson = (results[0] as Map).cast<String, dynamic>();
    final cart = <Product>[];
    for (final raw in (cartJson['lines'] as List)) {
      final line = (raw as Map).cast<String, dynamic>();
      final product = byVariant[line['variantId']];
      if (product != null) {
        cart.addAll(List<Product>.filled(line['quantity'] as int, product));
      }
    }
    final favorites = (results[1] as List<Map<String, dynamic>>)
        .map((w) => w['productId'] as String)
        .toSet();
    final addresses = ((results[2] as Map)['items'] as List)
        .map((a) => _addressToMap((a as Map).cast<String, dynamic>()))
        .toList();
    final me = (results[3] as Map).cast<String, dynamic>();
    final prefs = (me['preferences'] as Map).cast<String, dynamic>();
    final email = me['email'] as String?;
    if (email != null && email.isNotEmpty) {
      _api.accountLabel = email;
    } else if (me['accountPhone'] != null) {
      _api.accountLabel = me['accountPhone'] as String;
    }
    PurchaseOrder? latest;
    final orderList = ((results[4] as Map)['items'] as List);
    if (orderList.isNotEmpty) {
      final id = (orderList.first as Map)['id'] as String;
      final full = (await _api.send('GET', '/v1/orders/$id') as Map)
          .cast<String, dynamic>();
      latest = _orderFromJson(full, catalog);
    }
    return StoreSnapshot(
      cart: cart,
      favoriteIds: favorites,
      addresses: addresses,
      latestOrder: latest,
      reviews: results[5] as List<(String, ProductReview)>,
      notificationSettings: {
        'Order status updates': prefs['orderUpdates'] as bool,
        'Offers and care tips': prefs['offersAndCareTips'] as bool,
      },
      paymentMethod: 'Cash on Delivery',
      email: currentEmail,
    );
  }

  Future<List<(String, ProductReview)>> _loadReviews(
    List<Product> catalog, {
    required bool signedIn,
  }) async {
    final out = <(String, ProductReview)>[];
    final ownIds = <String>{};
    List<Map<String, dynamic>> mine = const [];
    if (signedIn) {
      try {
        final r = (await _api.send('GET', '/v1/me/reviews') as Map)
            .cast<String, dynamic>();
        mine = (r['items'] as List)
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
      } on ApiFailure {
        mine = const [];
      }
    }
    final perProduct = await Future.wait(
      catalog.map((p) async {
        try {
          final items = await _pages(
            '/v1/products/${p.id}/reviews',
            auth: false,
            limit: 50,
          );
          return (p.id, items);
        } on ApiFailure {
          return (p.id, <Map<String, dynamic>>[]);
        }
      }),
    );
    for (final (productId, items) in perProduct) {
      for (final r in items) {
        final photos = (r['photos'] as List?) ?? const [];
        final url = photos.isEmpty
            ? null
            : _origin
                  .resolve((photos.first as Map)['url'] as String)
                  .toString();
        out.add((
          productId,
          ProductReview(
            rating: r['rating'] as int,
            title: r['title'] as String,
            body: r['body'] as String,
            author: 'JIMMY WAX customer',
            createdAt: DateTime.parse(r['createdAt'] as String).toLocal(),
            photoUrl: url,
          ),
        ));
        ownIds.add(r['id'] as String);
      }
    }
    for (final r in mine) {
      if (r['status'] != 'pending' || ownIds.contains(r['id'])) continue;
      out.add((
        r['productId'] as String,
        ProductReview(
          rating: r['rating'] as int,
          title: r['title'] as String,
          body: r['body'] as String,
          author: 'Awaiting moderation',
          createdAt: DateTime.parse(r['createdAt'] as String).toLocal(),
          pendingModeration: true,
        ),
      ));
    }
    return out;
  }

  /// Follows cursor pagination to the end (small collections: catalogue, wishlist, a product's reviews).
  Future<List<Map<String, dynamic>>> _pages(
    String path, {
    bool auth = true,
    int limit = 50,
  }) async {
    final all = <Map<String, dynamic>>[];
    String? cursor;
    final cursors = <String>{};
    for (var i = 0; i < 1000; i++) {
      final page =
          (await _api.send(
                    'GET',
                    path,
                    auth: auth,
                    query: {'limit': '$limit', 'cursor': ?cursor},
                  )
                  as Map)
              .cast<String, dynamic>();
      all.addAll(
        (page['items'] as List).map((e) => (e as Map).cast<String, dynamic>()),
      );
      cursor = page['nextCursor'] as String?;
      if (cursor == null) return all;
      if (!cursors.add(cursor)) {
        throw const FormatException('The server repeated a pagination cursor.');
      }
    }
    throw const FormatException(
      'The server exceeded the supported pagination depth.',
    );
  }

  Map<String, String> _addressToMap(Map<String, dynamic> a) => {
    'id': a['id'] as String,
    'name': a['recipientName'] as String,
    'phone': a['phone'] as String,
    'address': a['line1'] as String,
    'landmark': (a['landmark'] as String?) ?? '',
    'city': a['city'] as String,
    'state': a['state'] as String,
    'pin': a['postalCode'] as String,
  };

  PurchaseOrder _orderFromJson(Map<String, dynamic> o, List<Product> catalog) {
    final snapshots = <OrderLineSnapshot>[];
    for (final raw in (o['lines'] as List? ?? const [])) {
      final line = (raw as Map).cast<String, dynamic>();
      final productId = line['productId'] as String;
      final current = catalog.where((p) => p.id == productId).firstOrNull;
      final path = (line['assetPath'] as String?) ?? current?.asset ?? '';
      final unit = Money((line['unitPricePaise'] as num).toInt());
      final product = Product(
        id: productId,
        variantId: line['variantId'] as String,
        name: line['productName'] as String,
        subtitle: line['variantTitle'] as String,
        price: unit,
        mrp: unit,
        asset: path.startsWith('/') ? _origin.resolve(path).toString() : path,
        category: current?.category ?? '',
      );
      snapshots.add(
        OrderLineSnapshot(
          product: product,
          quantity: (line['quantity'] as num).toInt(),
          orderItemId: (line['orderItemId'] as num?)?.toInt(),
        ),
      );
    }
    return PurchaseOrder(
      id: o['orderNumber'] as String,
      items: List.unmodifiable(
        snapshots.expand(
          (line) => List<Product>.filled(line.quantity, line.product),
        ),
      ),
      lines: List.unmodifiable(snapshots),
      payable: Money((o['totalPaise'] as num).toInt()),
      paymentMethod: o['paymentMethod'] == 'online'
          ? kPayOnline
          : 'Cash on Delivery',
      deliveryAddress: ((o['address'] as Map?) ?? {}).map(
        (k, v) => MapEntry('$k', '$v'),
      ),
      serverId: o['id'] as String?,
      status: o['status'] as String? ?? 'placed',
      paymentStatus: o['paymentStatus'] as String? ?? 'unpaid',
      createdAt: DateTime.tryParse(o['createdAt'] as String? ?? ''),
      paymentPending:
          o['paymentMethod'] == 'online' && o['status'] == 'pending_payment',
    );
  }

  @override
  Future<CustomerOrderPage> orderHistory({String? cursor}) async {
    final page =
        (await _api.send(
                  'GET',
                  '/v1/orders',
                  query: {'limit': '25', 'cursor': ?cursor},
                )
                as Map)
            .cast<String, dynamic>();
    return CustomerOrderPage(
      (page['items'] as List).map((raw) {
        final row = (raw as Map).cast<String, dynamic>();
        return _orderFromJson({...row, 'lines': [], 'address': {}}, const []);
      }).toList(),
      page['nextCursor'] as String?,
    );
  }

  @override
  Future<PurchaseOrder> orderDetail(String id) async => _orderFromJson(
    (await _api.send('GET', '/v1/orders/$id') as Map).cast<String, dynamic>(),
    const [],
  );
  @override
  Future<List<Map<String, dynamic>>> orderShipments(String id) async =>
      ((await _api.send('GET', '/v1/orders/$id/shipments') as Map)['items']
              as List)
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
  @override
  Future<void> cancelCustomerOrder(String id, String reason) async {
    await _api.send(
      'POST',
      '/v1/orders/$id/cancel',
      body: {'reason': reason},
      isWrite: true,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> orderReturns(String id) async =>
      ((await _api.send('GET', '/v1/orders/$id/returns') as Map)['items']
              as List)
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
  @override
  Future<void> requestCustomerReturn(
    String id,
    String reason,
    List<Map<String, int>> items,
  ) async {
    await _api.send(
      'POST',
      '/v1/orders/$id/returns',
      body: {'reason': reason, 'items': items},
      isWrite: true,
    );
  }

  @override
  Future<String> invoiceDocument(String id) async =>
      await _api.send('GET', '/v1/orders/$id/invoice.html') as String;
  @override
  Future<Map<String, dynamic>> publishedContent(String name) async {
    final pages = await _pages('/v1/content', auth: false);
    final key = name.toLowerCase();
    final selected =
        pages.where((p) => p['slug'] == key).firstOrNull ??
        pages
            .where(
              (p) => ('${p['slug']} ${p['title']}').toLowerCase().contains(key),
            )
            .firstOrNull;
    final slug = selected?['slug'] as String? ?? key;
    return (await _api.send('GET', '/v1/content/$slug', auth: false) as Map)
        .cast<String, dynamic>();
  }

  @override
  Future<List<Map<String, dynamic>>> notifications({String? cursor}) =>
      _pages('/v1/notifications');
  @override
  Future<void> readNotification(String id) async {
    await _api.send('POST', '/v1/notifications/$id/read', isWrite: true);
  }

  @override
  Future<Map<String, dynamic>> accountProfile() async =>
      (await _api.send('GET', '/v1/me') as Map).cast<String, dynamic>();
  @override
  Future<void> updateAccountProfile(String name, String phone) async {
    await _api.send(
      'PATCH',
      '/v1/me',
      body: {'fullName': name, 'phone': phone.isEmpty ? null : phone},
      isWrite: true,
    );
  }

  @override
  Future<Map<String, dynamic>> exportAccount() async =>
      (await _api.send('GET', '/v1/auth/account/export') as Map)
          .cast<String, dynamic>();
  @override
  Future<void> deleteCustomerAccount({String? password, String? code}) async {
    await _api.send(
      'POST',
      '/v1/auth/account/delete',
      body: code != null ? {'code': code} : {'password': password ?? ''},
      isWrite: true,
    );
    await _api.clearSession();
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _api.send(
      'POST',
      '/v1/auth/password/forgot',
      body: {'email': email},
      auth: false,
      isWrite: true,
    );
  }

  @override
  Future<void> resetAccountPassword(String token, String password) async {
    await _api.send(
      'POST',
      '/v1/auth/password/reset',
      body: {'token': token, 'password': password},
      auth: false,
      isWrite: true,
    );
  }

  @override
  Future<void> verifyAccountEmail(String token) async {
    await _api.send(
      'POST',
      '/v1/auth/email/verify',
      body: {'token': token},
      auth: false,
      isWrite: true,
    );
  }

  // ---------------------------------------------------------- online payment
  @override
  Future<Uri> createPaymentLink(String orderId) async {
    final r =
        (await _api.send(
                  'POST',
                  '/v1/orders/$orderId/payment-link',
                  isWrite: true,
                  headers: {'Idempotency-Key': ApiClient.newIdempotencyKey()},
                  body: const <String, dynamic>{},
                )
                as Map)
            .cast<String, dynamic>();
    return Uri.parse(r['url'] as String);
  }

  @override
  Future<OnlinePaymentStatus> paymentStatus(String orderId) async {
    final r = (await _api.send('GET', '/v1/orders/$orderId/payment') as Map)
        .cast<String, dynamic>();
    if (r['paymentStatus'] == 'paid') return OnlinePaymentStatus.paid;
    final orderStatus = r['orderStatus'] as String? ?? '';
    if (orderStatus == 'cancelled' || orderStatus == 'expired') {
      return OnlinePaymentStatus.closed;
    }
    final attempts = (r['attempts'] as List? ?? const []);
    final latest = attempts.isEmpty ? null : (attempts.first as Map)['status'];
    return latest == 'failed'
        ? OnlinePaymentStatus.failed
        : OnlinePaymentStatus.pending;
  }

  // ------------------------------------------------------------------- auth
  @override
  Future<void> signIn(String email, String password) async {
    final r = await _api.send(
      'POST',
      '/v1/auth/login',
      auth: false,
      body: {'email': email.trim(), 'password': password},
    );
    await _api.adoptSession((r as Map).cast<String, dynamic>());
  }

  @override
  Future<void> signUp(String email, String password, String fullName) async {
    final r = await _api.send(
      'POST',
      '/v1/auth/register',
      auth: false,
      body: {
        'email': email.trim(),
        'password': password,
        'fullName': fullName.trim(),
      },
    );
    await _api.adoptSession((r as Map).cast<String, dynamic>());
  }

  @override
  Future<void> requestPhoneOtp(String e164Phone) async {
    try {
      await _api.send(
        'POST',
        '/v1/auth/otp/request',
        auth: false,
        body: {'phone': e164Phone},
      );
    } catch (e) {
      throw _otpFailure(e);
    }
  }

  @override
  Future<void> verifyPhoneOtp(String e164Phone, String code) async {
    try {
      final r = await _api.send(
        'POST',
        '/v1/auth/otp/verify',
        auth: false,
        body: {'phone': e164Phone, 'code': code},
      );
      await _api.adoptSession((r as Map).cast<String, dynamic>());
    } catch (e) {
      throw _otpFailure(e);
    }
  }

  OtpFailure _otpFailure(Object e) {
    if (e is OtpFailure) return e;
    if (e is ApiFailure) {
      return switch (e.code) {
        'OTP_INVALID' => const OtpFailure(OtpFailureKind.invalidCode),
        'OTP_EXPIRED' => const OtpFailure(OtpFailureKind.expired),
        'OTP_UNAVAILABLE' => const OtpFailure(OtpFailureKind.unavailable),
        'RATE_LIMITED' => const OtpFailure(OtpFailureKind.rateLimited),
        _ =>
          e.kind == ApiFailureKind.offline || e.kind == ApiFailureKind.uncertain
              ? const OtpFailure(OtpFailureKind.network)
              : e.kind == ApiFailureKind.rateLimited
              ? const OtpFailure(OtpFailureKind.rateLimited)
              : OtpFailure(
                  OtpFailureKind.unknown,
                  e.fieldErrors.isNotEmpty
                      ? 'Enter a valid 10-digit mobile number.'
                      : e.message,
                ),
      };
    }
    return const OtpFailure(OtpFailureKind.unknown);
  }

  @override
  Future<void> signOut() async {
    final label = _api.isAuthenticated;
    if (label) {
      // Best effort: the local session is cleared even if the server cannot be reached.
      try {
        await _api.signOutRemote();
      } catch (_) {}
    }
    await _api.clearSession();
  }

  // ------------------------------------------------------------ cart / lists
  @override
  Future<void> replaceCart(List<Product> items) async {
    if (!isAuthenticated) return;
    final want = <String, int>{};
    for (final p in items) {
      if (p.variantId.isEmpty) continue;
      want.update(p.variantId, (n) => (n + 1).clamp(1, 99), ifAbsent: () => 1);
    }
    final cur = (await _api.send('GET', '/v1/cart') as Map)
        .cast<String, dynamic>();
    final have = {
      for (final l in (cur['lines'] as List))
        ((l as Map)['variantId'] as String): l['quantity'] as int,
    };
    for (final v in {...want.keys, ...have.keys}) {
      final target = want[v] ?? 0;
      if ((have[v] ?? 0) == target) continue;
      await _api.send(
        'PUT',
        '/v1/cart/lines/$v',
        body: {'quantity': target},
        isWrite: true,
      );
    }
  }

  @override
  Future<void> replaceWishlist(Set<String> productIds) async {
    if (!isAuthenticated) return;
    final have = (await _pages(
      '/v1/wishlist',
    )).map((w) => w['productId'] as String).toSet();
    for (final id in productIds.difference(have)) {
      await _api.send('PUT', '/v1/wishlist/$id', isWrite: true);
    }
    for (final id in have.difference(productIds)) {
      await _api.send('DELETE', '/v1/wishlist/$id', isWrite: true);
    }
  }

  @override
  Future<Map<String, String>> saveAddress(Map<String, String> address) async {
    final body = {
      'recipientName': address['name']?.trim() ?? '',
      'phone': address['phone']?.trim() ?? '',
      'line1': address['address']?.trim() ?? '',
      'landmark': address['landmark']?.trim() ?? '',
      'city': address['city']?.trim() ?? '',
      'state': address['state']?.trim() ?? '',
      'postalCode': address['pin']?.trim() ?? '',
      'isDefault': false,
    };
    final id = address['id'];
    final r = (id != null && id.isNotEmpty)
        ? await _api.send('PUT', '/v1/addresses/$id', body: body, isWrite: true)
        : await _api.send('POST', '/v1/addresses', body: body, isWrite: true);
    return _addressToMap((r as Map).cast<String, dynamic>());
  }

  @override
  Future<void> deleteAddress(String id) async {
    await _api.send('DELETE', '/v1/addresses/$id', isWrite: true);
  }

  @override
  Future<void> saveNotificationSettings(Map<String, bool> settings) async {
    await _api.send(
      'PUT',
      '/v1/me/preferences',
      isWrite: true,
      body: {
        'orderUpdates': settings['Order status updates'] ?? true,
        'offersAndCareTips': settings['Offers and care tips'] ?? false,
      },
    );
  }

  @override
  Future<void> savePaymentMethod(String paymentMethod) async {
    if (paymentMethod != 'Cash on Delivery' && paymentMethod != kPayOnline) {
      throw const FormatException('Choose a supported payment method.');
    }
  }

  // ---------------------------------------------------------------- checkout
  @override
  Future<PurchaseOrder> placeOrder({
    required String addressId,
    required String paymentMethod,
    required List<Product> cart,
    required List<Product> catalog,
  }) async {
    if (paymentMethod != 'Cash on Delivery' && paymentMethod != kPayOnline) {
      throw const FormatException('Choose a supported payment method.');
    }
    await replaceCart(cart);
    final quote =
        (await _api.send(
                  'POST',
                  '/v1/checkout/quotes',
                  isWrite: true,
                  body: {
                    'addressId': addressId,
                    'paymentMethod': paymentMethod == kPayOnline
                        ? 'online'
                        : 'cod',
                  },
                )
                as Map)
            .cast<String, dynamic>();
    final quoteId = quote['id'] as String;
    // One idempotency key per quote: a retry after a lost response returns the ORIGINAL order, never a second one.
    final key = _orderKeys.putIfAbsent(quoteId, ApiClient.newIdempotencyKey);
    ApiFailure? last;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final order =
            (await _api.send(
                      'POST',
                      '/v1/orders',
                      isWrite: true,
                      headers: {'Idempotency-Key': key},
                      body: {'quoteId': quoteId},
                    )
                    as Map)
                .cast<String, dynamic>();
        _orderKeys.remove(quoteId);
        return _orderFromJson(order, catalog);
      } on ApiFailure catch (e) {
        last = e;
        if (!e.isUncertainOutcome) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      }
    }
    throw last!;
  }

  // ------------------------------------------------------------ app version
  @override
  Future<AppVersionCheck> checkAppVersion({
    required String platform,
    required String version,
  }) async {
    try {
      final r =
          (await _api.send(
                    'GET',
                    '/v1/app/version-check',
                    query: {'platform': platform, 'version': version},
                    auth: false,
                  )
                  as Map)
              .cast<String, dynamic>();
      return AppVersionCheck(
        status: switch (r['status']) {
          'force_update' => AppUpdateStatus.forceUpdate,
          'update_available' => AppUpdateStatus.updateAvailable,
          _ => AppUpdateStatus.ok,
        },
        message: r['message'] as String? ?? '',
        storeUrl: r['storeUrl'] as String? ?? '',
      );
    } catch (_) {
      return const AppVersionCheck();
    }
  }

  // ----------------------------------------------------------------- coupons
  @override
  Future<CouponApplication> applyCoupon(String code, List<Product> cart) async {
    await replaceCart(cart);
    final r =
        (await _api.send(
                  'POST',
                  '/v1/cart/coupon',
                  isWrite: true,
                  body: {'code': code.trim()},
                )
                as Map)
            .cast<String, dynamic>();
    return CouponApplication(
      code: r['couponCode'] as String,
      description: r['description'] as String? ?? '',
      discount: Money(r['discountPaise'] as int? ?? 0),
      freeShipping: r['freeShipping'] as bool? ?? false,
    );
  }

  @override
  Future<void> removeCoupon() async {
    await _api.send('DELETE', '/v1/cart/coupon', isWrite: true);
  }

  // ----------------------------------------------------------------- reviews
  @override
  Future<ProductReview> submitReview(
    String productId,
    ProductReview review,
  ) async {
    final created =
        (await _api.send(
                  'POST',
                  '/v1/products/$productId/reviews',
                  isWrite: true,
                  body: {
                    'rating': review.rating,
                    'title': review.title,
                    'body': review.body,
                  },
                )
                as Map)
            .cast<String, dynamic>();
    if (review.photoBytes != null) {
      try {
        await _api.sendBytes(
          '/v1/reviews/${created['id']}/photos',
          review.photoBytes!,
          contentType: 'image/jpeg',
        );
      } on ApiFailure {
        // The review itself is saved; the photo can be retried. Keep the customer's local preview.
      }
    }
    return review.copyWith(
      author: 'Awaiting moderation',
      pendingModeration: true,
    );
  }
}
