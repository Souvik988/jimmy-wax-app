import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/ui/premium_animated_add_button.dart';

void main() {
  Widget harness(
    ValueNotifier<int> quantity, {
    bool reducedMotion = false,
    double textScale = 2,
  }) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: reducedMotion,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: 140,
            child: ValueListenableBuilder<int>(
              valueListenable: quantity,
              builder: (context, value, _) => PremiumAnimatedAddButton(
                quantity: value,
                productName: 'Leather Polish',
                canAdd: value < 2,
                isAvailable: true,
                onAdd: () => quantity.value++,
                onRemove: () => quantity.value--,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('Add morphs to the shared quantity and respects stock', (
    tester,
  ) async {
    final quantity = ValueNotifier<int>(0);
    addTearDown(quantity.dispose);
    await tester.pumpWidget(harness(quantity, textScale: 1));
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(quantity.value, 1);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Add one Leather Polish'));
    await tester.pumpAndSettle();
    expect(quantity.value, 2);
    expect(find.byTooltip('Maximum available stock reached'), findsOneWidget);
    final plus = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconButton &&
            widget.tooltip == 'Maximum available stock reached',
      ),
    );
    expect(plus.onPressed, isNull);

    await tester.tap(find.byTooltip('Remove one Leather Polish'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove one Leather Polish'));
    await tester.pumpAndSettle();
    expect(quantity.value, 0);
    expect(find.text('Add to cart'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion removes both glint and morph duration', (
    tester,
  ) async {
    final quantity = ValueNotifier<int>(0);
    addTearDown(quantity.dispose);
    await tester.pumpWidget(harness(quantity, reducedMotion: true));
    await tester.pump(const Duration(seconds: 4));
    expect(tester.binding.transientCallbackCount, 0);
    expect(
      tester
          .widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher).first)
          .duration,
      Duration.zero,
    );
    await tester.tap(find.text('Add to cart'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('default Add has one cart affordance before the stepper', (
    tester,
  ) async {
    final quantity = ValueNotifier<int>(0);
    addTearDown(quantity.dispose);
    await tester.pumpWidget(harness(quantity, textScale: 1));

    expect(find.byIcon(Icons.shopping_cart_rounded), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(find.text('Add to cart'), findsOneWidget);
  });
}
