import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy_wax_app/core/money/money.dart';

void main() {
  test('keeps every paisa through add and multiply', () {
    const price = Money(29999); // ₹299.99
    expect(price.times(3).minorUnits, 89997);
    expect((price + const Money(1)).minorUnits, 30000);
    expect(Money.sum(const [Money(1), Money(2), Money(3)]).minorUnits, 6);
  });

  test('formats whole and fractional rupees with Indian grouping', () {
    expect(const Money(29900).format(), '₹299');
    expect(const Money(29950).format(), '₹299.50');
    expect(const Money(5).format(), '₹0.05');
    expect(const Money(123456700).format(), '₹12,34,567');
    expect(const Money(-1000).format(), '-₹10');
  });

  test('percentOff uses integer rounding and never goes negative', () {
    expect(const Money(29900).percentOff(const Money(39900)), 25);
    expect(const Money(39900).percentOff(const Money(29900)), 0);
    expect(const Money(100).percentOff(const Money(0)), 0);
  });

  test('refuses to mix currencies', () {
    expect(
      () => const Money(1) + const Money(1, currency: 'USD'),
      throwsArgumentError,
    );
  });
}
