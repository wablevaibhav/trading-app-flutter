import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/app_scope.dart';
import 'data/market/market_feed.dart';
import 'data/storage/key_value_store.dart';
import 'features/trade/portfolio_controller.dart';
import 'features/watchlist/watchlist_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.create();
  final services = AppServices(
    feed: MarketFeed(),
    watchlists: WatchlistController(store)..load(),
    portfolio: PortfolioController(store)..load(),
  );
  runApp(TradingApp(services: services));
}
