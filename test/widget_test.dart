import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/reviews.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/catalog/category_experience.dart';
import 'package:jimmy_wax_app/features/product_details/product_detail_sections.dart';
import 'package:jimmy_wax_app/main.dart';
import 'support/fake_store_repository.dart';
import 'support/splash_readiness.dart';

void main() {
  testWidgets('category experience opens with every product under All', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
            onAddToCart: (_, product) => cart.value = [...cart.value, product],
            onToggleFavorite: (_, product) =>
                favorites.value = {...favorites.value, product.name},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All products'), findsOneWidget);
    expect(find.text('4 products'), findsOneWidget);
    expect(
      find.byKey(ValueKey('product-tile-${sampleProducts.first.id}')),
      findsOneWidget,
    );
    expect(find.byType(CategoryExperienceScreen), findsOneWidget);
  });

  testWidgets('portrait splash fills the phone and retains native branding', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const SplashScreen()),
    );
    await paintSplashArtwork(tester);
    await tester.pumpAndSettle();

    final splashPhoto = find.byKey(const ValueKey('portrait-splash-art'));
    final splashImage = tester.widget<Image>(splashPhoto);
    expect(
      ((splashImage.image as ResizeImage).imageProvider as AssetImage)
          .assetName,
      SplashScreen.artwork,
    );
    expect(splashImage.fit, BoxFit.cover);
    final photoBounds = tester.getRect(splashPhoto);
    expect(photoBounds.width, lessThanOrEqualTo(360));
    expect(photoBounds.height, 800);
    expect(find.text('JIMMY WAX'), findsOneWidget);
    expect(find.text('TWINKLE SHINE'), findsOneWidget);
    expect(find.text('Give your shoes a new life'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product gallery selects, zooms and returns from full screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: ProductDetailScreen(
          product: sampleProducts.first,
          cart: ValueNotifier<List<Product>>([]),
          order: ValueNotifier<PurchaseOrder?>(null),
          paymentMethod: ValueNotifier<String>('UPI'),
          reviews: ProductReviewStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('product-gallery-image-0')),
      findsOneWidget,
    );
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('product-gallery-thumbnail-1')));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('open-product-gallery')));
    await tester.pumpAndSettle();
    expect(find.byType(FullScreenProductGallery), findsOneWidget);
    final fullScreenPageCount = find.descendant(
      of: find.byKey(const ValueKey('fullscreen-gallery-page-count')),
      matching: find.text('2 / 3'),
    );
    expect(fullScreenPageCount, findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('fullscreen-product-gallery-pages')),
      const Offset(-260, 0),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('fullscreen-gallery-page-count')),
        matching: find.text('3 / 3'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('close-product-gallery')));
    await tester.pumpAndSettle();
    expect(find.byType(FullScreenProductGallery), findsNothing);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product details buy, favorite and review flows are native', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cart = ValueNotifier<List<Product>>([]);
    final favorites = ValueNotifier<Set<String>>({});
    final order = ValueNotifier<PurchaseOrder?>(null);
    final paymentMethod = ValueNotifier<String>('UPI');
    final reviews = ProductReviewStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: ProductDetailScreen(
          product: sampleProducts.first,
          cart: cart,
          favorites: favorites,
          order: order,
          paymentMethod: paymentMethod,
          reviews: reviews,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product description'), findsOneWidget);
    expect(find.text('Key benefits'), findsOneWidget);
    expect(find.text('Suitable surfaces'), findsOneWidget);
    expect(find.text("What's in the box"), findsOneWidget);
    expect(find.text('Product information'), findsOneWidget);
    expect(find.text('Delivery estimate'), findsOneWidget);
    expect(find.text('Frequently bought together'), findsOneWidget);
    expect(find.text('No reviews yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Save Twinkle Shine Leather Polish'));
    await tester.pumpAndSettle();
    expect(favorites.value, contains('Twinkle Shine Leather Polish'));

    await tester.ensureVisible(find.byKey(const ValueKey('product-buy-now')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('product-buy-now')));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(cart.value, isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('product-review-summary')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('product-review-summary')));
    await tester.pumpAndSettle();
    expect(find.byType(ProductReviewsScreen), findsOneWidget);
    expect(find.text('No reviews yet'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('write-product-review')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-star-5')));
    await tester.enterText(
      find.byKey(const ValueKey('review-title')),
      'A lovely finish',
    );
    await tester.enterText(
      find.byKey(const ValueKey('review-description')),
      'The polish was easy to apply and buff to a clean finish.',
    );
    await tester.tap(find.byKey(const ValueKey('review-submit')));
    await tester.pumpAndSettle();
    expect(find.text('A lovely finish'), findsOneWidget);
    expect(find.textContaining('5.0'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('1 review'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog filters and sorts products with native controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
    await paintSplashArtwork(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();
    expect(find.text('All products'), findsOneWidget);
    expect(find.text('4 products'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'not-a-product');
    await tester.pumpAndSettle();
    expect(find.text('0 products'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No Results Found'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No Results Found'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('All products'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown routes show the branded error fallback', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
    await paintSplashArtwork(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final homeContext = tester.element(
      find.byKey(const ValueKey('home-hero-page-1')),
    );
    Navigator.of(homeContext).pushNamed<void>('/unknown-test-route');
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.byKey(const ValueKey('generic-error-art')), findsOneWidget);

    await tester.tap(find.text('Return to Home'));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsNothing);
    expect(find.text('Best Sellers'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home guide opens the four-step native care ritual', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
    await paintSplashArtwork(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final homeList = find.byType(Scrollable).first;
    final guideTeaser = find.text('Follow the guide');
    await tester.scrollUntilVisible(guideTeaser, 280, scrollable: homeList);
    await tester.tap(guideTeaser);
    await tester.pumpAndSettle();

    final guideList = find.byType(Scrollable).first;
    const guideSteps = <(int, String)>[
      (1, 'Clean the surface'),
      (2, 'Apply a small amount'),
      (3, 'Spread evenly'),
      (4, 'Buff for shine'),
    ];
    for (final (number, title) in guideSteps) {
      await tester.scrollUntilVisible(
        find.text(title),
        240,
        scrollable: guideList,
      );
      expect(find.byKey(ValueKey('care-guide-image-$number')), findsOneWidget);
    }

    await tester.tap(find.text('Shop Twinkle Shine Polish'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Share'), findsOneWidget);
    expect(find.text('Twinkle Shine Leather Polish'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders the JIMMY WAX launch and home experience', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
    await paintSplashArtwork(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Shine That Lasts. Premium care for every step'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('home-hero-page-1')));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Complete Leather Care. Everything your shoes need',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your Cart is Empty'), findsOneWidget);
    expect(find.byKey(const ValueKey('empty-cart-art')), findsOneWidget);
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('No Orders Yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('empty-orders-art')), findsOneWidget);
    await tester.tap(find.text('Browse care'));
    await tester.pumpAndSettle();
    expect(find.text('All products'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'not-a-product');
    await tester.pumpAndSettle();
    expect(find.text('0 products'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No Results Found'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No Results Found'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('All products'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Wishlist')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wishlist'));
    await tester.pumpAndSettle();
    expect(find.text('Your wishlist is empty'), findsOneWidget);
    expect(find.byKey(const ValueKey('empty-wishlist-art')), findsOneWidget);
    await tester.tap(find.text('Explore care'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('completes an address, payment, order and tracking journey', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
    await paintSplashArtwork(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leather Polish'));
    await tester.pumpAndSettle();
    final productName = find.byKey(
      ValueKey('product-tile-${sampleProducts.first.id}'),
    );
    await tester.scrollUntilVisible(
      productName,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(productName.first);
    await tester.pumpAndSettle();
    await tester.tap(productName.first);
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Add to Cart'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsNothing);
    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('My Cart (1)'), findsOneWidget);
    await tester.tap(find.textContaining('Proceed to Checkout'));
    await tester.pumpAndSettle();

    final addressFields = <(String, String)>[
      ('name', 'Guest Customer'),
      ('phone', '9999999999'),
      ('address', '12 Test Street'),
      ('landmark', ''),
      ('city', 'Kolkata'),
      ('state', 'West Bengal'),
      ('pin', '700001'),
    ];
    final addressList = find.byType(Scrollable).last;
    for (final (fieldName, value) in addressFields) {
      final field = find.byKey(ValueKey('address-$fieldName'));
      if (field.evaluate().isEmpty) {
        await tester.scrollUntilVisible(field, 250, scrollable: addressList);
      }
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Payment method'), findsOneWidget);
    await tester.tap(find.text('Cash on Delivery'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
          .groupValue,
      'Cash on Delivery',
    );

    await tester.tap(find.text('Continue to review'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckoutReview), findsOneWidget);
    await tester.drag(
      find.descendant(
        of: find.byType(CheckoutReview),
        matching: find.byType(ListView),
      ),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delivery & payment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Guest Customer'), findsOneWidget);

    await tester.tap(find.textContaining('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Order Placed\nSuccessfully!'), findsOneWidget);
    await tester.tap(find.textContaining('Track Order'));
    // The active milestone intentionally keeps a slow status reflection alive.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Order total'), findsOneWidget);
    expect(find.text('₹339'), findsWidgets);
    expect(find.text('Cash on Delivery'), findsOneWidget);
    final pendingTracking = find.text(
      'Tracking updates will appear when available.',
    );
    expect(find.byKey(const ValueKey('order-current-light')), findsOneWidget);
    final detailScroll = find
        .descendant(
          of: find.byKey(const ValueKey('order-detail-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      pendingTracking,
      150,
      scrollable: detailScroll,
    );
    expect(pendingTracking, findsOneWidget);
    final groupedLine = find.text('Qty 1 · ₹299 each');
    await tester.scrollUntilVisible(groupedLine, 150, scrollable: detailScroll);
    expect(groupedLine, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('profile manages addresses and checkout payment preference', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(JimmyWaxApp(repository: FakeStoreRepository()));
    await paintSplashArtwork(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Addresses'));
    await tester.pumpAndSettle();
    expect(find.text('No saved addresses'), findsOneWidget);

    await tester.tap(find.text('Add address'));
    await tester.pumpAndSettle();
    final addressFields = <(String, String)>[
      ('name', 'Guest Customer'),
      ('phone', '9999999999'),
      ('address', '12 Test Street'),
      ('city', 'Kolkata'),
      ('state', 'West Bengal'),
      ('pin', '700001'),
    ];
    for (final (fieldName, value) in addressFields) {
      final field = find.byKey(ValueKey('address-$fieldName'));
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(find.text('Guest Customer'), findsOneWidget);
    expect(find.textContaining('Kolkata'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit address'));
    await tester.pumpAndSettle();
    final cityField = find.byKey(const ValueKey('address-city'));
    await tester.ensureVisible(cityField);
    await tester.enterText(cityField, 'Howrah');
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Howrah'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Payment Methods')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Payment Methods'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash on Delivery').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
          .groupValue,
      'Cash on Delivery',
    );

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Notifications')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    final offersToggle = find.widgetWithText(
      SwitchListTile,
      'Offers and care tips',
    );
    expect(tester.widget<SwitchListTile>(offersToggle).value, isFalse);
    await tester.tap(offersToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(offersToggle).value, isTrue);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Help & Support'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help & Support'));
    await tester.pumpAndSettle();
    expect(find.text('Where can I follow an order?'), findsOneWidget);
    await tester.tap(find.text('Connection help'));
    await tester.pumpAndSettle();
    expect(find.text('Having trouble connecting?'), findsOneWidget);
    expect(find.byKey(const ValueKey('no-connection-art')), findsOneWidget);
    await tester.tap(find.text('Back to Help'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Open My Orders'), 150);
    await tester.tap(find.text('Open My Orders'));
    await tester.pumpAndSettle();
    expect(find.text('No Orders Yet'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final accountScroller = find.descendant(
      of: find.byType(AccountScreen),
      matching: find.byType(Scrollable),
    );
    expect(accountScroller, findsOneWidget);
    await tester.drag(accountScroller, const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About JIMMY WAX'));
    await tester.pumpAndSettle();
    expect(find.text('TWINKLE SHINE'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final terms = find.text('Terms');
    await tester.drag(accountScroller, const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(terms);
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'This policy has not been published or could not be loaded.',
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    final privacy = find.text('Privacy');
    await tester.drag(accountScroller, const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(privacy);
    await tester.pumpAndSettle();
    expect(find.textContaining('This policy has not been published or could not be loaded.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final signOut = find.text('Sign out');
    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
