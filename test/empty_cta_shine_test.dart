import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/ui/gold_button.dart';
import 'package:jimmy_wax_app/features/mascot/mascot_view.dart';

void main() {
  testWidgets('empty-state primary action carries the shared gold edge glint', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MascotEmptyState(
            art: MascotSceneArt.emptyCart,
            artKey: 'test-empty-cart',
            title: 'Your Cart is Empty',
            body: 'Bring back the shine.',
            actionLabel: 'Start Shopping',
            onAction: () {},
          ),
        ),
      ),
    );

    final action = tester.widget<GoldButton>(find.byType(GoldButton));
    expect(action.shine, isTrue);
  });
}
