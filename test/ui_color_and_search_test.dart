import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/theme/app_colors.dart';
import 'package:jimmy_wax_app/core/theme/app_backdrop.dart';
import 'package:jimmy_wax_app/core/theme/app_surface.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/main.dart';

double contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  return (a > b ? a + .05 : b + .05) / (a > b ? b + .05 : a + .05);
}

void main() {
  test('small text colour roles meet 4.5:1 on their intended surfaces', () {
    for (final ink in [
      AppColors.text,
      AppColors.muted,
      AppColors.subtle,
      AppColors.gold,
      AppColors.success,
      AppColors.error,
    ]) {
      for (final surface in [
        AppColors.night,
        AppColors.surface,
        AppColors.elevated,
        AppColors.softSurface,
        // Check actual material highlights, rather than only flat base tokens.
        ...AppSurface.decoration().gradient!.colors,
        ...AppSurface.decoration(tier: SurfaceTier.overlay).gradient!.colors,
        AppBackdrop.materialMaximum,
      ]) {
        expect(
          contrast(ink, surface),
          greaterThanOrEqualTo(4.5),
          reason: '$ink on $surface',
        );
      }
    }
    expect(
      contrast(AppColors.onCreamSecondary, AppColors.cream),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.espresso, AppColors.gold),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets(
    'search filters products and clear recovers the complete catalog',
    (tester) async {
      final cart = ValueNotifier<List<Product>>([]);
      final favorites = ValueNotifier<Set<String>>({});
      addTearDown(cart.dispose);
      addTearDown(favorites.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: SearchScreen(cart: cart, favorites: favorites),
        ),
      );
      await tester.enterText(find.byType(TextField), 'not-a-jimmy-product');
      await tester.pumpAndSettle();
      expect(find.text('No results found'), findsOneWidget);
      expect(find.text('0 products'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('${sampleProducts.length} products'), findsOneWidget);
      await tester.enterText(find.byType(TextField), sampleProducts.first.name);
      await tester.pumpAndSettle();
      expect(find.text('1 product'), findsOneWidget);
      expect(find.text('No results found'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
