import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../domain/order.dart';
import '../../domain/watchlist.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/quote_tile.dart';
import '../trade/ticket_screen.dart';
import 'watchlist_controller.dart';
import 'stock_picker_sheet.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final lists = controller.lists;
        final current = controller.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              IconButton(
                tooltip: 'New watchlist',
                icon: const Icon(Icons.playlist_add),
                onPressed: () => _promptName(context, controller),
              ),
              if (current != null)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'rename') _promptName(context, controller, existing: current);
                    if (v == 'delete') _confirmDelete(context, controller, current);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          body: current == null
              ? EmptyState(
                  icon: Icons.bookmark_add_outlined,
                  title: 'No watchlists yet',
                  message: 'Create a watchlist to track your favourite stocks.',
                  action: FilledButton(
                    onPressed: () => _promptName(context, controller),
                    child: const Text('Create watchlist'),
                  ),
                )
              : Column(
                  children: [
                    _ListChips(lists: lists, selectedId: current.id, controller: controller),
                    Expanded(child: _WatchlistBody(list: current)),
                  ],
                ),
          floatingActionButton: current == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _addStocks(context, controller, current),
                  icon: const Icon(Icons.add),
                  label: const Text('Add stocks'),
                ),
        );
      },
    );
  }

  Future<void> _addStocks(BuildContext context, WatchlistController c, Watchlist list) async {
    final picked = await showStockPicker(context, existing: list.symbols);
    if (picked != null) c.addSymbols(list.id, picked);
  }

  Future<void> _promptName(BuildContext context, WatchlistController c, {Watchlist? existing}) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(controller: c, existing: existing),
    );
    if (name == null) return;
    existing == null ? c.create(name) : c.rename(existing.id, name);
  }

  Future<void> _confirmDelete(BuildContext context, WatchlistController c, Watchlist list) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${list.name}"?'),
        content: const Text('This watchlist and its stocks will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) c.delete(list.id);
  }
}

class _ListChips extends StatelessWidget {
  const _ListChips({required this.lists, required this.selectedId, required this.controller});
  final List<Watchlist> lists;
  final String selectedId;
  final WatchlistController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: lists.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => ChoiceChip(
          label: Text('${lists[i].name} (${lists[i].symbols.length})'),
          selected: lists[i].id == selectedId,
          onSelected: (_) => controller.select(lists[i].id),
        ),
      ),
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.list});
  final Watchlist list;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    if (list.symbols.isEmpty) {
      return const EmptyState(
        icon: Icons.show_chart,
        title: 'This watchlist is empty',
        message: 'Tap "Add stocks" to pick from the available stocks.',
      );
    }
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: list.symbols.length,
      onReorderItem: (o, n) => controller.reorder(list.id, o, n),
      itemBuilder: (context, index) {
        final symbol = list.symbols[index];
        // Keyed by symbol: a row's live-price binding follows the stock, not
        // the index, so reordering can never show another stock's ticks.
        return Material(
          key: ValueKey('${list.id}/$symbol'),
          child: QuoteTile(
            symbol: symbol,
            onTap: () => openTicket(context, symbol, side: Side.buy),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Remove $symbol',
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  onPressed: () => _remove(context, controller, index, symbol),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Icon(Icons.drag_handle),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _remove(BuildContext context, WatchlistController c, int index, String symbol) {
    c.removeSymbol(list.id, symbol);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$symbol removed'),
        action: SnackBarAction(label: 'Undo', onPressed: () => c.insertSymbol(list.id, index, symbol)),
      ));
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.controller, this.existing});
  final WatchlistController controller;
  final Watchlist? existing;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _text = TextEditingController(text: widget.existing?.name ?? '');
  String? _error;

  void _submit() {
    final error = widget.controller.validateName(_text.text, ignoreId: widget.existing?.id);
    if (error != null) return setState(() => _error = error);
    Navigator.pop(context, _text.text.trim());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New watchlist' : 'Rename watchlist'),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: WatchlistController.maxNameLength,
        decoration: InputDecoration(labelText: 'Name', errorText: _error),
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
