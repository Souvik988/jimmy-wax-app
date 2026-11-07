import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/theme/app_theme.dart';
import 'package:jimmy_wax_app/features/catalog/category_experience.dart';

void main() {
  testWidgets(
    'empty categories keep the face visible and the recovery action usable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var resets = 0;
      for (final width in [360.0, 390.0, 430.0]) {
        for (final scale in [1.0, 2.0]) {
          tester.view.physicalSize = Size(width, 800);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: CatalogEmptyState(
                    searchEmpty: false,
                    onReset: () => resets++,
                    onClearSearch: () =>
                        fail('Category recovery must reset the catalog'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final illustration = find.byKey(
            const ValueKey('category-empty-illustration'),
          );
          final image = tester.widget<Image>(illustration);
          final size = tester.getSize(illustration);
          // Source photograph: 1122 x 1402. The face occupies this source region;
          // the artwork's baked headline begins around y=800. Check the actual
          // painted source rectangle, rather than just checking an alignment flag.
          const source = Size(1122, 1402);
          final fitted = applyBoxFit(image.fit!, source, size);
          final crop = image.alignment
              .resolve(TextDirection.ltr)
              .inscribe(fitted.source, Offset.zero & source);
          const face = Rect.fromLTRB(250, 100, 600, 460);
          expect(crop.contains(face.topLeft), isTrue);
          expect(crop.contains(face.bottomRight), isTrue);
          expect(crop.bottom, lessThan(800));
          expect(find.text('No Products in This Category Yet'), findsOneWidget);
          final action = find.text('Browse All Products');
          await tester.ensureVisible(action);
          await tester.tap(action);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$width px, ${scale}x text',
          );
          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
      expect(resets, 6);
    },
  );
}
