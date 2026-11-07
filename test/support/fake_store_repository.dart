import 'dart:async';

import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/otp_failure.dart';
import 'package:jimmy_wax_app/core/data/reviews.dart';
import 'package:jimmy_wax_app/core/data/store_repository.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

class FakeStoreRepository implements StoreRepository {
  FakeStoreRepository({bool signedIn = true}) : _signedIn = signedIn;

  int _nextAddress = 1;
  bool _signedIn;

  /// Phone sign-in test controls.
  final List<String> requestedPhones = [];
  final List<String> verifiedCodes = [];
  OtpFailure? requestFailure;
  OtpFailure? verifyFailure;
  Completer<void>? requestGate;
  static const validOtp = '123456';
  final StreamController<bool> _authChanges =
      StreamController<bool>.broadcast();

  @override
  bool get isAuthenticated => _signedIn;

  @override
  String? get currentEmail => _signedIn ? 'test@example.com' : null;

  @override
  Stream<bool> get authChanges => _authChanges.stream;

  @override
  Future<List<Product>> fetchCatalog() async => sampleProducts;

  @override
  Future<StoreSettings> fetchSettings() async => const StoreSettings(
    shippingFeePaise: 4000,
    freeShippingThresholdPaise: 200000,
    codEnabled: true,
    codMaxOrderPaise: 200000,
    checkoutEnabled: true,
    checkoutPolicyConfirmed: true,
    deliveryEstimate: '3–5 business days',
  );

  @override
  Future<StoreSnapshot> loadUserData(List<Product> catalog) async =>
      StoreSnapshot(email: currentEmail);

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

  @override
  Future<void> requestPhoneOtp(String e164Phone) async {
    requestedPhones.add(e164Phone);
    final gate = requestGate;
    if (gate != null) await gate.future;
    final failure = requestFailure;
    if (failure != null) throw failure;
  }

  @override
  Future<void> verifyPhoneOtp(String e164Phone, String code) async {
    verifiedCodes.add(code);
    final failure = verifyFailure;
    if (failure != null) throw failure;
    if (code != validOtp) throw const OtpFailure(OtpFailureKind.invalidCode);
    _signedIn = true;
    _authChanges.add(true);
  }

  /// PIN → answer for [checkServiceability]; unknown PINs return null.
  final Map<String, bool> serviceablePins = {};

  @override
  Future<bool?> checkServiceability(String pin) async => serviceablePins[pin];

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
  Future<Map<String, String>> saveAddress(Map<String, String> address) async =>
      {...address, 'id': address['id'] ?? 'test-address-${_nextAddress++}'};

  @override
  Future<void> deleteAddress(String id) async {}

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
  }) async => PurchaseOrder(
    id: 'JW-TEST-0001',
    items: List.unmodifiable(cart),
    payable:
        Money.sum(cart.map((product) => product.price)) + const Money(4000),
    paymentMethod: 'Cash on Delivery',
    deliveryAddress: const {
      'name': 'Guest Customer',
      'address': '12 Test Street',
      'city': 'Kolkata',
      'state': 'West Bengal',
      'pin': '700001',
    },
  );

  @override
  Future<ProductReview> submitReview(
    String productId,
    ProductReview review,
  ) async => review;

  @override
  Future<CouponApplication> applyCoupon(String code, List<Product> cart) async =>
      throw const FormatException('Coupons are not available in tests.');

  @override
  Future<void> removeCoupon() async {}

  @override
  Future<AppVersionCheck> checkAppVersion({
    required String platform,
    required String version,
  }) async => const AppVersionCheck();
}
