import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Paint the real decoded portrait before advancing a startup test's clock.
/// Widget tests do not otherwise wait for asynchronous asset decoding.
Future<void> paintSplashArtwork(WidgetTester tester) async {
  final artwork = find.byKey(const ValueKey('portrait-splash-art'));
  expect(artwork, findsOneWidget);
  final image = tester.widget<Image>(artwork);
  await tester.runAsync(
    () => precacheImage(image.image, tester.element(artwork)),
  );
  // Flush image delivery, its first paint, and the opening ticker's first
  // frame. No display time elapses during these zero-duration pumps.
  await tester.pump();
  await tester.pump();
  await tester.pump();
  final pixels = tester.widget<RawImage>(
    find.descendant(of: artwork, matching: find.byType(RawImage)),
  );
  expect(
    pixels.image,
    isNotNull,
    reason: 'the real splash portrait is decoded',
  );
}
