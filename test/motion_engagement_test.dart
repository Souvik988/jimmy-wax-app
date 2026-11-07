import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/data/catalog.dart';
import 'package:jimmy_wax_app/core/ui/app_motion.dart';
import 'package:jimmy_wax_app/core/ui/shopping_feedback.dart';
import 'package:jimmy_wax_app/features/home/care_ritual_section.dart';

void main() {
  testWidgets(
    'quantity follows the shared product cart and stays after the transition',
    (tester) async {
      final cart = ValueNotifier<List<Product>>([]);
      addTearDown(cart.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CartAddButton(
              product: sampleProducts.first,
              cart: cart,
              onAdd: () {},
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add to cart'));
      await tester.pumpAndSettle();
      expect(find.text('Add to cart'), findsOneWidget);
      cart.value = [sampleProducts.last];
      await tester.pumpAndSettle();
      expect(find.text('Add to cart'), findsOneWidget);
      cart.value = [...cart.value, sampleProducts.first];
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      cart.value = [...cart.value, sampleProducts.first];
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Scroll reveal waits for viewport, runs once and respects reduced motion',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final revealKey = GlobalKey();
      Widget page(bool reduced) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
            body: SingleChildScrollView(
              controller: scroll,
              child: Column(
                children: [
                  const SizedBox(height: 1200),
                  ScrollReveal(
                    key: revealKey,
                    child: const SizedBox(height: 100, child: Text('Story')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(page(false));
      await tester.pumpAndSettle();
      FadeTransition fade() => tester.widget<FadeTransition>(
        find.descendant(
          of: find.byKey(revealKey),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(fade().opacity.value, 0);
      scroll.jumpTo(1100);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(fade().opacity.value, 1);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(fade().opacity.value, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(page(true));
      await tester.pump();
      expect(fade().opacity.value, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Ritual next action explores all steps without changing route', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CareRitualSection(onOpenGuide: () {}, onShopCare: () {}),
          ),
        ),
      ),
    );
    for (final title in [
      'A little goes a long way.',
      'Bring back the shine.',
      'Start with a clean slate.',
    ]) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('ritual-next-step')),
      );
      await tester.tap(find.byKey(const ValueKey('ritual-next-step')));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
