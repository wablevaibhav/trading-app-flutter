import 'package:material_ui/material_ui.dart';

import '../core/app_scope.dart';
import '../domain/stock.dart';
import 'live_quote_cell.dart';

/// One stock row: symbol + name on the left, live price cell on the right.
class QuoteTile extends StatelessWidget {
  const QuoteTile({super.key, required this.symbol, this.onTap, this.leading, this.trailing});

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final stock = kStocksBySymbol[symbol]!;
    final feed = AppScope.of(context).feed;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stock.symbol,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(stock.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            LiveQuoteCell(quote: feed.quote(symbol)),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
