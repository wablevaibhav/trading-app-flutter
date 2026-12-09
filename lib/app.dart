import 'package:material_ui/material_ui.dart';

import 'core/app_scope.dart';
import 'core/theme.dart';
import 'features/holdings/holdings_screen.dart';
import 'features/market/market_screen.dart';
import 'features/watchlist/watchlist_screen.dart';

class TradingApp extends StatefulWidget {
  const TradingApp({super.key, required this.services});
  final AppServices services;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.services.feed.start();
  }

  /// Stop the simulation while backgrounded; prices resume on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final feed = widget.services.feed;
    if (state == AppLifecycleState.resumed) {
      feed.start();
    } else if (state == AppLifecycleState.paused) {
      feed.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.services.feed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      child: MaterialApp(
        title: 'Trading App',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const _Shell(),
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell();

  static const _pages = <Widget>[WatchlistScreen(), MarketScreen(), HoldingsScreen()];

  @override
  Widget build(BuildContext context) {
    final tab = AppScope.of(context).tab;
    return ValueListenableBuilder<int>(
      valueListenable: tab,
      builder: (context, index, _) => Scaffold(
        // Only the visible page is built, so hidden tabs never process ticks.
        body: _pages[index],
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => tab.value = i,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Watchlist'),
            NavigationDestination(icon: Icon(Icons.show_chart), label: 'Market'),
            NavigationDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: 'Holdings'),
          ],
        ),
      ),
    );
  }
}
