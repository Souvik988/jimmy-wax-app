import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/features/experience/experience_links.dart';

void main() {
  group('experience deep links', () {
    test('maps only app-owned product/category/collection routes', () {
      expect(experienceActionForLink('jimmywax://app/product/twinkle-shine'), {
        'type': 'product',
        'productId': 'twinkle-shine',
      });
      expect(experienceActionForLink('jimmywax://app/category/leather_polish'), {
        'type': 'category',
        'categoryId': 'leather_polish',
      });
      expect(experienceActionForLink('jimmywax://app/collection/best-sellers'), {
        'type': 'collection',
        'slug': 'best-sellers',
      });
    });

    test('maps known root screens and ignores untrusted input', () {
      expect(experienceActionForLink('jimmywax://app/cart'), {
        'type': 'screen',
        'screen': 'cart',
      });
      expect(experienceActionForLink('https://example.com/cart'), isNull);
      expect(experienceActionForLink('jimmywax://app/product/a?next=cart'), isNull);
      expect(experienceActionForLink('jimmywax://app/product/../cart'), isNull);
      expect(experienceActionForLink('jimmywax://app/unknown'), isNull);
    });
  });
}
