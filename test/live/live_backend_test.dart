// Runs the REAL ApiStoreRepository against a RUNNING backend. Skipped unless an origin is supplied:
//   ./tool/flutter.ps1 test --no-pub test/live --dart-define=LIVE_API_ORIGIN=http://127.0.0.1:8080
// The backend must have stock, checkout activated, and PIN 743287 serviceable (the local dev database does).
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/api_client.dart';
import 'package:jimmy_wax_app/core/data/api_store_repository.dart';
import 'package:jimmy_wax_app/core/data/otp_failure.dart';
import 'package:jimmy_wax_app/core/errors/api_failure.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

const _origin = String.fromEnvironment('LIVE_API_ORIGIN');

void main() {
  if (_origin.isEmpty) {
    test(
      'live backend (skipped: no LIVE_API_ORIGIN)',
      () {},
      skip: 'set LIVE_API_ORIGIN',
    );
    return;
  }

  test(
    'demo phone 9800000001 / 123456 → catalogue → cart → COD order (₹25 fee, GST included) → history',
    () async {
      final store = InMemoryTokenStore();
      final repo = ApiStoreRepository(
        ApiClient(origin: Uri.parse(_origin), store: store),
      );

      // public data works signed out
      final catalog = await repo.fetchCatalog();
      expect(
        catalog.map((p) => p.id),
        containsAll(['twinkle-shine-leather-polish', 'polish-cloth-kit']),
      );
      final settings = await repo.fetchSettings();
      expect(settings.codFeePaise, 2500);
      expect(settings.gstRateBps, 1800);
      expect(settings.canCheckout, isTrue);
      final polish = catalog.firstWhere(
        (p) => p.id == 'twinkle-shine-leather-polish',
      );
      expect(polish.price, const Money(29900));

      // wrong code is rejected with a readable kind; the demo code signs in
      await repo.requestPhoneOtp('+919800000001');
      try {
        await repo.verifyPhoneOtp('+919800000001', '000000');
        fail('wrong code accepted');
      } on OtpFailure catch (e) {
        expect(e.kind, OtpFailureKind.invalidCode);
      }
      await repo.verifyPhoneOtp('+919800000001', '123456');
      expect(repo.isAuthenticated, isTrue);
      expect(repo.currentEmail, '+91 ••••••0001');
      expect(await store.readRefreshToken(), isNotNull);

      // address in the first service area (PIN 743287) and one outside it
      final inArea = await repo.saveAddress({
        'name': 'Demo Customer',
        'phone': '9800000001',
        'address': '1 Demo Road',
        'landmark': '',
        'city': 'Barasat',
        'state': 'West Bengal',
        'pin': '743287',
      });
      final outside = await repo.saveAddress({
        'name': 'Demo Customer',
        'phone': '9800000001',
        'address': '2 Far Road',
        'landmark': '',
        'city': 'Kolkata',
        'state': 'West Bengal',
        'pin': '700001',
      });

      // server cart round-trip + wishlist + preferences
      await repo.replaceCart([polish, polish]);
      await repo.replaceWishlist({polish.id});
      await repo.saveNotificationSettings({
        'Order status updates': true,
        'Offers and care tips': true,
      });
      var snap = await repo.loadUserData(catalog);
      expect(snap.cart.length, 2);
      expect(snap.favoriteIds, {polish.id});
      expect(
        snap.addresses.map((a) => a['pin']),
        containsAll(['743287', '700001']),
      );
      expect(snap.notificationSettings['Offers and care tips'], isTrue);

      // not deliverable outside the service area
      try {
        await repo.placeOrder(
          addressId: outside['id']!,
          paymentMethod: 'Cash on Delivery',
          cart: [polish, polish],
          catalog: catalog,
        );
        fail('ordered to a non-serviceable PIN');
      } on ApiFailure catch (e) {
        expect(e.code, 'NOT_SERVICEABLE');
      }

      // the real order: 2 × ₹299 = ₹598 + ₹40 shipping + ₹25 COD fee = ₹663; GST is contained, never added
      final order = await repo.placeOrder(
        addressId: inArea['id']!,
        paymentMethod: 'Cash on Delivery',
        cart: [polish, polish],
        catalog: catalog,
      );
      expect(order.payable, const Money(66300));
      expect(order.items.length, 2);
      expect(order.deliveryAddress['pin'], '743287');
      expect(order.id, startsWith('JW-'));

      // history survives a fresh start from the stored refresh token (new client = app restart)
      final client2 = ApiClient(origin: Uri.parse(_origin), store: store);
      await client2.restore();
      final again = ApiStoreRepository(client2);
      expect(again.isAuthenticated, isTrue);
      snap = await again.loadUserData(catalog);
      expect(snap.latestOrder?.id, order.id);
      expect(snap.cart, isEmpty); // consumed by the order
      expect(snap.reviews, isNotNull);

      // sign-out revokes the session on the server too
      await again.signOut();
      expect(again.isAuthenticated, isFalse);
    },
  );
}
