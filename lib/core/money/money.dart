/// Integer minor-unit money. Never uses floating point; every paisa is kept.
class Money implements Comparable<Money> {
  const Money(this.minorUnits, {this.currency = 'INR'});

  const Money.zero({this.currency = 'INR'}) : minorUnits = 0;

  /// Amount in the currency's minor unit (paise for INR).
  final int minorUnits;

  /// ISO 4217 currency code. INR is the only launch currency.
  final String currency;

  static const int _minorPerMajor = 100;

  bool get isZero => minorUnits == 0;
  bool get isNegative => minorUnits < 0;

  Money operator +(Money other) {
    _requireSameCurrency(other);
    return Money(minorUnits + other.minorUnits, currency: currency);
  }

  Money operator -(Money other) {
    _requireSameCurrency(other);
    return Money(minorUnits - other.minorUnits, currency: currency);
  }

  /// Exact multiplication by a whole quantity.
  Money times(int quantity) => Money(minorUnits * quantity, currency: currency);

  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;
  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;

  @override
  int compareTo(Money other) {
    _requireSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  /// Whole-percent saving of [mrp] versus this price, rounded half up using
  /// integer arithmetic. Returns 0 when there is no saving.
  int percentOff(Money mrp) {
    _requireSameCurrency(mrp);
    if (mrp.minorUnits <= 0 || mrp.minorUnits <= minorUnits) return 0;
    final saving = mrp.minorUnits - minorUnits;
    return (saving * 100 * 2 + mrp.minorUnits) ~/ (mrp.minorUnits * 2);
  }

  /// Sum of [values]; an empty list yields zero in [currency].
  static Money sum(Iterable<Money> values, {String currency = 'INR'}) =>
      values.fold(Money.zero(currency: currency), (a, b) => a + b);

  /// Display text such as `₹299`, `₹299.50`, `-₹10`. Whole amounts omit the
  /// decimal part; fractional amounts always show two digits.
  String format() {
    final negative = minorUnits < 0;
    final abs = minorUnits.abs();
    final major = abs ~/ _minorPerMajor;
    final minor = abs % _minorPerMajor;
    final grouped = _groupIndian(major);
    final body = minor == 0
        ? grouped
        : '$grouped.${minor.toString().padLeft(2, '0')}';
    return '${negative ? '-' : ''}${_symbol(currency)}$body';
  }

  @override
  String toString() => format();

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.minorUnits == minorUnits &&
      other.currency == currency;

  @override
  int get hashCode => Object.hash(minorUnits, currency);

  void _requireSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Currency mismatch: $currency vs ${other.currency}');
    }
  }

  static String _symbol(String currency) =>
      currency == 'INR' ? '₹' : '$currency ';

  /// Indian digit grouping (12,34,567) for INR-first launch.
  static String _groupIndian(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},$last3';
  }
}
