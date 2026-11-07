import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/checkout/order_submission_overlay.dart';

void main() {
  testWidgets(
    'pending order blocks checkout and clears without an extra delay',
    (tester) async {
      final pending = ValueNotifier(true);
      addTearDown(pending.dispose);
      final semantics = tester.ensureSemantics();
      var checkoutTaps = 0;

      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: ValueListenableBuilder<bool>(
              valueListenable: pending,
              builder: (context, submitting, _) => OrderSubmissionOverlay(
                submitting: submitting,
                child: Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => checkoutTaps++,
                      child: const Text('Checkout action'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const ValueKey('order-submission-pending')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('Placing your order. Please wait')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Checkout action'), findsNothing);
        await tester.tap(find.text('Checkout action'), warnIfMissed: false);
        expect(checkoutTaps, 0);
        await tester.pump(const Duration(milliseconds: 850));
        expect(tester.binding.transientCallbackCount, greaterThan(0));

        pending.value = false;
        await tester.pump();
        expect(
          find.byKey(const ValueKey('order-submission-pending')),
          findsNothing,
        );
        await tester.tap(find.text('Checkout action'));
        expect(checkoutTaps, 1);
        await tester.pumpAndSettle();
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'motion stops when reduced motion changes or the overlay disposes',
    (tester) async {
      final reducedMotion = ValueNotifier(false);
      addTearDown(reducedMotion.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: ValueListenableBuilder<bool>(
            valueListenable: reducedMotion,
            builder: (context, reduced, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: const OrderSubmissionOverlay(
                submitting: true,
                child: Scaffold(body: Text('Review')),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 650));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      reducedMotion.value = true;
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      expect(find.text('Placing your order'), findsOneWidget);

      reducedMotion.value = false;
      await tester.pump();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('hidden checkout does not keep an active loading ticker', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const TickerMode(
          enabled: false,
          child: OrderSubmissionOverlay(
            submitting: true,
            child: Scaffold(body: Text('Review')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending panel reflows at 200 percent text and small heights', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [
      const Size(320, 700),
      const Size(360, 800),
      const Size(390, 844),
      const Size(430, 932),
      const Size(800, 360),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const OrderSubmissionOverlay(
            submitting: true,
            child: Scaffold(body: Text('Review')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Placing your order'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'viewport $size');
      final panel = tester.getRect(
        find.byKey(const ValueKey('order-submission-pending')),
      );
      expect(panel.left, greaterThanOrEqualTo(0));
      expect(panel.right, lessThanOrEqualTo(size.width));
    }
  });
}
