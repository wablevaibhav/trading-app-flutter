import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/order.dart';
import '../../domain/stock.dart';
import '../../widgets/live_quote_cell.dart';
import 'confirmation_screen.dart';
import 'order_validator.dart';
import 'portfolio_controller.dart';

void openTicket(BuildContext context, String symbol, {Side side = Side.buy}) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => TicketScreen(symbol: symbol, initialSide: side),
  ));
}

/// Market Buy/Sell ticket. Executes at the LTP *at the moment of submission*.
class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key, required this.symbol, this.initialSide = Side.buy});
  final String symbol;
  final Side initialSide;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  final _qty = TextEditingController();
  late Side _side = widget.initialSide;
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final services = AppScope.of(context);
    final portfolio = services.portfolio;
    // Re-read the LTP right now: this is the execution price.
    final ltp = services.feed.current(widget.symbol).ltpPaise;
    final check = validateOrder(
      side: _side,
      rawQuantity: _qty.text,
      ltpPaise: ltp,
      balancePaise: portfolio.balancePaise,
      heldQuantity: portfolio.heldQuantity(widget.symbol),
    );
    if (!check.isValid) {
      setState(() => _submitError = check.error);
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final order = await portfolio.placeOrder(
        symbol: widget.symbol,
        side: _side,
        quantity: check.quantity!,
        ltpPaise: ltp,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => ConfirmationScreen(order: order),
      ));
    } on OrderRejected catch (e) {
      if (mounted) setState(() => _submitError = e.message);
    } catch (e) {
      if (mounted) setState(() => _submitError = 'Could not place order: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final stock = kStocksBySymbol[widget.symbol]!;
    final quote = services.feed.quote(widget.symbol);
    final isBuy = _side == Side.buy;
    final accent = isBuy ? kUp : kDown;

    return Scaffold(
      appBar: AppBar(title: Text('${isBuy ? 'Buy' : 'Sell'} ${stock.symbol}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(stock.name, style: Theme.of(context).textTheme.titleMedium),
              ),
              LiveQuoteCell(quote: quote, large: true),
            ],
          ),
          const SizedBox(height: 20),
          SegmentedButton<Side>(
            segments: const [
              ButtonSegment(value: Side.buy, label: Text('Buy')),
              ButtonSegment(value: Side.sell, label: Text('Sell')),
            ],
            selected: {_side},
            onSelectionChanged: (s) => setState(() {
              _side = s.first;
              _submitError = null;
            }),
          ),
          const SizedBox(height: 20),
          // Rebuilds on every tick of THIS symbol or on wallet changes, so the
          // projected value and validation always reflect the live LTP.
          ListenableBuilder(
            listenable: Listenable.merge([quote, _qty, services.portfolio]),
            builder: (context, _) {
              final ltp = quote.value.ltpPaise;
              final portfolio = services.portfolio;
              final held = portfolio.holding(widget.symbol);
              final check = validateOrder(
                side: _side,
                rawQuantity: _qty.text,
                ltpPaise: ltp,
                balancePaise: portfolio.balancePaise,
                heldQuantity: held?.quantity ?? 0,
              );
              final touched = _qty.text.isNotEmpty;
              final inlineError = touched ? check.error : null;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _qty,
                    keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]'))],
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      border: const OutlineInputBorder(),
                      errorText: inlineError,
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _InfoRow('Price (LTP)', Money.format(ltp)),
                  _InfoRow(
                    'Order value',
                    check.quantity == null ? '—' : Money.format(check.quantity! * ltp),
                    bold: true,
                  ),
                  const Divider(height: 24),
                  _InfoRow('Available balance', Money.format(portfolio.balancePaise)),
                  _InfoRow(
                    'Held',
                    held == null
                        ? 'None'
                        : '${held.quantity} @ avg ${Money.format(held.avgCostPaise)}',
                  ),
                  const SizedBox(height: 20),
                  if (_submitError != null && inlineError == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_submitError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: check.isValid && !_submitting ? _submit : null,
                    child: _submitting
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('${isBuy ? 'BUY' : 'SELL'} ${stock.symbol}'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Market order · executes at the live price when you tap ${isBuy ? 'Buy' : 'Sell'}.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge!.copyWith(
          fontWeight: bold ? FontWeight.w700 : null,
          fontFeatures: kTabular,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: Theme.of(context).textTheme.bodyMedium), Text(value, style: style)],
      ),
    );
  }
}
