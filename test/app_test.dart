import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/core/app_scope.dart';
import 'package:trading_app/data/market/market_feed.dart';
import 'package:trading_app/data/storage/key_value_store.dart';
import 'package:trading_app/features/trade/portfolio_controller.dart';
import 'package:trading_app/features/watchlist/watchlist_controller.dart';

AppServices services() {
  final store = MemoryStore();
  return AppServices(
    feed: MarketFeed(random: Random(7)),
    watchlists: WatchlistController(store)..load(),
    portfolio: PortfolioController(store)..load(),
  );
}

void main() {
  testWidgets('watchlist -> ticket -> buy -> confirmation -> holdings', (tester) async {
    final s = services();
    await tester.pumpWidget(TradingApp(services: s));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('RELIANCE'), findsOneWidget);
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();

    expect(find.text('Buy RELIANCE'), findsOneWidget); // ticket pre-filled
    final buyButton = find.text('BUY RELIANCE');
    await tester.enterText(find.byType(TextField), '1.5');
    await tester.pump();
    expect(find.text('Quantity must be a whole number'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '2');
    await tester.pump();
    await tester.tap(buyButton);
    await tester.pumpAndSettle();

    expect(find.text('Order executed'), findsOneWidget);
    expect(s.portfolio.holding('RELIANCE')!.quantity, 2);

    await tester.tap(find.text('View holdings'));
    await tester.pumpAndSettle();
    expect(find.text('Total P&L'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    // Unmount (stops feed timer & flash controllers) before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('empty watchlist and empty holdings show empty states', (tester) async {
    final s = services();
    s.watchlists.delete(s.watchlists.lists.single.id);
    await tester.pumpWidget(TradingApp(services: s));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No watchlists yet'), findsOneWidget);

    s.tab.value = 2;
    await tester.pump();
    expect(find.text('No holdings yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
