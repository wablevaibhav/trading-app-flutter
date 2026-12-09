import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';

void main() {
  test('formats with Indian grouping', () {
    expect(Money.format(100000000), '₹10,00,000.00');
    expect(Money.format(295005), '₹2,950.05');
    expect(Money.format(99), '₹0.99');
    expect(Money.format(-123456), '-₹1,234.56');
    expect(Money.format(500, signed: true), '+₹5.00');
    expect(Money.format(0, signed: true), '₹0.00');
  });

  test('basis points round half away from zero', () {
    expect(Money.bps(1, 3), 3333);
    expect(Money.bps(-1, 3), -3333);
    expect(Money.bps(5, 0), 0);
    expect(Money.formatBps(123), '+1.23%');
    expect(Money.formatBps(-5), '-0.05%');
  });

  test('integer math has no floating-point drift', () {
    // 0.1 + 0.2 style traps: 3 × ₹0.10 is exactly ₹0.30.
    expect(Money.format(10 * 3), '₹0.30');
  });
}
