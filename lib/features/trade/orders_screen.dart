import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/order.dart';
import '../../widgets/empty_state.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = AppScope.of(context).portfolio.orders;
    return Scaffold(
      appBar: AppBar(title: const Text('Order history')),
      body: orders.isEmpty
          ? const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'Orders you place will show up here.',
            )
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final o = orders[i];
                final buy = o.side == Side.buy;
                final d = o.executedAt;
                String two(int n) => n.toString().padLeft(2, '0');
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (buy ? kUp : kDown).withValues(alpha: 0.15),
                    child: Text(buy ? 'B' : 'S', style: TextStyle(color: buy ? kUp : kDown, fontWeight: FontWeight.w700)),
                  ),
                  title: Text('${o.symbol} · ${o.quantity} @ ${Money.format(o.pricePaise)}'),
                  subtitle: Text('#${o.id} · ${d.day}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}:${two(d.second)}'),
                  trailing: Text(Money.format(o.valuePaise), style: const TextStyle(fontFeatures: kTabular)),
                );
              },
            ),
    );
  }
}
