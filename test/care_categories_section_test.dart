import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/features/home/jimmy_wax_care_categories_section.dart';

Widget _subject({
  required Size size,
  required ValueChanged<String> onSelect,
  double textScale = 1,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: JimmyWaxCareCategoriesSection(onCategorySelected: onSelect),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('keeps all approved categories available on a 360px phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _subject(size: const Size(360, 800), onSelect: (_) {}),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CareCategoryItem), findsNWidgets(4));
    for (final label in const [
      'Polish',
      'Care Kits',
      'Accessories',
      'Gift Pack',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Care Categories'), findsOneWidget);
    expect(find.text('Everything for a Brighter Tomorrow'), findsOneWidget);
  });

  testWidgets('sends the selected category key to the existing catalog flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 914);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? selected;
    await tester.pumpWidget(
      _subject(
        size: const Size(411, 914),
        onSelect: (value) => selected = value,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Accessories'));
    await tester.pumpAndSettle();
    expect(selected, 'brush-tools');
  });

  testWidgets('remains compact with 130 percent system text', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _subject(size: const Size(360, 800), textScale: 1.3, onSelect: (_) {}),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CareCategoryItem), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
