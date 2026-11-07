import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/core/ui/product_tile.dart';
import 'package:jimmy_wax_app/features/product_details/product_detail_sections.dart';

void main() {
  testWidgets('related product Add follows the shared cart quantity', (
    tester,
  ) async {
    final cart = ValueNotifier<List<Product>>([]);
    final favorites = ValueNotifier<Set<String>>({});
    addTearDown(cart.dispose);
    addTearDown(favorites.dispose);
    final product = sampleProducts.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: RelatedProductsSection(
            products: [product],
            cart: cart,
            favorites: favorites,
            onOpen: (_) {},
            onAdd: (item) => cart.value = [...cart.value, item],
            onToggleFavorite: (_) {},
          ),
        ),
      ),
    );

    expect(find.byType(ProductTile), findsOneWidget);
    await tester.tap(find.text('Add to cart'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(cart.value.length, 1);
    expect(find.byTooltip('Remove one ${product.name}'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove one ${product.name}'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(cart.value, isEmpty);
    expect(find.text('Add to cart'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
