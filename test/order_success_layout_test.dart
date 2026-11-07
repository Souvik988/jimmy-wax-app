import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/auth/sign_in_success_screen.dart';
import 'package:jimmy_wax_app/features/orders/order_success_view.dart';

void main() {
  final order = PurchaseOrder(
    id: 'JW-20261010-VERY-LONG-RECEIPT-ID-00001',
    items: [sampleProducts[0], sampleProducts[0], sampleProducts[1]],
    payable: Money(109700),
    paymentMethod: 'Cash on Delivery',
    deliveryAddress: {'name': 'Customer'},
  );

  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(360, 800),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: screen,
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {});

  testWidgets(
    'cold artwork decoding cannot consume the celebration animation',
    (tester) async {
      final provider = _ControlledCelebrationImage();
      final frame = (await tester.runAsync(
        () => createTestImage(width: 8, height: 16, cache: false),
      ))!;
      addTearDown(frame.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OrderSuccessView(
            order: order,
            celebrationImage: provider,
            onTrackOrder: () {},
            onContinueShopping: () {},
          ),
        ),
      );
      double reveal() => tester
          .widget<FadeTransition>(
            find.byKey(const ValueKey('order-success-art-reveal')),
          )
          .opacity
          .value;
      await tester.pump(const Duration(seconds: 8));
      expect(reveal(), closeTo(.7, .001));
      // The receipt is already visible while the optional artwork is decoding.
      final titleFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('order-success-title')),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(titleFade.opacity.value, 1);
      provider.complete(frame.clone());
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(reveal(), closeTo(.7, .001));
      await tester.pump(const Duration(milliseconds: 450));
      expect(reveal(), greaterThan(.7));
      await tester.pump(const Duration(seconds: 2));
      expect(reveal(), 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await provider.evict();
    },
  );

  testWidgets(
    'success separates native copy from artwork and groups quantities',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var tracked = false;
      var continued = false;
      await show(
        tester,
        OrderSuccessView(
          order: order,
          deliveryEstimate: '3–5 business days',
          onTrackOrder: () => tracked = true,
          onContinueShopping: () => continued = true,
        ),
      );
      final hero = tester.getRect(
        find.byKey(const ValueKey('order-success-hero')),
      );
      final title = tester.getRect(
        find.byKey(const ValueKey('order-success-title')),
      );
      expect(title.top, greaterThanOrEqualTo(hero.bottom));
      expect(hero.height, closeTo(hero.width * 1.18, .01));
      final surface = tester.getRect(
        find.byKey(const ValueKey('order-success-curved-surface')),
      );
      expect(surface.top, closeTo(hero.bottom - 28, .01));
      expect(find.text(order.id), findsOneWidget);
      expect(find.text('₹1,097'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('order-success-scroll')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(find.text(sampleProducts.first.name), findsOneWidget);
      expect(find.text('2 × ₹299'), findsOneWidget);
      expect(find.text('3 items in your order'), findsOneWidget);
      await tester.tap(find.text('Track Order  →'));
      await tester.tap(find.text('Continue Shopping'));
      expect(tracked, isTrue);
      expect(continued, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('celebration light pass completes without a persistent ticker', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OrderSuccessView(
          order: order,
          onTrackOrder: () {},
          onContinueShopping: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.hasRunningAnimations, isTrue);
    // Buttons intentionally shine. Isolate their tickers from the one-shot
    // celebration by disabling motion, then check all controllers settle.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: OrderSuccessView(
          order: order,
          onTrackOrder: () {},
          onContinueShopping: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'success and welcome reflow at 200 percent text in both orientations',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final size in [const Size(360, 800), const Size(800, 360)]) {
        for (final screen in [
          OrderSuccessView(
            order: order,
            onTrackOrder: () {},
            onContinueShopping: () {},
          ),
          SignInSuccessScreen(openTab: (_) {}),
        ]) {
          await show(tester, screen, size: size, textScale: 2);
          expect(tester.takeException(), isNull, reason: '$screen at $size');
          expect(tester.hasRunningAnimations, isFalse);
          final scrollables = find.byType(Scrollable);
          for (final element in scrollables.evaluate().toList()) {
            final state = (element as StatefulElement).state as ScrollableState;
            if (state.position.hasContentDimensions) {
              state.position.jumpTo(state.position.maxScrollExtent);
            }
          }
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$screen bottom at $size',
          );
          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
    },
  );
}

class _ControlledCelebrationImage
    extends ImageProvider<_ControlledCelebrationImage> {
  final _frame = Completer<ImageInfo>();
  void complete(ui.Image image) => _frame.complete(ImageInfo(image: image));
  @override
  Future<_ControlledCelebrationImage> obtainKey(
    ImageConfiguration configuration,
  ) => SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(
    _ControlledCelebrationImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_frame.future);
}
