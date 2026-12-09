import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/data/market/market_feed.dart';

void main() {
  test('every stock stays on tick size within circuit limits under stress', () {
    final feed = MarketFeed(random: Random(1), ticksPerSecondPerStock: 50);
    for (var i = 0; i < 600; i++) {
      feed.advance(0.1);
    }
    for (final s in feed.symbols) {
      final q = feed.current(s);
      expect(q.ltpPaise % MarketFeed.tickSizePaise, 0);
      expect(q.ltpPaise, inInclusiveRange(q.prevClosePaise * 0.8, q.prevClosePaise * 1.2));
    }
  });

  test('notifies once per wake-up per stock, and only when price changed', () {
    final feed = MarketFeed(random: Random(2), ticksPerSecondPerStock: 50);
    var notifications = 0;
    feed.quote('TCS').addListener(() => notifications++);
    feed.advance(0.1); // ~5 ticks coalesced
    expect(notifications, lessThanOrEqualTo(1));
  });

  test('direction reflects the last move and unknown symbols throw', () {
    final feed = MarketFeed(random: Random(3), ticksPerSecondPerStock: 5);
    var last = feed.current('INFY').ltpPaise;
    for (var i = 0; i < 50; i++) {
      feed.advance(0.2);
      final q = feed.current('INFY');
      if (q.ltpPaise != last) expect(q.direction, q.ltpPaise > last ? 1 : -1);
      last = q.ltpPaise;
    }
    expect(() => feed.quote('NOPE'), throwsArgumentError);
  });
}
