import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/app_scope.dart';
import '../../domain/stock.dart';

/// Multi-select picker over the 10 stocks. Returns newly chosen symbols.
Future<List<String>?> showStockPicker(BuildContext context, {required List<String> existing}) =>
    showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _StockPicker(existing: existing),
    );

class _StockPicker extends StatefulWidget {
  const _StockPicker({required this.existing});
  final List<String> existing;

  @override
  State<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<_StockPicker> {
  final Set<String> _picked = {};

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Add stocks', style: Theme.of(context).textTheme.titleMedium),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final s in kStocks)
                  CheckboxListTile(
                    value: widget.existing.contains(s.symbol) || _picked.contains(s.symbol),
                    enabled: !widget.existing.contains(s.symbol),
                    title: Text(s.symbol),
                    subtitle: Text(widget.existing.contains(s.symbol)
                        ? '${s.name} · already added'
                        : '${s.name} · ${Money.format(feed.current(s.symbol).ltpPaise)}'),
                    onChanged: (v) => setState(() {
                      v == true ? _picked.add(s.symbol) : _picked.remove(s.symbol);
                    }),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _picked.isEmpty ? null : () => Navigator.pop(context, _picked.toList()),
                child: Text(_picked.isEmpty ? 'Select stocks' : 'Add ${_picked.length}'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
