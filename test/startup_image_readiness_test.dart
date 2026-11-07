import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/startup/splash_screen.dart';

void main() {
  testWidgets('cold image load cannot consume the visible opening duration', (
    tester,
  ) async {
    final provider = _ControlledSplashImage();
    final image = (await tester.runAsync(
      () => createTestImage(width: 8, height: 16, cache: false),
    ))!;
    addTearDown(image.dispose);
    var completions = 0;
    await tester.pumpWidget(_page(provider, onFinished: () => completions++));

    await tester.pump(const Duration(seconds: 8));
    expect(completions, 0);
    expect(_line(tester).widthFactor, 0);
    expect(tester.hasRunningAnimations, isFalse);

    provider.complete(image.clone());
    // The first decoded frame is laid out and painted. Only its post-frame
    // callback starts the drawing line and the completion clock.
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(completions, 0);
    expect(_line(tester).widthFactor, 0);
    await tester.pump(const Duration(milliseconds: 2599));
    expect(completions, 0);
    expect(_line(tester).widthFactor, 1);
    await tester.pump(const Duration(milliseconds: 1));
    // The full 2.6 seconds have been displayed. Flutter finishes its
    // interpolation on the next tick strictly after the duration endpoint.
    expect(completions, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(completions, 1);

    // A parent rebuild or another painted image frame cannot replay startup.
    await tester.pumpWidget(_page(provider, onFinished: () => completions++));
    await tester.pump(const Duration(seconds: 8));
    expect(completions, 1);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    await provider.evict();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion waits for imagery but imposes no display delay', (
    tester,
  ) async {
    final provider = _ControlledSplashImage();
    final image = (await tester.runAsync(
      () => createTestImage(width: 8, height: 16, cache: false),
    ))!;
    addTearDown(image.dispose);
    var completions = 0;
    await tester.pumpWidget(
      _page(provider, reduced: true, onFinished: () => completions++),
    );
    await tester.pump(const Duration(seconds: 8));
    expect(completions, 0);
    expect(_line(tester).widthFactor, 1);
    expect(tester.hasRunningAnimations, isFalse);

    provider.complete(image.clone());
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(completions, 1);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(seconds: 8));
    expect(completions, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await provider.evict();
    expect(tester.takeException(), isNull);
  });

  testWidgets('image failure paints a native fallback and completes once', (
    tester,
  ) async {
    final provider = _ControlledSplashImage();
    var completions = 0;
    await tester.pumpWidget(_page(provider, onFinished: () => completions++));
    await tester.pump(const Duration(seconds: 8));
    expect(completions, 0);
    provider.fail(StateError('Artwork decode failed'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('splash-art-fallback')), findsOneWidget);
    expect(completions, 0);
    await tester.pump(SplashScreen.duration);
    expect(completions, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(completions, 1);
    await tester.pump(const Duration(seconds: 8));
    expect(completions, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await provider.evict();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'disposing before the first decoded frame never completes startup',
    (tester) async {
      final provider = _ControlledSplashImage();
      final image = (await tester.runAsync(
        () => createTestImage(width: 8, height: 16, cache: false),
      ))!;
      addTearDown(image.dispose);
      var completions = 0;
      await tester.pumpWidget(_page(provider, onFinished: () => completions++));
      await tester.pumpWidget(const SizedBox.shrink());
      provider.complete(image.clone());
      await tester.pump(const Duration(seconds: 8));
      expect(completions, 0);
      expect(tester.hasRunningAnimations, isFalse);
      await provider.evict();
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _page(
  ImageProvider<Object> provider, {
  required VoidCallback onFinished,
  bool reduced = false,
}) => MaterialApp(
  theme: AppTheme.dark,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: child!,
  ),
  home: SplashScreen(imageProvider: provider, onFinished: onFinished),
);

FractionallySizedBox _line(WidgetTester tester) =>
    tester.widget<FractionallySizedBox>(
      find.descendant(
        of: find.byType(SplashScreen),
        matching: find.byType(FractionallySizedBox),
      ),
    );

/// A controlled first image frame, without filesystem timing or decoder races.
class _ControlledSplashImage extends ImageProvider<_ControlledSplashImage> {
  final _frame = Completer<ImageInfo>();

  void complete(ui.Image image) => _frame.complete(ImageInfo(image: image));

  void fail(Object error) => _frame.completeError(error, StackTrace.current);

  @override
  Future<_ControlledSplashImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _ControlledSplashImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_frame.future);
}
