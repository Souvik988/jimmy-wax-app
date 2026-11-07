import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/ui/loading_skeleton.dart';

void main() {
  testWidgets('loading pages fit phones and landscape at large text sizes', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final size in [
      const Size(360, 800),
      const Size(411, 914),
      const Size(800, 360),
    ]) {
      tester.view.physicalSize = size;
      for (final home in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: const TextScaler.linear(2),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SafeArea(child: StorePageSkeleton(home: home)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size home=$home');
        expect(tester.hasRunningAnimations, isFalse);
        expect(find.byType(SkeletonSurface), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });

  testWidgets(
    'one loading shimmer pauses in background and stops on disposal',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: StorePageSkeleton())),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
