import 'dart:async';

import '../money/money.dart';
import 'catalog.dart';
import 'otp_failure.dart';
import 'reviews.dart';
import 'store_repository.dart';

/// A local, non-persistent catalog used only by builds compiled with
/// `--dart-define=ENABLE_PREVIEW_CATALOG=true`.
///
/// It mirrors the real backend's demo account: customers browse as guests and
/// sign in at checkout, and only the demo phone [demoPhone] with the demo code
/// [fixtureOtp] works (other numbers need an SMS provider, exactly like the
/// real API, so the app offers email instead).
class PreviewStoreRepository implements StoreRepository {
  PreviewStoreRepository({bool signedIn = false}) : _signedIn = signedIn;

  int _nextAddress = 1;
  int _nextOrder = 1;
  final _addresses = <String, Map<String, String>>{};
  PurchaseOrder? _latestOrder;
  bool _signedIn;
  final StreamController<bool> _authChanges =
      StreamController<bool>.broadcast();

  /// Demo phone number (national format) and one-time code.
  static const demoPhone = '9800000001';
  static const fixtureOtp = '123456';

  @override
  bool get isAuthenticated => _signedIn;

  @override
  String? get currentEmail => _signedIn ? '+91 ••••••0001' : null;

  @override
  Stream<bool> get authChanges => _authChanges.stream;

  @override
  Future<List<Product>> fetchCatalog() async => sampleProducts;

  static const _settings = StoreSettings(
    shippingFeePaise: 4000,
    freeShippingThresholdPaise: 200000,
    codEnabled: true,
    codMaxOrderPaise: 200000,
    checkoutEnabled: true,
    checkoutPolicyConfirmed: true,
    deliveryEstimate: '3–5 business days',
  );

  @override
  Future<StoreSettings> fetchSettings() async => _settings;

  @override
  Future<StoreSnapshot> loadUserData(List<Product> catalog) async =>
      StoreSnapshot(
        email: currentEmail,
        addresses: _signedIn ? List.unmodifiable(_addresses.values) : const [],
        latestOrder: _signedIn ? _latestOrder : null,
      );

  @override
  Future<void> signIn(String email, String password) async {
    _signedIn = true;
    _authChanges.add(true);
  }

  @override
  Future<void> signUp(String email, String password, String fullName) async {
    _signedIn = true;
    _authChanges.add(true);
  }

  bool _isDemo(String e164Phone) => e164Phone.endsWith(demoPhone);

  /// No SMS is ever sent by the preview build.
  @override
  Future<void> requestPhoneOtp(String e164Phone) async {
    if (!_isDemo(e164Phone)) {
      throw const OtpFailure(OtpFailureKind.unavailable);
    }
  }

  @override
  Future<void> verifyPhoneOtp(String e164Phone, String code) async {
    if (!_isDemo(e164Phone) || code != fixtureOtp) {
      throw const OtpFailure(OtpFailureKind.invalidCode);
    }
    _signedIn = true;
    _authChanges.add(true);
  }

  /// Fixture: every PIN is deliverable.
  @override
  Future<bool?> checkServiceability(String pin) async => true;

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _authChanges.add(false);
  }

  @override
  Future<void> replaceCart(List<Product> items) async {}

  @override
  Future<void> replaceWishlist(Set<String> productIds) async {}

  @override
  Future<Map<String, String>> saveAddress(Map<String, String> address) async {
    final existingId = address['id'];
    final id = existingId == null || existingId.isEmpty
        ? 'preview-address-${_nextAddress++}'
        : existingId;
    final saved = {...address, 'id': id};
    _addresses[id] = Map.unmodifiable(saved);
    return saved;
  }

  @override
  Future<void> deleteAddress(String id) async => _addresses.remove(id);

  @override
  Future<void> saveNotificationSettings(Map<String, bool> settings) async {}

  @override
  Future<void> savePaymentMethod(String paymentMethod) async {}

  @override
  Future<PurchaseOrder> placeOrder({
    required String addressId,
    required String paymentMethod,
    required List<Product> cart,
    required List<Product> catalog,
  }) async {
    final address = _addresses[addressId];
    if (address == null) {
      throw const FormatException('Choose a saved delivery address.');
    }
    final subtotal = Money.sum(cart.map((product) => product.price));
    // Use the same policy as the review screen. In particular, qualifying
    // carts retain their free shipping when they become an accepted order.
    final order = PurchaseOrder(
      id: 'JW-PREVIEW-${(_nextOrder++).toString().padLeft(4, '0')}',
      items: List.unmodifiable(cart),
      payable:
          subtotal +
          _settings.shippingFor(subtotal) +
          _settings.codFeeFor(paymentMethod),
      paymentMethod: paymentMethod,
      deliveryAddress: Map.unmodifiable(address),
    );
    _latestOrder = order;
    return order;
  }

  @override
  Future<CouponApplication> applyCoupon(
    String code,
    List<Product> cart,
  ) async =>
      throw const FormatException('Coupons are not available in the preview.');

  @override
  Future<void> removeCoupon() async {}

  @override
  Future<ProductReview> submitReview(
    String productId,
    ProductReview review,
  ) async => review;

  @override
  Future<AppVersionCheck> checkAppVersion({
    required String platform,
    required String version,
  }) async => const AppVersionCheck();
}
