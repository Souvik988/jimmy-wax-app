import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';
import 'package:jimmy_wax_app/main.dart';

import 'support/fake_store_repository.dart';

void main() {
  testWidgets(
    'checkout waits for address and order acceptance without duplicate taps or back',
    (tester) async {
      final repository = _ControlledOrderRepository(holdAddress: true);
      final checkout = await _openReview(tester, repository);
      final placeButton = _placeButton();
      // Two taps already queued before the disabled button is rebuilt must
      // still resolve to one request, independently of the visual barrier.
      final queuedTap = tester.widget<GoldButton>(placeButton).onTap!;
      queuedTap();
      queuedTap();
      await tester.pump();

      expect(repository.addressCalls, 1);
      expect(repository.orderRequests, isEmpty);
      expect(_pending(), findsOneWidget);
      expect(checkout.cart.value, checkout.items);

      await tester.tap(find.byType(BackButton), warnIfMissed: false);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(CheckoutReview), findsOneWidget);
      expect(find.byType(PaymentStage), findsNothing);
      expect(
        tester.widget<BackButton>(find.byType(BackButton)).onPressed,
        isNull,
      );

      repository.addressGate!.complete();
      await tester.pump();
      expect(repository.orderRequests, hasLength(1));
      expect(repository.submittedCarts.single, checkout.items);
      expect(checkout.addresses.value, hasLength(1));
      expect(_pending(), findsOneWidget);

      await tester.tap(find.text('Placing order…'), warnIfMissed: false);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 12));
      expect(repository.orderRequests, hasLength(1));
      expect(repository.addressCalls, 1);
      expect(find.byType(CheckoutReview), findsOneWidget);
      expect(_pending(), findsOneWidget);
      expect(checkout.cart.value, checkout.items);

      final accepted = checkout.acceptedOrder();
      repository.orderRequests.single.complete(accepted);
      await tester.pumpAndSettle();
      expect(checkout.order.value, same(accepted));
      expect(checkout.cart.value, isEmpty);
      expect(find.byType(OrderSuccessScreen), findsOneWidget);
      expect(find.byType(CheckoutScreen), findsNothing);
      expect(_pending(), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('checkout failure preserves the cart and permits a real retry', (
    tester,
  ) async {
    final repository = _ControlledOrderRepository();
    final checkout = await _openReview(tester, repository);
    await tester.tap(_placeButton());
    await tester.pump();
    expect(repository.orderRequests, hasLength(1));
    expect(_pending(), findsOneWidget);

    repository.orderRequests.first.completeError(
      StateError('The store could not accept the order.'),
    );
    await tester.pumpAndSettle();
    expect(_pending(), findsNothing);
    expect(find.byType(CheckoutReview), findsOneWidget);
    expect(find.byType(OrderSuccessScreen), findsNothing);
    expect(find.textContaining('Order could not be placed'), findsOneWidget);
    expect(checkout.cart.value, checkout.items);
    expect(checkout.order.value, isNull);
    expect(tester.widget<GoldButton>(_placeButton()).onTap, isNotNull);

    await tester.tap(_placeButton());
    await tester.pump();
    expect(repository.orderRequests, hasLength(2));
    expect(repository.submittedCarts.last, checkout.items);
    expect(_pending(), findsOneWidget);
    final accepted = checkout.acceptedOrder();
    repository.orderRequests.last.complete(accepted);
    await tester.pumpAndSettle();
    expect(find.byType(OrderSuccessScreen), findsOneWidget);
    expect(_pending(), findsNothing);
    expect(checkout.order.value, same(accepted));
    expect(checkout.cart.value, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

Finder _pending() => find.byKey(const ValueKey('order-submission-pending'));

Finder _placeButton() => find.byWidgetPredicate(
  (widget) => widget is GoldButton && widget.label.startsWith('Place order ·'),
);

Future<_CheckoutFixture> _openReview(
  WidgetTester tester,
  _ControlledOrderRepository repository,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final originalCatalog = products;
  products = sampleProducts;
  addTearDown(() => products = originalCatalog);
  final fixture = _CheckoutFixture();
  addTearDown(fixture.cart.dispose);
  addTearDown(fixture.order.dispose);
  addTearDown(fixture.payment.dispose);
  addTearDown(fixture.addresses.dispose);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      // These are request-lifecycle tests. Reduced motion avoids waiting for
      // the intentionally indefinite loading animation; motion has its own
      // component tests in order_submission_overlay_test.dart.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => CheckoutScreen(
                  cart: fixture.cart,
                  order: fixture.order,
                  paymentMethod: fixture.payment,
                  total: fixture.total,
                  repository: repository,
                  addresses: fixture.addresses,
                ),
              ),
            ),
            child: const Text('Open checkout'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open checkout'));
  await tester.pumpAndSettle();

  for (final entry in const {
    'name': 'Order Test Customer',
    'phone': '9800000001',
    'address': '12 Test Street',
    'city': 'Kolkata',
    'state': 'West Bengal',
    'pin': '700001',
  }.entries) {
    final field = find.byKey(ValueKey('address-${entry.key}'));
    if (field.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        field,
        150,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(field);
    await tester.enterText(field, entry.value);
  }
  await tester.tap(find.text('Continue to payment'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue to review'));
  await tester.pumpAndSettle();
  expect(find.byType(CheckoutReview), findsOneWidget);
  return fixture;
}

class _CheckoutFixture {
  final items = List<Product>.unmodifiable(sampleProducts.take(2));
  late final cart = ValueNotifier<List<Product>>(items);
  final order = ValueNotifier<PurchaseOrder?>(null);
  final payment = ValueNotifier('Cash on Delivery');
  final addresses = ValueNotifier<List<Map<String, String>>>([]);

  Money get total => Money.sum(items.map((product) => product.price));

  PurchaseOrder acceptedOrder() => PurchaseOrder(
    id: 'JW-PENDING-TEST-0001',
    items: items,
    payable: total,
    paymentMethod: payment.value,
    deliveryAddress: const {
      'name': 'Order Test Customer',
      'address': '12 Test Street',
      'city': 'Kolkata',
      'state': 'West Bengal',
      'pin': '700001',
    },
  );
}

class _ControlledOrderRepository extends FakeStoreRepository {
  _ControlledOrderRepository({bool holdAddress = false})
    : addressGate = holdAddress ? Completer<void>() : null;

  final Completer<void>? addressGate;
  int addressCalls = 0;
  final orderRequests = <Completer<PurchaseOrder>>[];
  final submittedCarts = <List<Product>>[];

  @override
  Future<Map<String, String>> saveAddress(Map<String, String> address) async {
    addressCalls++;
    final gate = addressGate;
    if (gate != null) await gate.future;
    return super.saveAddress(address);
  }

  @override
  Future<PurchaseOrder> placeOrder({
    required String addressId,
    required String paymentMethod,
    required List<Product> cart,
    required List<Product> catalog,
  }) {
    submittedCarts.add(List<Product>.unmodifiable(cart));
    final request = Completer<PurchaseOrder>();
    orderRequests.add(request);
    return request.future;
  }
}
