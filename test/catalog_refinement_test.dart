import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/money/money.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/product_tile.dart';
import 'package:jimmy_wax_app/core/ui/shopping_feedback.dart';
import 'package:jimmy_wax_app/features/catalog/category_experience.dart';

void main() {
  testWidgets('discovery selection brings its catalog results into view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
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
    final discovery = find.byWidgetPredicate(
      (widget) =>
          widget is CategoryDiscoveryTile && widget.category.id == 'polish',
    );
    await tester.scrollUntilVisible(
      discovery,
      400,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(discovery);
    await tester.pumpAndSettle();
    final toolbar = tester.getRect(find.byType(CatalogToolbar));
    expect(toolbar.top, greaterThanOrEqualTo(0));
    expect(toolbar.bottom, lessThan(300));
    expect(find.text('1 product'), findsWidgets);
    expect(
      find.byKey(ValueKey('product-tile-${sampleProducts.first.id}')),
      findsOneWidget,
    );
    final product = tester.getRect(find.byType(CategoryProductCard).first);
    expect(product.top, greaterThanOrEqualTo(0));
    expect(product.top, lessThan(844));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Add, plus and minus update both views of the shared cart', (
    tester,
  ) async {
    final product = sampleProducts.first;
    final other = sampleProducts.last;
    final cart = ValueNotifier<List<Product>>([other]);
    addTearDown(cart.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              for (var i = 0; i < 2; i++)
                CartAddButton(
                  cart: cart,
                  product: product,
                  onAdd: () => cart.value = [...cart.value, product],
                ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add to cart').first);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNWidgets(2));
    expect(cart.value, [other, product]);
    await tester.tap(find.byTooltip('Add one ${product.name}').first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Remove one ${product.name}').last);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Remove one ${product.name}').first);
    await tester.pumpAndSettle();
    expect(find.text('Add to cart'), findsNWidgets(2));
    expect(cart.value, [other]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quantity cannot exceed stock and a sold-out cart item can be removed',
    (tester) async {
      final product = sampleProducts.first;
      final cart = ValueNotifier<List<Product>>(
        List.filled(product.stockQuantity, product),
      );
      addTearDown(cart.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: CartAddButton(
              cart: cart,
              product: product,
              onAdd: () => cart.value = [...cart.value, product],
            ),
          ),
        ),
      );
      final capped = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) =>
              widget is IconButton &&
              widget.tooltip == 'Maximum available stock reached',
        ),
      );
      expect(capped.onPressed, isNull);
      await tester.tap(find.byTooltip('Remove one ${product.name}'));
      await tester.pumpAndSettle();
      expect(cart.value.length, product.stockQuantity - 1);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton &&
                    widget.tooltip == 'Add one ${product.name}',
              ),
            )
            .onPressed,
        isNotNull,
      );
      const unavailable = Product(
        id: 'unavailable',
        stockQuantity: 0,
        name: 'Unavailable',
        subtitle: '',
        price: Money(100),
        mrp: Money(100),
        asset: '',
        category: 'Polish',
      );
      cart.value = [unavailable];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: CartAddButton(
              cart: cart,
              product: unavailable,
              onAdd: () => fail('Unavailable product must not be added'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove one Unavailable'));
      await tester.pumpAndSettle();
      expect(cart.value, isEmpty);
      expect(find.text('Sold out'), findsOneWidget);
    },
  );

  testWidgets(
    'product actions stay stable and photos stay complete across phone widths',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final cart = ValueNotifier<List<Product>>([]);
      final favorites = ValueNotifier<Set<String>>({});
      addTearDown(cart.dispose);
      addTearDown(favorites.dispose);
      final product = sampleProducts.first;
      for (final width in [360.0, 390.0, 430.0]) {
        for (final scale in [1.0, 2.0]) {
          tester.view.physicalSize = Size(width, 900);
          cart.value = [];
          final tileWidth = scale > 1 ? width - 32 : (width - 44) / 2;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) => SingleChildScrollView(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: tileWidth,
                        height: ProductTile.extentFor(context, tileWidth),
                        child: ProductTile(
                          product: product,
                          cart: cart,
                          favorites: favorites,
                          onOpen: () {},
                          onAdd: () => cart.value = [...cart.value, product],
                          onToggleFavorite: () {},
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final before = tester.getSize(find.byType(ProductTile));
          await tester.ensureVisible(find.text('Add to cart'));
          await tester.tap(find.text('Add to cart'));
          await tester.pumpAndSettle();
          expect(tester.getSize(find.byType(ProductTile)), before);
          for (final button
              in find
                  .descendant(
                    of: find.byType(CartAddButton),
                    matching: find.byType(IconButton),
                  )
                  .evaluate()) {
            final size = tester.getSize(find.byWidget(button.widget));
            expect(size.width, greaterThanOrEqualTo(48));
            expect(size.height, greaterThanOrEqualTo(48));
          }
          final image = tester.widget<Image>(find.byType(Image));
          expect(image.fit, BoxFit.cover);
          expect(
            tester.takeException(),
            isNull,
            reason: '$width px, ${scale}x text',
          );
          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
    },
  );

  test('catalog card uses the approved taller photographic panel', () {
    expect(ProductTile.imageAspectRatio, 1.22);
  });

  testWidgets('discovery footers reflow without duplicate poster UI', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const category = CategoryDefinition(
      id: 'gift',
      label: 'Gift Packs',
      image: 'assets/runtime/category_experience/category_gift_packs_v01.webp',
      photoRegion: Rect.fromLTWH(60, 165, 1002, 870),
      matchingTerms: ['gift'],
    );
    for (final scale in [1.0, 2.0]) {
      final tileWidth = scale > 1 ? 328.0 : 158.0;
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => SizedBox(
                width: tileWidth,
                height: CategoryDiscoveryTile.extentFor(context, tileWidth),
                child: CategoryDiscoveryTile(
                  category: category,
                  count: 0,
                  selected: false,
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gift Packs'), findsOneWidget);
      expect(find.text('0 products'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
