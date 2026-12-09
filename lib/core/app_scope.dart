import 'package:material_ui/material_ui.dart';

import '../data/market/market_feed.dart';
import '../features/trade/portfolio_controller.dart';
import '../features/watchlist/watchlist_controller.dart';

/// The app's long-lived services.
class AppServices {
  AppServices({required this.feed, required this.watchlists, required this.portfolio});

  final MarketFeed feed;
  final WatchlistController watchlists;
  final PortfolioController portfolio;

  /// Selected bottom-nav tab (lets the confirmation screen jump to Holdings).
  final ValueNotifier<int> tab = ValueNotifier(0);
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});
  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.services;

  @override
  bool updateShouldNotify(AppScope old) => services != old.services;
}
