import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/reviews.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/app_motion.dart';
import 'package:jimmy_wax_app/features/catalog/category_experience.dart';
import 'package:jimmy_wax_app/features/home/care_ritual_section.dart';
import 'package:jimmy_wax_app/main.dart';
import 'support/fake_store_repository.dart';
import 'support/splash_readiness.dart';

void main() {
  testWidgets('care ritual switches steps and keeps both actions accessible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var guideOpened = 0;
    var shopOpened = 0;
    for (final width in [360.0, 800.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CareRitualSection(
                onOpenGuide: () => guideOpened++,
                onShopCare: () => shopOpened++,
              ),
            ),
          ),
        ),
      );
      for (final step in [1, 2, 0]) {
        await tester.tap(find.byKey(ValueKey('ritual-step-$step')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.ensureVisible(find.text('Follow the guide'));
      await tester.tap(find.text('Follow the guide'));
      await tester.tap(find.text('Shop care →'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
    }
    expect(guideOpened, 2);
    expect(shopOpened, 2);
  });

  testWidgets('all storefront tabs fit portrait and landscape viewports', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in [
      const Size(360, 800),
      const Size(430, 900),
      const Size(800, 360),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
      await paintSplashArtwork(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      for (final label in ['Categories', 'Cart', 'Orders', 'Profile', 'Home']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$label at $size');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('checkout back preserves the address draft', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cart = ValueNotifier<List<Product>>([sampleProducts.first]);
    final order = ValueNotifier<PurchaseOrder?>(null);
    final payment = ValueNotifier('Cash on Delivery');
    addTearDown(cart.dispose);
    addTearDown(order.dispose);
    addTearDown(payment.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: CheckoutScreen(
          cart: cart,
          order: order,
          paymentMethod: payment,
          total: sampleProducts.first.price,
          repository: FakeStoreRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final entry in {
      'name': 'Audit Customer',
      'phone': '9000000000',
      'address': '12 Preview Street',
      'city': 'Kolkata',
      'state': 'West Bengal',
      'pin': '700001',
    }.entries) {
      final field = find.byKey(ValueKey('address-${entry.key}'));
      if (field.evaluate().isEmpty) await tester.scrollUntilVisible(field, 150);
      await tester.ensureVisible(field);
      await tester.enterText(field, entry.value);
    }
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Payment method'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Audit Customer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('category filtering uses the business category, not kit names', () {
    const polish = CategoryDefinition(
      id: 'polish',
      label: 'Leather Polish',
      image: '',
      matchingTerms: ['polish'],
    );
    expect(sampleProducts.where(polish.matches).map((p) => p.id), [
      'twinkle-shine-leather-polish',
    ]);
  });

  testWidgets(
    'home handles empty and short catalogs at phone widths and large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final original = products;
      addTearDown(() => products = original);
      final cart = ValueNotifier<List<Product>>([]);
      final favorites = ValueNotifier<Set<String>>({});
      final order = ValueNotifier<PurchaseOrder?>(null);
      final payment = ValueNotifier('Cash on Delivery');
      addTearDown(cart.dispose);
      addTearDown(favorites.dispose);
      addTearDown(order.dispose);
      addTearDown(payment.dispose);
      for (final width in [360.0, 375.0, 390.0, 412.0, 430.0]) {
        for (final count in [0, 1, 2, 4]) {
          products = sampleProducts.take(count).toList();
          tester.view.physicalSize = Size(width, 800);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.4)),
                child: child!,
              ),
              home: Scaffold(
                body: HomeScreen(
                  cart: cart,
                  favorites: favorites,
                  reviews: ProductReviewStore(),
                  order: order,
                  paymentMethod: payment,
                  openTab: (_) {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'home width=$width count=$count',
          );
        }
      }
    },
  );

  testWidgets(
    'catalog search keeps controller and selection; sheets fit short landscape',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final cart = ValueNotifier<List<Product>>([]);
      final favorites = ValueNotifier<Set<String>>({});
      addTearDown(cart.dispose);
      addTearDown(favorites.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: CategoryExperienceScreen(
              products: sampleProducts,
              cart: cart,
              favorites: favorites,
              onProductSelected: (_, _) {},
              onAddToCart: (_, _) {},
              onToggleFavorite: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byType(TextField);
      final controller = tester.widget<TextField>(field).controller;
      await tester.enterText(field, 'polish');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller, same(controller));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'polish',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      expect(controller!.selection.baseOffset, 2);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.physicalSize = const Size(800, 360);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Filter'),
        180,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Filter products'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('press feedback respects reduced motion', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: PressFeedback(
              child: TextButton(
                onPressed: () {},
                child: const Text('Continue'),
              ),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Continue')),
    );
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesture.up();
    await tester.pumpAndSettle();
  });
}
