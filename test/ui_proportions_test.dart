import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/data/reviews.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';
import 'package:jimmy_wax_app/features/auth/sign_in_success_screen.dart';
import 'package:jimmy_wax_app/features/catalog/category_experience.dart';
import 'package:jimmy_wax_app/main.dart';
import 'support/fake_store_repository.dart';

void main() {
  testWidgets('shopping and account screens reflow at 200 percent text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final cart = ValueNotifier<List<Product>>([sampleProducts.first]);
    final favorites = ValueNotifier<Set<String>>({sampleProducts.first.name});
    final payment = ValueNotifier('Cash on Delivery');
    final purchase = PurchaseOrder(
      id: 'JW-20261005-123456789',
      items: [sampleProducts.first],
      payable: sampleProducts.first.price,
      paymentMethod: payment.value,
      deliveryAddress: const {
        'name': 'Customer',
        'address': '12 Test Street',
        'city': 'Kolkata',
        'pin': '700001',
      },
    );
    final order = ValueNotifier<PurchaseOrder?>(purchase);
    final addresses = ValueNotifier<List<Map<String, String>>>([]);
    final settings = ValueNotifier<Map<String, bool>>({'Order updates': true});
    final email = ValueNotifier<String?>('customer@example.com');
    final reviews = ProductReviewStore();
    addTearDown(cart.dispose);
    addTearDown(favorites.dispose);
    addTearDown(payment.dispose);
    addTearDown(order.dispose);
    addTearDown(addresses.dispose);
    addTearDown(settings.dispose);
    addTearDown(email.dispose);
    final screens = <String, Widget>{
      'home': HomeScreen(
        cart: cart,
        favorites: favorites,
        reviews: reviews,
        order: order,
        paymentMethod: payment,
        openTab: (_) {},
      ),
      'categories': CategoryExperienceScreen(
        products: sampleProducts,
        cart: cart,
        favorites: favorites,
        onProductSelected: (_, _) {},
        onAddToCart: (_, _) {},
        onToggleFavorite: (_, _) {},
      ),
      'catalog list': CatalogScreen(
        cart: cart,
        favorites: favorites,
        reviews: reviews,
        order: order,
        paymentMethod: payment,
      ),
      'product': ProductDetailScreen(
        product: sampleProducts.first,
        cart: cart,
        favorites: favorites,
        reviews: reviews,
        order: order,
        paymentMethod: payment,
      ),
      'cart': CartScreen(
        cart: cart,
        order: order,
        paymentMethod: payment,
        onStartShopping: () {},
      ),
      'orders': OrdersScreen(order: order, openTab: (_) {}),
      'tracking': TrackingScreen(order: purchase),
      'account': AccountScreen(
        repository: FakeStoreRepository(),
        cart: cart,
        favorites: favorites,
        addresses: addresses,
        paymentMethod: payment,
        notificationSettings: settings,
        userEmail: email,
        openTab: (_) {},
      ),
      'checkout': CheckoutScreen(
        cart: cart,
        order: order,
        paymentMethod: payment,
        total: purchase.payable,
        repository: FakeStoreRepository(),
      ),
      'sign-in success': const SignInSuccessScreen(),
      'order success': OrderSuccessScreen(order: purchase),
      'care guide': CareGuideScreen(
        cart: cart,
        favorites: favorites,
        reviews: reviews,
        order: order,
        paymentMethod: payment,
      ),
      'payment preferences': PaymentPreferencesScreen(paymentMethod: payment),
      'notification preferences': NotificationPreferencesScreen(
        settings: settings,
      ),
      'addresses': SavedAddressesScreen(addresses: addresses),
      'address form': const AddAddressScreen(),
      'wishlist': WishlistScreen(
        cart: cart,
        favorites: favorites,
        openTab: (_) {},
      ),
      'search': SearchScreen(cart: cart, favorites: favorites),
    };
    final failures = <String>[];
    final originalErrorHandler = FlutterError.onError;
    String currentScreen = '';
    FlutterError.onError = (details) {
      failures.add('$currentScreen: ${details.exception}');
      debugPrint('$currentScreen: ${details.exception}\n${details.stack}');
    };
    addTearDown(() => FlutterError.onError = originalErrorHandler);
    for (final size in [const Size(360, 800), const Size(800, 360)]) {
      tester.view.physicalSize = size;
      for (final entry in screens.entries) {
        currentScreen = '${entry.key} at $size';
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
            home: Scaffold(body: entry.value),
          ),
        );
        await tester.pumpAndSettle();
        if (entry.key == 'home') {
          final labels = find.descendant(
            of: find.byType(CategoryShortcutStrip),
            matching: find.byType(Text),
          );
          for (final label in labels.evaluate()) {
            expect(
              (label.renderObject as RenderParagraph).didExceedMaxLines,
              isFalse,
              reason: 'Home shortcut names must remain complete at 200% text',
            );
          }
        }
        for (
          var exception = tester.takeException();
          exception != null;
          exception = tester.takeException()
        ) {
          failures.add('${entry.key} at $size: $exception');
        }
        final scrollables = find.byType(Scrollable);
        if (scrollables.evaluate().isNotEmpty) {
          // Inspect the bottom as well as the initial viewport.
          for (final element in scrollables.evaluate().toList()) {
            final state = (element as StatefulElement).state as ScrollableState;
            if (state.position.axis == Axis.vertical &&
                state.position.hasContentDimensions) {
              state.position.jumpTo(state.position.maxScrollExtent);
            }
          }
          await tester.pumpAndSettle();
          for (
            var exception = tester.takeException();
            exception != null;
            exception = tester.takeException()
          ) {
            failures.add('${entry.key} bottom at $size: $exception');
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
    FlutterError.onError = originalErrorHandler;
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  testWidgets('cart quantity icons retain 48 dp targets', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Center(
            child: CartQuantityStepper(
              product: sampleProducts.first,
              value: 2,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    for (final element in find.byType(IconButton).evaluate()) {
      final size = (element.renderObject as RenderBox).size;
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets(
    'primary actions grow for wrapping text and keep Android hit size',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  GoldButton(
                    label: 'Shop Twinkle Shine Polish',
                    onTap: () {},
                    expand: true,
                    pill: true,
                  ),
                  GoldButton(label: 'Add', onTap: () {}, compact: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(GoldButton).last).height,
        greaterThanOrEqualTo(48),
      );
      final labelRect = tester.getRect(find.text('Shop Twinkle Shine Polish'));
      final buttonRect = tester.getRect(find.byType(GoldButton).first);
      expect(buttonRect.contains(labelRect.topLeft), isTrue);
      expect(buttonRect.contains(labelRect.bottomRight), isTrue);
    },
  );
}
