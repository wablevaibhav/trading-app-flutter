import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/data/storage/key_value_store.dart';
import 'package:trading_app/features/watchlist/watchlist_controller.dart';

void main() {
  test('create, add, reorder, remove, rename, delete and persist', () {
    final store = MemoryStore();
    final c = WatchlistController(store)..load();
    expect(c.lists, hasLength(1)); // seeded on first launch

    final w = c.create('Banks');
    c.addSymbols(w.id, ['HDFCBANK', 'SBIN', 'AXISBANK', 'SBIN', 'NOPE']);
    expect(c.lists.last.symbols, ['HDFCBANK', 'SBIN', 'AXISBANK']);

    c.reorder(w.id, 0, 2); // onReorderItem semantics: final index
    expect(c.lists.last.symbols, ['SBIN', 'AXISBANK', 'HDFCBANK']);

    c.removeSymbol(w.id, 'AXISBANK');
    c.rename(w.id, 'Bank stocks');

    final again = WatchlistController(store)..load();
    expect(again.lists.last.name, 'Bank stocks');
    expect(again.lists.last.symbols, ['SBIN', 'HDFCBANK']);

    again.delete(w.id);
    expect((WatchlistController(store)..load()).lists.map((l) => l.name), ['My Watchlist']);
  });

  test('deleting every list stays empty after restart', () {
    final store = MemoryStore();
    final c = WatchlistController(store)..load();
    c.delete(c.lists.single.id);
    final again = WatchlistController(store)..load();
    expect(again.lists, isEmpty);
    expect(again.selected, isNull);
  });

  test('name validation', () {
    final c = WatchlistController(MemoryStore())..load();
    expect(c.validateName('  '), isNotNull);
    expect(c.validateName('my watchlist'), isNotNull); // duplicate, case-insensitive
    expect(c.validateName('Tech'), isNull);
  });
}
