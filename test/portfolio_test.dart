import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/data/storage/key_value_store.dart';
import 'package:trading_app/domain/order.dart';
import 'package:trading_app/features/trade/portfolio_controller.dart';

void main() {
  late MemoryStore store;
  late PortfolioController p;

  setUp(() {
    store = MemoryStore();
    p = PortfolioController(store, startingBalancePaise: 1000000); // ₹10,000
  });

  Future<Order> buy(int q, int px) =>
      p.placeOrder(symbol: 'ITC', side: Side.buy, quantity: q, ltpPaise: px);
  Future<Order> sell(int q, int px) =>
      p.placeOrder(symbol: 'ITC', side: Side.sell, quantity: q, ltpPaise: px);

  test('buy deducts qty × LTP and creates a holding', () async {
    await buy(10, 47005);
    expect(p.balancePaise, 1000000 - 470050);
    expect(p.holding('ITC')!.quantity, 10);
    expect(p.holding('ITC')!.avgCostPaise, 47005);
  });

  test('second buy updates quantity and average cost', () async {
    await buy(10, 10000);
    await buy(10, 20000);
    final h = p.holding('ITC')!;
    expect(h.quantity, 20);
    expect(h.investedPaise, 300000);
    expect(h.avgCostPaise, 15000);
  });

  test('partial sell keeps average cost; full sell removes the holding', () async {
    await buy(10, 10000);
    await buy(10, 20000);
    await sell(5, 30000);
    expect(p.holding('ITC')!.quantity, 15);
    expect(p.holding('ITC')!.avgCostPaise, 15000);
    expect(p.balancePaise, 1000000 - 300000 + 150000);
    await sell(15, 30000);
    expect(p.holding('ITC'), isNull);
  });

  test('rejects over-balance buys and over-holding sells without side effects', () async {
    expect(() => buy(1000, 10000), throwsA(isA<OrderRejected>()));
    expect(() => sell(1, 10000), throwsA(isA<OrderRejected>()));
    expect(p.balancePaise, 1000000);
    expect(p.orders, isEmpty);
  });

  test('state survives a restart; corrupt data falls back safely', () async {
    await buy(3, 10000);
    final restored = PortfolioController(store, startingBalancePaise: 1000000)..load();
    expect(restored.balancePaise, 1000000 - 30000);
    expect(restored.holding('ITC')!.quantity, 3);
    expect(restored.orders.single.id, 1);

    store.data['portfolio_v1'] = '{not json';
    final broken = PortfolioController(store, startingBalancePaise: 1000000)..load();
    expect(broken.balancePaise, 1000000);
  });
}
