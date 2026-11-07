import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';
import 'package:jimmy_wax_app/main.dart';

void main() {
  for (final width in [360.0, 390.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('checkout receipt at $width and text $scale stays readable', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var editedAddress = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const CheckoutProgress(stage: 2),
                      const SizedBox(height: 12),
                      Expanded(
                        child: CheckoutReview(
                          total: const Money(159800),
                          shipping: const Money(4000),
                          address: const {
                            'name': 'Customer with a long name',
                            'phone': '9800000001',
                            'address': '12 Example Street',
                            'landmark': 'Near the railway station',
                            'city': 'Kolkata',
                            'state': 'West Bengal',
                            'pin': '700001',
                          },
                          payment: 'Cash on Delivery',
                          items: [sampleProducts[2], sampleProducts[2]],
                          onEditAddress: () => editedAddress = true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GoldButton(
                        expand: true,
                        shine: true,
                        label: 'Place order · ₹1,638',
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('Qty 2 · ₹799 each'),
          220,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Qty 2 · ₹799 each'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Total'),
          220,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('₹1,638'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delivery & payment'));
        await tester.pumpAndSettle();
        final edit = find.widgetWithText(TextButton, 'Edit');
        await Scrollable.ensureVisible(tester.element(edit), alignment: .4);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        expect(editedAddress, isTrue);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
