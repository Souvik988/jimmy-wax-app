import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/orders/order_detail_view.dart';

PurchaseOrder _order({List<Product>? items}) => PurchaseOrder(
  id: 'JW-PREVIEW-0001',
  items: items ?? [sampleProducts[2], sampleProducts[2], sampleProducts[1]],
  payable: const Money(213700),
  paymentMethod: 'Cash on Delivery',
  deliveryAddress: const {
    'name': 'Jimmy Customer',
    'phone': '9800000001',
    'address': '12 Shoe Care Street',
    'landmark': 'Near the market',
    'city': 'Kolkata',
    'state': 'West Bengal',
    'pin': '700001',
  },
);

Widget _app(Widget child, {double scale = 1, bool reduceMotion = true}) =>
    MaterialApp(
      theme: AppTheme.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      home: Scaffold(body: SafeArea(child: child)),
    );

void main() {
  testWidgets('receipt groups repeated units and retains distinct variants', (
    tester,
  ) async {
    final variant = Product(
      id: sampleProducts[2].id,
      variantId: 'other-kit-variant',
      name: 'Complete Care Kit, Travel',
      subtitle: 'Travel variant',
      price: const Money(59900),
      mrp: const Money(69900),
      asset: sampleProducts[2].asset,
      category: 'Kits',
    );
    await tester.pumpWidget(
      _app(
        SingleChildScrollView(
          child: OrderItemsSection(
            items: [sampleProducts[2], sampleProducts[2], variant],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Complete Care Kit'), findsOneWidget);
    expect(find.text('Qty 2 · ₹799 each'), findsOneWidget);
    expect(find.text('₹1,598'), findsOneWidget);
    expect(find.text('Complete Care Kit, Travel'), findsOneWidget);
    expect(find.text('Your items (3)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('only actual current milestone receives the animated light', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: OrderJourneyTimeline(status: OrderJourneyStatus.shipped),
        ),
        reduceMotion: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('order-current-light')), findsOneWidget);
    final currentMarker = tester.element(
      find.byKey(const ValueKey('order-current-light')),
    );
    expect(
      currentMarker
          .findAncestorWidgetOfExactType<Semantics>()!
          .properties
          .label,
      'Shipped, current status',
    );
    expect(find.text('Awaiting delivery journey'), findsOneWidget);
    expect(find.text('Awaiting dispatch'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: OrderJourneyTimeline(status: OrderJourneyStatus.delivered),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('order-current-light')), findsNothing);
    expect(find.text('Awaiting delivery confirmation'), findsNothing);
  });

  testWidgets('default state does not invent fulfilment progress', (
    tester,
  ) async {
    await tester.pumpWidget(_app(OrderDetailView(order: _order())));
    await tester.pumpAndSettle();
    expect(
      find.text('Your order is confirmed. Awaiting processing.'),
      findsOneWidget,
    );
    expect(find.text('Awaiting preparation'), findsOneWidget);
    expect(
      find.text('Tracking updates will appear when available.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('order-current-light')), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('360px receipt scrolls without overlap at ${scale}x text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _app(OrderDetailView(order: _order()), scale: scale),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (var i = 0; i < 9; i++) {
        await tester.drag(
          find.byKey(const ValueKey('order-detail-scroll')),
          const Offset(0, -430),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Delivery & adjustments'), findsOneWidget);
      expect(
        find.text('Cash on Delivery · Pay when your parcel arrives'),
        findsOneWidget,
      );
      expect(find.text('Kolkata, West Bengal · 700001'), findsOneWidget);
    });
  }
}
