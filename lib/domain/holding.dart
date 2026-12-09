import '../core/money.dart';

class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.investedPaise,
  });

  final String symbol;
  final int quantity;

  /// Total cost basis in paise. Average cost is derived from it so that
  /// `invested`, `value` and `P&L` always add up exactly.
  final int investedPaise;

  int get avgCostPaise => Money.mulDivRound(investedPaise, 1, quantity);

  Map<String, Object?> toJson() =>
      {'symbol': symbol, 'qty': quantity, 'invested': investedPaise};

  factory Holding.fromJson(Map<String, Object?> j) => Holding(
        symbol: j['symbol'] as String,
        quantity: j['qty'] as int,
        investedPaise: j['invested'] as int,
      );
}

/// A holding priced at a given LTP.
class HoldingMetrics {
  HoldingMetrics(this.holding, this.ltpPaise);
  final Holding holding;
  final int ltpPaise;

  int get valuePaise => holding.quantity * ltpPaise;
  int get pnlPaise => valuePaise - holding.investedPaise;
  int get pnlBps => Money.bps(pnlPaise, holding.investedPaise);
}
