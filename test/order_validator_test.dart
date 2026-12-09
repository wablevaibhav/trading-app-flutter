import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/domain/order.dart';
import 'package:trading_app/features/trade/order_validator.dart';

OrderValidation v(String q, {Side side = Side.buy, int ltp = 10000, int bal = 1000000, int held = 0}) =>
    validateOrder(side: side, rawQuantity: q, ltpPaise: ltp, balancePaise: bal, heldQuantity: held);

void main() {
  test('rejects empty, zero, negative, fractional and junk', () {
    expect(v('').isValid, false);
    expect(v('0').error, 'Quantity must be at least 1');
    expect(v('-3').error, 'Quantity cannot be negative');
    expect(v('1.5').error, 'Quantity must be a whole number');
    expect(v('abc').error, 'Enter a valid number');
    expect(v('99999999').error, 'Quantity is too large');
  });

  test('buy is blocked when value exceeds balance, allowed at the limit', () {
    expect(v('101').isValid, false); // 101 × ₹100 = ₹10,100 > ₹10,000
    expect(v('101').error, contains('Insufficient balance'));
    expect(v('100').isValid, true);
  });

  test('sell is blocked above held quantity', () {
    expect(v('3', side: Side.sell, held: 2).error, 'You hold only 2 shares');
    expect(v('1', side: Side.sell, held: 0).error, contains("don't hold"));
    expect(v('2', side: Side.sell, held: 2).isValid, true);
  });
}
