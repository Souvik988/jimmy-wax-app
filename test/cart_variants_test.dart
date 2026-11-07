import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/main.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';

void main() {
  testWidgets(
    'same product in two sizes keeps separate cart quantities and removal',
    (tester) async {
      tester.view.physicalSize = const Size(411, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final base = sampleProducts.first;
      final large = base.selectVariant(
        const ProductVariant(
          id: 'large-pack',
          title: 'Large pack',
          price: Money(59900),
          mrp: Money(59900),
          availableQuantity: 10,
        ),
      );
      final cart = ValueNotifier<List<Product>>([base, base, large]);
      final order = ValueNotifier<PurchaseOrder?>(null);
      final payment = ValueNotifier<String>('Cash on Delivery');
      addTearDown(cart.dispose);
      addTearDown(order.dispose);
      addTearDown(payment.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: CartScreen(
              cart: cart,
              order: order,
              paymentMethod: payment,
              onStartShopping: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CartItem), findsNWidgets(2));
      expect(tester.widget<CartItem>(find.byType(CartItem).first).quantity, 2);
      expect(tester.widget<CartItem>(find.byType(CartItem).last).quantity, 1);
      await tester.tap(find.byTooltip('Remove ${base.name}').first);
      await tester.pumpAndSettle();
      expect(cart.value.single.variantId, 'large-pack');
      expect(find.text('Large pack'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
