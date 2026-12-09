import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/holding.dart';
import '../../domain/order.dart';
import '../../widgets/empty_state.dart';
import '../trade/orders_screen.dart';
import '../trade/ticket_screen.dart';
import 'holdings_view_model.dart';

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingsViewModel? _vm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    _vm ??= HoldingsViewModel(s.feed, s.portfolio);
  }

  @override
  void dispose() {
    _vm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;
    final portfolio = AppScope.of(context).portfolio;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          IconButton(
            tooltip: 'Order history',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const OrdersScreen())),
          ),
          PopupMenuButton<String>(
            onSelected: (_) => _confirmReset(context),
            itemBuilder: (_) => const [PopupMenuItem(value: 'reset', child: Text('Reset account'))],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: portfolio,
        builder: (context, _) => Column(
          children: [
            _SummaryCard(vm: vm, balance: portfolio.balancePaise),
            if (portfolio.holdings.isEmpty)
              const Expanded(
                child: EmptyState(
                  icon: Icons.pie_chart_outline,
                  title: 'No holdings yet',
                  message: 'Buy a stock from your Watchlist or the Market tab and it will appear here.',
                ),
              )
            else ...[
              _SortBar(vm: vm),
              Expanded(child: _HoldingsList(vm: vm)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final portfolio = AppScope.of(context).portfolio;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset account?'),
        content: const Text('Restores the starting balance and clears all holdings and order history.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
        ],
      ),
    );
    if (ok == true) await portfolio.resetAccount();
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.vm, required this.balance});
  final HoldingsViewModel vm;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ValueListenableBuilder<HoldingsSummary>(
          valueListenable: vm.summary,
          builder: (context, s, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total P&L', style: t.labelMedium),
              Text(
                pnlText(s.pnlPaise, s.pnlBps),
                style: t.headlineSmall!.copyWith(
                    color: signColor(context, s.pnlPaise), fontWeight: FontWeight.w700, fontFeatures: kTabular),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Stat('Invested', Money.format(s.investedPaise)),
                  _Stat('Current value', Money.format(s.valuePaise)),
                  _Stat('Balance', Money.format(balance)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: kTabular)),
            ),
          ],
        ),
      );
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.vm});
  final HoldingsViewModel vm;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<HoldingsSort>(
        valueListenable: vm.sort,
        builder: (context, sort, _) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Text('Sort: '),
              for (final (field, label) in const [
                (SortField.pnl, 'P&L'),
                (SortField.symbol, 'Symbol'),
                (SortField.value, 'Value'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: sort.field == field,
                    onSelected: (_) => vm.toggleSort(field),
                    label: Text(sort.field == field
                        ? '$label ${sort.ascending ? '↑' : '↓'}'
                        : label),
                  ),
                ),
            ],
          ),
        ),
      );
}

class _HoldingsList extends StatelessWidget {
  const _HoldingsList({required this.vm});
  final HoldingsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    // Rebuilt only when the ranking changes; ticks update rows individually.
    return ValueListenableBuilder<List<String>>(
      valueListenable: vm.order,
      builder: (context, symbols, _) => ListView.separated(
        itemCount: symbols.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final holding = portfolio.holding(symbols[i]);
          if (holding == null) return const SizedBox.shrink(); // mid-update
          return _HoldingRow(key: ValueKey(holding.symbol), holding: holding);
        },
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding});
  final Holding holding;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).feed.quote(holding.symbol);
    final t = Theme.of(context).textTheme;
    final small = t.bodySmall!.copyWith(fontFeatures: kTabular);
    return InkWell(
      onTap: () => openTicket(context, holding.symbol, side: Side.sell),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ValueListenableBuilder(
          valueListenable: quote,
          builder: (context, q, _) {
            final m = HoldingMetrics(holding, q.ltpPaise);
            final color = signColor(context, m.pnlPaise);
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(holding.symbol, style: t.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
                      Text('Qty ${holding.quantity} · Avg ${Money.format(holding.avgCostPaise)}', style: small),
                      Text('LTP ${Money.format(q.ltpPaise)}', style: small),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(Money.format(m.pnlPaise, signed: true),
                        style: t.titleMedium!.copyWith(color: color, fontWeight: FontWeight.w600, fontFeatures: kTabular)),
                    Text(Money.formatBps(m.pnlBps), style: small.copyWith(color: color)),
                    Text('Value ${Money.format(m.valuePaise)}', style: small),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
