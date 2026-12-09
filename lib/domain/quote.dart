import '../core/money.dart';

/// Immutable snapshot of one stock's price.
class Quote {
  const Quote({
    required this.symbol,
    required this.ltpPaise,
    required this.prevClosePaise,
    this.direction = 0,
  });

  final String symbol;
  final int ltpPaise;
  final int prevClosePaise;

  /// +1 if the last tick moved up, -1 if down, 0 if none yet.
  final int direction;

  int get changePaise => ltpPaise - prevClosePaise;
  int get changeBps => Money.bps(changePaise, prevClosePaise);

  Quote next(int ltp) => Quote(
        symbol: symbol,
        ltpPaise: ltp,
        prevClosePaise: prevClosePaise,
        direction: ltp.compareTo(ltpPaise),
      );
}
