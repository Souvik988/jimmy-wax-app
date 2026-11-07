import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/ui/app_motion.dart';
import 'package:jimmy_wax_app/features/home/care_ritual_section.dart';
import 'package:jimmy_wax_app/features/home/testimonial_section.dart';
import 'package:jimmy_wax_app/main.dart';

import 'support/fake_location.dart';
import 'support/fake_store_repository.dart';
import 'support/splash_readiness.dart';

double revealOpacity(WidgetTester tester, Element reveal) {
  final fade =
      find
              .descendant(
                of: find.byWidget(reveal.widget),
                matching: find.byType(FadeTransition),
              )
              .evaluate()
              .first
              .widget
          as FadeTransition;
  return fade.opacity.value;
}

void main() {
  testWidgets(
    'every Home section (stories, care ritual…) becomes visible when scrolled to',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        JimmyWaxApp(
          repository: FakeStoreRepository(),
          location: fakeLocationController(apiKey: ''),
        ),
      );
      await paintSplashArtwork(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));

      // Sections below the fold stay hidden until reached...
      expect(find.byType(TestimonialSection), findsOneWidget);
      expect(find.byType(CareRitualSection), findsOneWidget);

      final scroller = find.byType(SingleChildScrollView).first;
      for (var i = 0; i < 6; i++) {
        await tester.fling(scroller, const Offset(0, -700), 2000);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
      }
      // ...and every one of them is fully shown at the bottom of the page.
      final reveals = find.byType(ScrollReveal).evaluate().toList();
      expect(reveals.length, greaterThanOrEqualTo(4));
      for (final reveal in reveals) {
        expect(revealOpacity(tester, reveal), 1.0);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a section still reveals after its scroll position is replaced', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final physics = ValueNotifier<ScrollPhysics>(const ClampingScrollPhysics());
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<ScrollPhysics>(
          valueListenable: physics,
          builder: (context, value, _) => SingleChildScrollView(
            // Changing the physics type makes Flutter build a new ScrollPosition.
            physics: value,
            child: const Column(
              children: [
                SizedBox(height: 1400),
                ScrollReveal(child: SizedBox(height: 200, child: Text('late'))),
                SizedBox(height: 600),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final before = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    physics.value = const BouncingScrollPhysics();
    await tester.pump();
    await tester.pump();
    final after = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    expect(identical(before, after), isFalse, reason: 'precondition');

    final reveal = find.byType(ScrollReveal).evaluate().single;
    expect(revealOpacity(tester, reveal), 0.0);
    await tester.drag(find.byType(Scrollable), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(revealOpacity(tester, reveal), 1.0);
  });

  testWidgets('reduced motion shows every section immediately', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(height: 3000),
                ScrollReveal(child: SizedBox(height: 50, child: Text('x'))),
              ],
            ),
          ),
        ),
      ),
    );
    final reveal = find.byType(ScrollReveal).evaluate().single;
    expect(revealOpacity(tester, reveal), 1.0);
  });
}
