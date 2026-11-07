import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/home/testimonial_section.dart';

void main() {
  testWidgets(
    'approved hero stays wide with overlapping cards at phone widths',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final width in [360.0, 375.0, 390.0, 412.0, 430.0, 768.0, 1200.0]) {
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(
              body: SingleChildScrollView(child: TestimonialSection()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final hero = find.byKey(const ValueKey('testimonial-hero'));
        expect(hero, findsOneWidget);
        final imageRect = tester.getRect(hero);
        expect(imageRect.height, closeTo(width * 941 / 1672, .1));
        final carouselRect = tester.getRect(
          find.byKey(const ValueKey('testimonial-carousel')),
        );
        expect(
          imageRect.bottom - carouselRect.top,
          closeTo(width < 600 ? 30 : 38, .1),
        );
        expect(tester.takeException(), isNull, reason: 'width $width');
      }
    },
  );

  testWidgets('reviews can be swiped and pagination selects a story', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: TestimonialSection()),
      ),
    );
    await tester.pumpAndSettle();
    final carousel = find.byKey(const ValueKey('testimonial-carousel'));
    await tester.drag(carousel, const Offset(-330, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<PageView>(carousel).controller!.page, closeTo(1, .01));
    await tester.tap(find.byKey(const ValueKey('testimonial-page-3')));
    await tester.pumpAndSettle();
    // With padEnds disabled the final page rests flush with the right edge.
    expect(tester.widget<PageView>(carousel).controller!.page!.round(), 3);
    expect(find.text('Priya M.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
