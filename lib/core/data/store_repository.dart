import '../money/money.dart';
import 'catalog.dart';
import 'reviews.dart';

class StoreSnapshot {
  const StoreSnapshot({
    this.cart = const [],
    this.favoriteIds = const {},
    this.addresses = const [],
    this.latestOrder,
    this.reviews = const [],
    this.notificationSettings = const {
      'Order status updates': true,
      'Offers and care tips': false,
    },
    this.paymentMethod = 'Cash on Delivery',
    this.email,
  });

  final List<Product> cart;
  final Set<String> favoriteIds;
  final List<Map<String, String>> addresses;
  final PurchaseOrder? latestOrder;
  final List<(String, ProductReview)> reviews;
  final Map<String, bool> notificationSettings;
  final String paymentMethod;
  final String? email;
}

/// Payment method label for paying through the store's payment provider.
const String kPayOnline = 'Pay online';

/// Online payment through the provider's hosted page. Success is only ever read from the server.
abstract interface class OnlinePayments {
  /// Short-lived signed link that opens the provider's hosted checkout for [orderId] (the API order id).
  Future<Uri> createPaymentLink(String orderId);

  /// The server-confirmed outcome for [orderId].
  Future<OnlinePaymentStatus> paymentStatus(String orderId);
}

enum OnlinePaymentStatus { paid, pending, failed, closed }

class StoreSettings {
  const StoreSettings({
    required this.shippingFeePaise,
    required this.freeShippingThresholdPaise,
    required this.codEnabled,
    required this.codMaxOrderPaise,
    required this.checkoutEnabled,
    required this.checkoutPolicyConfirmed,
    required this.deliveryEstimate,
    this.codFeePaise = 0,
    this.gstRateBps = 0,
    this.taxInclusive = true,
    this.ordersPaused = false,
    this.pauseMessage = '',
    this.onlinePaymentsEnabled = false,
  });

  final int shippingFeePaise;
  final int? freeShippingThresholdPaise;
  final bool codEnabled;
  final int? codMaxOrderPaise;
  final bool checkoutEnabled;
  final bool checkoutPolicyConfirmed;
  final String deliveryEstimate;

  /// Handling fee added to every Cash on Delivery order (paise). 0 = none.
  final int codFeePaise;

  /// GST rate in basis points (1800 = 18%). Prices are GST-inclusive when [taxInclusive] — GST is never added again.
  final int gstRateBps;
  final bool taxInclusive;

  /// The operator paused new orders (browsing continues). [pauseMessage] is theirs to word.
  final bool ordersPaused;
  final String pauseMessage;

  /// Customers can pay online (UPI, cards, netbanking) through the store's payment provider.
  final bool onlinePaymentsEnabled;

  /// Fee for the chosen payment method (only Cash on Delivery carries one).
  Money codFeeFor(String paymentMethod) => paymentMethod == 'Cash on Delivery'
      ? Money(codFeePaise)
      : const Money.zero();

  Money shippingFor(Money subtotal) {
    final threshold = freeShippingThresholdPaise;
    return threshold != null && subtotal.minorUnits >= threshold
        ? const Money.zero()
        : Money(shippingFeePaise);
  }

  bool get canCheckout =>
      !ordersPaused &&
      checkoutEnabled &&
      checkoutPolicyConfirmed &&
      (codEnabled || onlinePaymentsEnabled);
}

/// Launch-time answer from the backend: carry on, nudge, or stop.
enum AppUpdateStatus { ok, updateAvailable, forceUpdate }

class AppVersionCheck {
  const AppVersionCheck({
    this.status = AppUpdateStatus.ok,
    this.message = '',
    this.storeUrl = '',
  });
  final AppUpdateStatus status;
  final String message;
  final String storeUrl;
}

/// A coupon attached to the cart. The discount here is a preview; the server prices the order.
class CouponApplication {
  const CouponApplication({
    required this.code,
    required this.description,
    required this.discount,
    required this.freeShipping,
  });
  final String code;
  final String description;
  final Money discount;
  final bool freeShipping;
}

/// The persistent boundary used by the Flutter UI. Production uses `ApiStoreRepository` (REST API);
/// tests and the preview build inject fakes.
abstract interface class StoreRepository {
  bool get isAuthenticated;
  String? get currentEmail;
  Stream<bool> get authChanges;

  Future<List<Product>> fetchCatalog();
  Future<StoreSettings> fetchSettings();
  Future<StoreSnapshot> loadUserData(List<Product> catalog);
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password, String fullName);

  /// Asks the backend to text a one-time code to [e164Phone] (e.g.
  /// `+919876543210`). Completes only after the server accepted the request;
  /// throws [OtpFailure] otherwise.
  Future<void> requestPhoneOtp(String e164Phone);

  /// Verifies the code and signs the customer in. Throws [OtpFailure].
  Future<void> verifyPhoneOtp(String e164Phone, String code);
  Future<void> signOut();

  /// Whether the store delivers to a PIN code: true/false, or null when the
  /// backend cannot say (endpoint missing, offline). Never throws.
  Future<bool?> checkServiceability(String pin);
  Future<void> replaceCart(List<Product> items);
  Future<void> replaceWishlist(Set<String> productIds);
  Future<Map<String, String>> saveAddress(Map<String, String> address);
  Future<void> deleteAddress(String id);
  Future<void> saveNotificationSettings(Map<String, bool> settings);
  Future<void> savePaymentMethod(String paymentMethod);
  Future<PurchaseOrder> placeOrder({
    required String addressId,
    required String paymentMethod,
    required List<Product> cart,
    required List<Product> catalog,
  });
  Future<ProductReview> submitReview(String productId, ProductReview review);

  /// Attaches a coupon to the signed-in customer's cart. Throws [ApiFailure] (COUPON_INVALID) with a customer-safe message.
  Future<CouponApplication> applyCoupon(String code, List<Product> cart);
  Future<void> removeCoupon();

  /// Never throws: any failure must read as [AppUpdateStatus.ok] so an outage cannot lock customers out.
  Future<AppVersionCheck> checkAppVersion({
    required String platform,
    required String version,
  });
}
