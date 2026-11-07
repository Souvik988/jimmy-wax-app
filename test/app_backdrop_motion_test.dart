import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/theme/app_backdrop.dart';

void main() {
  Future<void> showBackdrop(WidgetTester tester, {bool reduced = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: AppBackdropHost(child: child!),
        ),
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: Builder(
            builder: (context) => Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    const BackdropLightNotification().dispatch(context),
                child: const Text('Polish'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage(AppBackdrop.materialAsset),
        tester.element(find.byType(AppBackdrop)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('light responds to shopping, settles, and pauses in background', (
    tester,
  ) async {
    await showBackdrop(tester);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.tap(find.text('Polish'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.tap(find.text('Polish'));
    await tester.pump(const Duration(milliseconds: 100));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion keeps material static and controls tappable', (
    tester,
  ) async {
    await showBackdrop(tester, reduced: true);
    await tester.tap(find.text('Polish'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
}
