import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/order.dart';

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final isBuy = order.side == Side.buy;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation'), automaticallyImplyLeading: false),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Icon(Icons.check_circle, size: 72, color: kUp),
            const SizedBox(height: 12),
            Text('Order executed', style: t.headlineSmall),
            const SizedBox(height: 4),
            Text('${isBuy ? 'Bought' : 'Sold'} ${order.quantity} × ${order.symbol}', style: t.titleMedium),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(context, 'Order ID', '#${order.id}'),
                    _row(context, 'Executed price', Money.format(order.pricePaise)),
                    _row(context, 'Quantity', '${order.quantity}'),
                    _row(context, isBuy ? 'Total debited' : 'Total credited', Money.format(order.valuePaise), bold: true),
                    const Divider(),
                    ListenableBuilder(
                      listenable: services.portfolio,
                      builder: (_, _) =>
                          _row(context, 'Wallet balance', Money.format(services.portfolio.balancePaise)),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () {
                services.tab.value = 2;
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: const Text('View holdings'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l),
            Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w700 : null, fontFeatures: kTabular)),
          ],
        ),
      );
}
