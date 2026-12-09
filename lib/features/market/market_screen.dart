import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../domain/order.dart';
import '../../domain/stock.dart';
import '../../widgets/quote_tile.dart';
import '../trade/ticket_screen.dart';
import 'tick_settings_sheet.dart';

/// Live market overview of all 10 stocks.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          IconButton(
            tooltip: 'Feed settings',
            icon: const Icon(Icons.speed),
            onPressed: () => showTickSettings(context),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ValueListenableBuilder<int>(
              valueListenable: feed.measuredTps,
              builder: (context, tps, _) => ValueListenableBuilder<double>(
                valueListenable: feed.tickRate,
                builder: (context, rate, _) => Text(
                  'LIVE · $tps ticks/s · target ${rate.toStringAsFixed(rate % 1 == 0 ? 0 : 1)}/s per stock',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ),
      ),
      body: ListView.separated(
        itemCount: kStocks.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final symbol = kStocks[i].symbol;
          return QuoteTile(
            key: ValueKey(symbol),
            symbol: symbol,
            onTap: () => openTicket(context, symbol, side: Side.buy),
          );
        },
      ),
    );
  }
}
