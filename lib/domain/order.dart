enum Side { buy, sell }

class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.executedAt,
  });

  final int id;
  final String symbol;
  final Side side;
  final int quantity;

  /// Execution price (LTP at the moment of submission), in paise.
  final int pricePaise;
  final DateTime executedAt;

  int get valuePaise => quantity * pricePaise;

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'qty': quantity,
        'price': pricePaise,
        'at': executedAt.millisecondsSinceEpoch,
      };

  factory Order.fromJson(Map<String, Object?> j) => Order(
        id: j['id'] as int,
        symbol: j['symbol'] as String,
        side: Side.values.byName(j['side'] as String),
        quantity: j['qty'] as int,
        pricePaise: j['price'] as int,
        executedAt: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      );
}
